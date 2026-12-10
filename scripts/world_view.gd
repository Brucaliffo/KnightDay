extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
const Watchdog = preload("res://scripts/watchdog.gd")
const Controls = preload("res://scripts/controls.gd")
const CastellanoTesti = preload("res://scripts/castellano_testi.gd")
## Client view of the shared map: painted ground, castles, towns, the Observatory, lairs,
## the knights, a minimap, the inventory and the loot panel. Reads everything from world.gd.
##
## Ground: the four tileable terrains in assets/map/terreno_<zona>.png blended by a zone mask
## (terrain.gdshader), with props from assets/map/decor/<zona>_<n>.png scattered from a fixed
## seed (same on every client) away from roads, castles, towns and lairs. Roads are trodden
## earth (_road). Buildings and lairs melt their painted foot into the terrain (_ground_marker).
## Without the terrain
## files: assets/map/mappa.png stretched over the map, or a placeholder painted from noise.
##
## Depth and life (MAP_FX=0 turns it off): relief and water glints in terrain.gdshader, props
## and buildings casting the knights' shadow, trees swaying and their grass melting into the ground (map_prop.gdshader), cloud shadows
## and a colour per zone (map_clouds), mist, dust, sun shafts and snow haze (map_mist), bits
## floating in the air (leaves, fireflies, embers, snow), and over it all the tilted view with
## far haze, grading and vignette (map_view.gdshader, a screen effect under the HUD).

## A hidden knight's silhouette: his colour, flat and see-through, with a darker rim.
const SceneLight = preload("res://scripts/scene_light.gd")
const WeatherSound = preload("res://scripts/weather_sound.gd")
const MAP_RIM_PX := 8.0     # rim light width on map knights, in picture pixels
const MAP_SHADOW := 0.6     # how dark their cast shadow is
const GHOST_SHADER_CODE := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.6;
varying float opacity;      // modulate's alpha (COLOR in fragment() holds the texture's too)
void vertex() { opacity = COLOR.a; }
void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 px = TEXTURE_PIXEL_SIZE * 3.0;
	float around = max(max(texture(TEXTURE, UV + vec2(px.x, 0)).a, texture(TEXTURE, UV - vec2(px.x, 0)).a),
		max(texture(TEXTURE, UV + vec2(0, px.y)).a, texture(TEXTURE, UV - vec2(0, px.y)).a));
	float rim = clamp(around - a, 0.0, 1.0);
	COLOR = vec4(mix(tint.rgb, vec3(0.05), rim), max(a * strength, rim * 0.8) * opacity);
}
"""
static var GHOST_SHADER: Shader = null
const WorldSim = preload("res://scripts/world_sim.gd")
const MapSounds = preload("res://scripts/map_sounds.gd")
const SpriteKnightView = preload("res://scripts/sprite_knight_view.gd")
const Monsters = preload("res://scripts/monsters.gd")
const Demo = preload("res://scripts/demo.gd")
const DEMO_VEIL_STEPS := 8        # the demo's shut zones: veil layers (about 62% dark in the middle)...
const DEMO_VEIL_FADE := 700.0     # ...spread over this many map units from the border
const Music = preload("res://scripts/music.gd")
const MapFauna = preload("res://scripts/map_fauna.gd")
const MapDragon = preload("res://scripts/map_dragon.gd")
const PRELOAD_RADIUS := 300.0   # this close to a lair its monster's frames start decoding
const CLIP_LOD := 0.5         # armed clips are decoded at half size: on the map he is a third of it
const DRAW_TIME := 1.3         # s: the sword comes out on the spot before the arena opens (world.gd waits)
const Village = preload("res://scripts/village.gd")
const LootScreen = preload("res://scripts/loot_screen.gd")
const WorldPack = preload("res://scripts/pack.gd")
const Ink = preload("res://scripts/ink.gd")
const GearIcons = preload("res://scripts/gear_icons.gd")
const TINT_SHADER := preload("res://scripts/knight_tint.gdshader")
const TERRAIN_SHADER := preload("res://scripts/terrain.gdshader")
const PROP_SHADER := preload("res://scripts/map_prop.gdshader")
const CLOUDS_SHADER := preload("res://scripts/map_clouds.gdshader")
const MIST_SHADER := preload("res://scripts/map_mist.gdshader")
const VIEW_SHADER := preload("res://scripts/map_view.gdshader")
const GLASS_SHADER := preload("res://scripts/screen_weather.gdshader")
## Props that sway in the wind: zone -> {prop index: sway at the top, texture pixels}.
const DECOR_WIND := {
	"foresta": {0: 9.0, 1: 6.0, 2: 12.0, 3: 7.0, 8: 8.0, 9: 9.0, 10: 3.0, 12: 10.0, 13: 5.0},   # 8.. only in
	"palude": {0: 3.0, 1: 16.0, 4: 13.0, 8: 12.0, 9: 2.0, 10: 12.0, 13: 4.0},                  # the MAP_PROVA=ab
	"rovine": {13: 4.0},                                                                     # trial
	"monti": {2: 6.0, 7: 3.0, 8: 6.0, 9: 7.0, 11: 2.0},
}
## Atmosphere (env MAP_FX=0 turns it all off, to compare): the tilted view, cloud shadows and
## mist over the map, and what floats in the air of each zone.
const MAP_TILT := 0.26
## Floating bits per zone: count, colour, size range, lifetime, fall (gravity) and drift.
const AIR_BITS := {
	"foresta": {"amount": 46, "color": Color(0.62, 0.38, 0.16, 0.9), "size": Vector2(10, 16), "life": 9.0, "fall": 14.0, "drift": Vector2(18, 0), "spin": 120.0, "shape": "leaf"},
	"palude": {"amount": 40, "color": Color(0.78, 1.0, 0.45, 0.95), "size": Vector2(10, 16), "life": 6.0, "fall": -3.0, "drift": Vector2(6, -4), "spin": 0.0, "shape": "glow"},
	"rovine": {"amount": 34, "color": Color(1.0, 0.62, 0.28, 0.85), "size": Vector2(6, 10), "life": 7.0, "fall": -9.0, "drift": Vector2(10, -6), "spin": 0.0, "shape": "glow"},
	"monti": {"amount": 140, "color": Color(0.95, 0.97, 1.0, 0.85), "size": Vector2(6, 11), "life": 7.0, "fall": 45.0, "drift": Vector2(40, 0), "spin": 0.0, "shape": "dot"},
}
const MASK_SIZE := Vector2i(450, 300)
## The weather of a land (WorldSim.WEATHERS, docs/design/clima.md): the bits that fall or blow over
## it while it lasts (same keys as AIR_BITS; "align": turned along their flight, like rain).
const WEATHER_BITS := {
	"palude": {"amount": 420, "color": Color(0.78, 0.84, 0.92, 0.55), "size": Vector2(18, 28), "life": 1.1, "fall": 900.0, "drift": Vector2(-60, 520), "spin": 0.0, "shape": "streak", "align": true},
	"rovine": {"amount": 380, "color": Color(0.86, 0.7, 0.46, 0.7), "size": Vector2(4, 9), "life": 3.0, "fall": 12.0, "drift": Vector2(520, 40), "spin": 0.0, "shape": "dot"},
	"foresta": {"amount": 60, "color": Color(0.9, 0.92, 0.9, 0.32), "size": Vector2(220, 420), "life": 14.0, "fall": 0.0, "drift": Vector2(14, 2), "spin": 0.0, "shape": "puff"},
	"monti": {"amount": 520, "color": Color(0.97, 0.98, 1.0, 0.95), "size": Vector2(6, 14), "life": 5.0, "fall": 70.0, "drift": Vector2(120, 60), "spin": 0.0, "shape": "dot"},
}
const WEATHER_FADE := 6.0          # seconds for the sky to turn foul or clear
const GLASS_FADE := 4.0            # seconds for the glass to frost, mist or clear (screen_weather.gdshader)
const GLASS_SPARED := 0.55         # how much of it a knight of that land sees (the weather does nothing to him)
const GLASS_PARAM := ["rain", "sand", "fog", "frost"]   # its uniform per land, in ZONES order
## Its words. Over the network only the phase and the land travel (world.gd receive_weather_news).
const WEATHER_NEWS := {
	"coming": {"palude": "Nuvole nere sulla Palude: sta per piovere.",
		"rovine": "Il vento si alza sulle Rovine: arriva una tempesta di sabbia.",
		"foresta": "Sale la nebbia tra gli alberi della Foresta.",
		"monti": "Il cielo si fa bianco sui Monti: sta per nevicare."},
	"start": {"palude": "Piove sulla Palude.", "rovine": "Tempesta di sabbia sulle Rovine.",
		"foresta": "Nebbia fitta nella Foresta.", "monti": "Nevica sui Monti."},
	"end": {"palude": "Ha smesso di piovere sulla Palude.", "rovine": "La tempesta di sabbia sulle Rovine si è placata.",
		"foresta": "La nebbia nella Foresta si è diradata.", "monti": "Ha smesso di nevicare sui Monti."},
}
const WEATHER_TITLE := {"palude": "Pioggia sulla Palude", "rovine": "Tempesta di sabbia sulle Rovine",
	"foresta": "Nebbia nella Foresta", "monti": "Neve sui Monti"}
const WEATHER_EFFECT := {"palude": "fango e armatura fradicia: passo −20%, fiato che torna il 30% più piano",
	"rovine": "sabbia negli occhi: passo −15%, colpi più lenti del 20%",
	"foresta": "colpi alla cieca: passo −15%, danni −20%",
	"monti": "gelo: passo −30% (non a cavallo coi ferri da ghiaccio), fiato −25%"}
const WEATHER_SHOW := 7.0          # seconds the big notice stays when it breaks
const WEATHER_COLOR := Color("9cc8ee")
const DECOR_SEED := 4242
const DECOR_SPACING := 270.0     # min distance between props
const DECOR_TRIES := 9000
const DECOR_SCALE := 0.6
## Props that are small in real life (signpost, lantern, cairn...) get drawn smaller.
const DECOR_SMALL := {"foresta": [7], "palude": [7], "monti": [6]}
## Special props (signpost, lantern, boat, well, cave...) show up a third as often as trees and rocks.
const DECOR_RARE := {"foresta": [6, 7], "palude": [3, 5, 6, 7], "rovine": [1, 3, 7], "monti": [3, 4, 5, 6]}
const DECOR_RARE_WEIGHT := 0.25
## Share of the free spots that get a prop: thick forest, sparse ruins.
const DECOR_DENSITY := {"foresta": 0.75, "palude": 0.6, "monti": 0.5, "rovine": 0.4}
## Painted buildings (assets/map/markers/): width on the map in world units, and how far above
## the bottom of the picture its ground point is (fraction of the picture height). Knights
## above that point are drawn behind the building, below it in front.
const MARKERS := {
	"castello": {"width": 430.0, "foot": 0.06},
	# One castle per land (tools/art_manifest.json castello_<zone>), at the old one's scale.
	"castello_palude": {"width": 442.0, "foot": 0.06}, "castello_rovine": {"width": 437.0, "foot": 0.06},
	"castello_foresta": {"width": 446.0, "foot": 0.06}, "castello_monti": {"width": 409.0, "foot": 0.06},
	"citta": {"width": 600.0, "foot": 0.45},
	"osservatorio": {"width": 540.0, "foot": 0.26},
	"tana_palude": {"width": 400.0, "foot": 0.16},
	"tana_rovine": {"width": 400.0, "foot": 0.16},
	"tana_foresta": {"width": 400.0, "foot": 0.16},
	"tana_monti": {"width": 400.0, "foot": 0.16},
	"avamposto_1": {"width": 480.0, "foot": 0.04},
	"avamposto_2": {"width": 540.0, "foot": 0.10},
	"cavallo_libero": {"width": 150.0, "foot": 0.05},
	"croce": {"width": 120.0, "foot": 0.08},   # hardcore: where a knight fell for good
}
## Knight on horseback (replaces the walking knight's picture): height on the map, feet line.
const MOUNTED_HEIGHT := 165.0
const MOUNTED_FOOT := 0.06
const HORSE_TROT_HZ := 2.2   # bobs per second while a mounted knight moves
## Walking frames follow the distance covered, so the feet do not slide on the ground:
## map units per frame (measured on the planted foot in the frames, at the map scale).
const WALK_STEP := 4.0       # camminata (fighting walk), when the town walk has no stride
const RIDE_STEP := 20.0      # horse: 12 poses per four-beat cycle
## Life on castles and outposts, in each picture's pixels: the castles' dark windows ("dark") light
## up and go dark now and then, the windows already painted lit ("lit") flicker as candles do, the
## braziers and lanterns ("lamps") too; the outposts' chimneys smoke.
## "win" is a window's half size. Measured on assets/map/markers/<name>.png.
const PLACE_LIFE := {
	"avamposto_1": {"lit": [Vector2(496, 405), Vector2(706, 432)], "lamps": [Vector2(277, 197)],
		"smoke": [Vector2(652, 214)], "win": Vector2(9, 16)},
	"avamposto_2": {"lit": [Vector2(256, 253), Vector2(398, 275), Vector2(418, 275), Vector2(256, 318), Vector2(143, 282),
		Vector2(120, 425), Vector2(240, 442), Vector2(282, 432)],
		"lamps": [Vector2(380, 410), Vector2(462, 400), Vector2(348, 602), Vector2(536, 602), Vector2(233, 497),
		Vector2(316, 470), Vector2(667, 308), Vector2(733, 297)],
		"smoke": [Vector2(190, 26), Vector2(214, 26)], "win": Vector2(10, 16)},
	"castello_palude": {"dark": [Vector2(412, 518), Vector2(500, 508), Vector2(592, 522), Vector2(412, 630), Vector2(500, 655), Vector2(592, 612), Vector2(100, 705), Vector2(175, 720), Vector2(880, 765), Vector2(862, 880), Vector2(300, 620)],
		"lamps": [Vector2(352, 1000), Vector2(592, 1038)], "win": Vector2(6, 13)},
	"castello_rovine": {"dark": [Vector2(425, 462), Vector2(517, 498), Vector2(517, 638), Vector2(428, 582), Vector2(96, 652), Vector2(189, 672), Vector2(102, 745), Vector2(910, 662), Vector2(834, 686), Vector2(914, 828), Vector2(690, 883), Vector2(292, 864)],
		"lamps": [Vector2(352, 1010), Vector2(592, 1045)], "win": Vector2(6, 13)},
	"castello_foresta": {"dark": [Vector2(508, 520), Vector2(582, 610), Vector2(508, 672), Vector2(108, 575), Vector2(195, 575), Vector2(320, 520), Vector2(325, 580), Vector2(690, 560), Vector2(840, 605), Vector2(930, 595), Vector2(128, 708), Vector2(893, 733), Vector2(292, 815), Vector2(710, 820)],
		"lamps": [Vector2(355, 1005), Vector2(598, 1045)], "win": Vector2(6, 13)},
	"castello_monti": {"dark": [Vector2(469, 489), Vector2(388, 498), Vector2(554, 571), Vector2(388, 596), Vector2(470, 623), Vector2(92, 678), Vector2(161, 680), Vector2(828, 722), Vector2(276, 854), Vector2(657, 852)],
		"lamps": [Vector2(330, 945), Vector2(556, 955)], "win": Vector2(6, 13)},
}
const WINDOW_LIGHT := Color(1.0, 0.62, 0.24)
const RAIDED_SHADE := Color(0.42, 0.4, 0.38)   # a raided lair, darkened
## Where each lair picture's mouth is (picture pixels: centre, half width), measured on the dark
## opening of assets/map/markers/tana_<zone>.png; its torches; the colour of the breath it gives off.
const LAIR_MOUTH := {"palude": [Vector2(788, 480), 100.0], "rovine": [Vector2(818, 548), 78.0],
	"foresta": [Vector2(800, 445), 125.0], "monti": [Vector2(897, 462), 115.0]}
const LAIR_TORCHES := {"rovine": [Vector2(503, 468), Vector2(1000, 550)]}
const LAIR_MIST := {"palude": Color(0.6, 0.7, 0.58), "rovine": Color(0.72, 0.64, 0.52),
	"foresta": Color(0.62, 0.64, 0.6), "monti": Color(0.78, 0.85, 0.94)}
## The buildings and lairs are painted as little dioramas, on a plate of their own ground with its
## earthen sides showing: their foot melts into the terrain (map_prop.gdshader), from this share
## of the picture's height down, this many picture pixels in from the outline. The outposts', the
## castle's and the town's foot is a fence or a wall: only its last bit melts.
const MARKER_MELT := {
	"tana_palude": [0.5, 150.0], "tana_rovine": [0.5, 150.0], "tana_foresta": [0.5, 150.0], "tana_monti": [0.5, 150.0],
	"osservatorio": [0.62, 150.0], "castello": [0.86, 36.0], "citta": [0.86, 36.0],
	"castello_palude": [0.86, 36.0], "castello_rovine": [0.86, 36.0], "castello_foresta": [0.86, 36.0], "castello_monti": [0.86, 36.0],
	"avamposto_1": [0.9, 26.0], "avamposto_2": [0.88, 26.0],
}
const MARKER_SHADOW := 0.4     # their cast shadow, lighter than a tree's (they are big)
const MARKER_SHADOW_SOFT := 14.0   # and softer (picture pixels: these pictures are large)
const CONTACT_SHADE := 0.5    # the dark of the ground right round their foot
## Roads: trodden earth, wobbling a little, with two cart ruts.
const ROAD_WIDTH := 72.0
const ROAD_WOBBLE := 22.0
const BANNER_GLOW := 1.45
## Painted UI (assets/ui/). The pictures are big: they are shrunk once at load to these widths,
## and the 9-slice margins are in the shrunk pixels.
const UI_PANEL_W := 480           # pannello.png: parchment in an iron frame
const UI_PANEL_MARGIN := 46.0
const UI_BUTTON_W := 360          # pulsante.png: wooden plaque
const UI_BUTTON_MARGIN := Vector2(40, 18)
const FRAME_HOLE := Rect2(46, 65, 1409, 861)   # cornice_minimappa.png: the empty middle, in source pixels
const ICONS := ["oro", "pozione", "scrigno", "borsa", "palude", "rovine", "foresta", "monti"]  # icona_<n>.png        # the banner mask is grey: brighten the player colour
## Flat props (ponds, rings) lie on the ground: anchored at their middle, never cover a knight.
const DECOR_FLAT := {"foresta": [6], "palude": [3], "monti": [5]}
const PALETTE := [Color("3b6ea8"), Color("b8443f"), Color("4f8a4b"), Color("7b5ea7")]
const ZONE_COLORS := {
	"palude": [Color("223630"), Color("3a5048"), Color("2a3f45")],    # murky teal
	"rovine": [Color("6a6152"), Color("8c806a"), Color("595448")],    # pale stone and dust
	"foresta": [Color("1f3319"), Color("33532a"), Color("2a4a22")],   # deep green
	"monti": [Color("4a3f3c"), Color("6e6262"), Color("8a8486")],     # grey rock, light peaks
}
const LEVEL_COLORS := {1: Color("c9b37a"), 2: Color("d07a35"), 3: Color("b3302c")}
const ZOOM := 0.75
const KNIGHT_SCALE := 0.32
const PROMPT_DROP := 30.0       # the E prompt sits this far under the knight's feet on the map
const PROMPT_GOLD := Color("f2d27a")
const KeyPrompt = preload("res://scripts/key_prompt.gd")
const MINIMAP := Rect2(1280 - 20 - 270, 20, 270, 180)

var world: Node = null           # world.gd

var _camera: Camera2D
var _ground: Sprite2D
var _knights: Dictionary = {}    # peer id -> Sprite2D
var _zone_light: Dictionary = {}  # zone -> SceneLight dictionary
var _ghosts: Dictionary = {}     # peer id -> Sprite2D: the knight seen through what hides him
var _alpha_img: Dictionary = {}  # texture RID -> Image, to tell a painting's solid pixels
var _ysort: Node2D               # knights and props, drawn back to front
var _overlay: Node2D             # names and markers over everything
var _decor_tex: Dictionary = {}  # zone -> Array[Texture2D]
var _decor_built := false
var _marker_tex: Dictionary = {}  # name -> Texture2D (missing ones fall back to shapes)
var _ui: Dictionary = {}          # panel/button styleboxes, frame, parchment, icons (big and small)
var _lair_sprites: Dictionary = {}  # lair id -> Sprite2D (gone lairs are removed)
var _place_life: Array = []        # Node2D over castles and outposts: lit windows, smoke (_draw_place_life)
var _lair_life: Dictionary = {}     # lair id -> Node2D over its picture: mist, eyes, a fight, boards
var _boards: Texture2D = null       # assets/ui/assi_sbarrate.png, nailed over a raided lair's mouth
var _horse_sprites: Array = []      # one Sprite2D per abandoned horse, in world.horses order
var _grave_sprites: Array = []      # one Sprite2D per cross (hardcore), in world.graves order
var _watch := 0                     # fallen for good: the knight whose eyes I look through (0: none yet)
var _minimap_tex: Texture2D
var _canvas: CanvasItem = self   # where _label/_battle draw
var _debug_cam := Vector2.INF    # env MAP_CAM="x,y": fixed camera, to check the art anywhere
var _knight_tex: Texture2D = null
var _walk_tex: Array = []          # walking frames (camminata), shown while a knight moves
var _walk_step := WALK_STEP        # map units per walking frame
# When a fight starts (a lair, a duel) he stops and draws his sword (the "sguaina" clip, from the
# town pose to the guard), facing his foe, then stands in guard until the fight is over.
# Each: {"frames", "anchor", "fps", "step"} (knight_sprites/<clip>).
var _draw_clip: Dictionary = {}
var _armed_idle: Dictionary = {}
var _fighting: Dictionary = {}   # peer id -> in a fight (PState.FIGHT)
var _walks: Dictionary = {}         # "front" / "back": Village.load_walk(), toward the viewer and away
var _walk_anchor := Vector2(76, 306)   # feet point in the walking frames
var _idle_anchor := Vector2(50, 308)   # feet point in the guard pose
var _ride_tex: Array = []          # mounted walk frames, if the clip has been cut
var _ride_anchor := Vector2.ZERO    # hooves point in those frames
var _ride_fps := 12.0
var _rides: Dictionary = {}        # "front" / "back": {"frames", "anchor", "step"}, riding toward the viewer and away
var _gait: Dictionary = {}         # peer id -> {t: walking time, still: seconds since it last moved}
var _hud_layer: CanvasLayer
var _hud: Control
var _prompt_key := ""          # the prompt on show, to fade a new one in
var _prompt_since := 0.0
var loot_screen: LootScreen = null  # full screen loot choice after a won fight
var _loot_test_done := false
var _victory: String = ""
var _active := true
var _time := 0.0
var _mask_tex: Texture2D = null    # zone mask of the ground (R=palude G=rovine B=foresta A=monti)
var _wind_mats: Dictionary = {}    # "sway/flat" -> prop ShaderMaterial
var _fx_layer: CanvasLayer = null  # the tilted-view screen effect
var _text_layer: Node2D = null     # names and labels, drawn over the tilted (painted) view so they stay sharp
var _labels: Dictionary = {}       # the CanvasItem a label belongs to -> [[world pos, text, size, colour]]
var _tilt := 0.0
var _air_bits: Dictionary = {}     # zone -> CPUParticles2D around the camera
var _weather_bits: Dictionary = {} # zone -> CPUParticles2D of its foul weather (WEATHER_BITS)
## The painted map (once the trial MAP_PROVA=ab, now the game's own; env MAP_PROVA=0 shows the old
## one, to compare): props repainted into the map's light (A, from assets/map/decor_prova/,
## tools/decor_prova.py), a second sheet of props per land (8..15), and all of them gathered in
## masses (B: two kinds of mass per land, a few lone things, empty clearings); everywhere, high clouds
## casting their shadows and no paint pass on the screen (its dabs made a mosaic of the ground).
var _prova_ab := OS.get_environment("MAP_PROVA") != "0"
var _ab_mass: FastNoiseLite = null
var _ab_kind: FastNoiseLite = null
var _high_clouds: ShaderMaterial = null
## Measuring the trial: env AB_SENZA=nuvole,ombre,extra,pennelli turns those pieces off.
var _ab_senza := OS.get_environment("AB_SENZA").split(",")
const HIGH_CLOUDS_SHADER := preload("res://scripts/map_nuvole_alte.gdshader")
## B: minimum spacing per kind of place.
const AB_SPACING := {"massa1": 115.0, "massa2": 140.0, "sparso": 340.0}
## How much of each land is mass (the noise above this): thick forest, open ruins.
const AB_MASS_AT := {"foresta": 0.0, "palude": 0.12, "monti": 0.2, "rovine": 0.22}
## The props of each kind of place (index: weight). 8..15 are the second sheet of each land.
##   monti:   massa1 pinewood, massa2 rock field (8 two spruces, 9 young spruce, 10 fallen trunk,
##            11 juniper, 12 rock slabs, 13 scattered stones, 14 snow drift, 15 stump)
##   foresta: massa1 wood, massa2 undergrowth (8 two oaks, 9 young oak, 10 ferns, 11 stump with
##            mushrooms, 12 two birches, 13 two spruces, 14 brambles, 15 mossy rocks)
##   palude:  massa1 reed bed, massa2 dead wood (8 reeds, 9 two dead trees, 10 young willow,
##            11 sunken log, 12 pool, 13 bog grass, 14 mushrooms on a root, 15 leaning dead trunk)
##   rovine:  massa1 ruined walls, massa2 rubble and graves (8 fallen column, 9 wall stub, 10 paving,
##            11 carved block, 12 gravestones, 13 olive tree, 14 rubble, 15 pillar base)
const AB_PROPS := {
	"monti": {
		"massa1": {2: 6.0, 8: 4.0, 9: 3.0, 10: 1.0, 11: 1.5, 7: 0.5, 15: 0.7},
		"massa2": {1: 5.0, 0: 2.5, 12: 3.0, 13: 3.0, 6: 1.0},
		"sparso": {0: 2.0, 1: 2.0, 2: 1.0, 3: 1.0, 5: 1.0, 9: 1.5, 10: 1.0, 11: 1.5, 12: 1.0, 13: 1.0, 14: 2.0, 15: 1.0}},
	"foresta": {
		"massa1": {0: 4.0, 1: 3.0, 2: 2.0, 8: 3.0, 12: 2.0, 13: 3.0, 9: 1.5},
		"massa2": {3: 3.0, 4: 1.5, 5: 1.5, 10: 3.0, 11: 1.5, 14: 3.0, 15: 2.0},
		"sparso": {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0, 9: 2.0, 10: 1.5, 15: 1.0, 6: 0.3, 7: 0.3}},
	"palude": {
		"massa1": {1: 4.0, 3: 1.5, 8: 4.0, 12: 2.0, 13: 3.0},
		"massa2": {0: 3.0, 4: 3.0, 9: 2.0, 10: 2.0, 15: 2.0, 2: 1.0, 11: 1.5, 14: 1.0},
		"sparso": {0: 1.0, 1: 1.0, 2: 1.0, 11: 1.0, 12: 1.0, 13: 1.5, 14: 1.0, 5: 0.4, 6: 0.4, 7: 0.3}},
	"rovine": {
		"massa1": {0: 3.0, 1: 1.5, 2: 3.0, 5: 1.5, 4: 2.0, 8: 2.0, 9: 3.0, 10: 2.0, 15: 2.0},
		"massa2": {3: 1.0, 4: 2.0, 11: 2.0, 12: 3.0, 13: 1.5, 14: 3.0},
		"sparso": {0: 1.0, 6: 1.0, 8: 1.0, 10: 1.0, 11: 1.0, 13: 2.0, 14: 1.5, 7: 0.3}},
}
const AB_FLAT := {"monti": [13, 14], "palude": [12], "rovine": [10], "foresta": []}   # lie on the ground
const AB_SHEET2_SCALE := 0.87   # the second sheets were drawn larger (2048 px wide against 1774)
const AB_EXTRA_TRIES := 26000
## How the props' feet melt into each land (map_prop.gdshader): the Ruins' pale sand wants a higher,
## lighter melt (a dark ring round a grassy foot read as a sticker) and the foot turned to its hue.
## Trial: the props' cast shadow, softer (texture pixels) and cut above the flat grass patch at
## the foot (UV.y), and the flat pieces (paving, slabs) of a land sunk into its sand.
## Trial: every prop's shadow is a soft pool at its foot (map_prop_ombra.gdshader), squashed to
## this much of the picture's height (taller pieces a little longer, AB_SHADOW_TALL per unit of
## height/width), pushed away from the sun by AB_SHADOW_SIDE, blurred AB_SHADOW_SOFT texture pixels.
const AB_NO_SHADOW := ["rovine"]   # lands whose props cast none (their pieces carry their own ground)
const PROP_SHADOW_SHADER := preload("res://scripts/map_prop_ombra.gdshader")
const AB_SHADOW_FLAT := 0.07
const AB_SHADOW_TALL := 0.05
const AB_SHADOW_MAX := 0.18
const AB_SHADOW_SIDE := 0.25
const AB_SHADOW_SOFT := Vector2(18.0, 120.0)
const AB_SHADOW_DARK := 0.75
const AB_MELT_FLAT := {"rovine": {"land_tint": 0.55, "grade": 0.8, "desat": 0.2, "reach": 60.0, "ground_mix": 0.7}}
const AB_MELT := {
	"rovine": {"ground_from": 0.4, "reach": 40.0, "darken": 0.15, "ground_mix": 0.55, "base_tint": 0.6,
		"land_tint": 0.3, "grade": 1.0, "desat": 0.05},
	"palude": {"base_tint": 0.25},
	"monti": {"base_tint": 0.25},
	"foresta": {"base_tint": 0.15},
}   # more tries, for the masses to fill up
var _mist_mat: ShaderMaterial = null   # map_mist: its "storm" grows over the land under the weather
var _storm := Vector4.ZERO         # how foul each land looks now (palude, rovine, foresta, monti)
var _weather_sound: Node = null   # WeatherSound: the storm heard
var _frost_heard := false         # the glass's icing crackle played for this frost
var _glass: ColorRect = null       # frost, drops, sand or mist on the screen (screen_weather.gdshader)
var _glass_on := Vector4.ZERO      # how much of each is on the glass now
var _dragon: Node2D = null         # map_dragon.gd
var _dragon_shown := ""            # the dragon's last news (the big notice: "coming", "strikes", "beaten")...
var _dragon_since := -INF          # ...and when
var _weather_shown := ""           # the land whose weather broke last (the big notice)...
var _weather_since := -INF         # ...and when
var _ambience: Dictionary = {}     # zone -> AudioStreamPlayer of its sound loop
var _near_view := Rect2()          # the map around what the camera shows (_view_area): only there is drawn again
var _sounds: MapSounds = null      # my steps, my horse, Seals, castles, a zone's scattered calls
var _me_moving := false
var _fx_on := true
var _road_tex: Texture2D = null
var _contact_tex: Texture2D = null
var _marker_mats: Dictionary = {}   # "<marker>/<zone>" -> its material (_ground_marker)
var _ground_col: Dictionary = {}    # zone -> the colour a building's foot melts into


func _ready() -> void:
	_ground = Sprite2D.new()
	_ground.centered = false
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_make_ground()
	_ground.scale = WorldSim.MAP_SIZE / Vector2(_ground.texture.get_size())
	_ground.show_behind_parent = true
	_ground.z_index = -2   # flat props (z -1) lie between the ground and the rest
	add_child(_ground)
	_wards = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_wards.material = add
	_wards.draw.connect(func() -> void: _draw_wards(_wards))
	add_child(_wards)
	_ysort = Node2D.new()
	_ysort.y_sort_enabled = true
	add_child(_ysort)
	_overlay = Node2D.new()
	_overlay.z_index = 5
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	var fauna := MapFauna.new()   # crows in the Ruins, an eagle over the mountains
	fauna.view = self
	add_child(fauna)
	_dragon = MapDragon.new()     # the Red Dragon, when it flies over
	_dragon.view = self
	add_child(_dragon)
	_fx_on = OS.get_environment("MAP_FX") != "0"
	if _fx_on:
		_make_atmosphere()
	_load_decor()
	_load_ui()
	_make_ambience()
	var banners := (MARKERS.keys() as Array).filter(func(m: String) -> bool: return m.begins_with("castello")) \
		.map(func(m: String) -> String: return m + "_stendardo")   # each castle's banners, a grey mask
	for m: String in MARKERS.keys() + banners + ["cavaliere_a_cavallo"]:
		var mp := "res://assets/map/markers/%s.png" % m
		if _prova_ab and ResFile.exists("res://assets/map/markers_prova/%s.png" % m):
			mp = "res://assets/map/markers_prova/%s.png" % m   # trial: brushed like the props
		if ResFile.exists(mp):
			_marker_tex[m] = ImageTexture.create_from_image(ResFile.image(mp))
	# On the map he travels like in town, sword sheathed (fighting walk and guard if those are missing).
	var dir := "res://assets/characters/knight_sprites/"
	var walk := "camminata_citta" if ResFile.exists(dir + "camminata_citta/000.png") else "camminata"
	var still := "fermo_citta" if ResFile.exists(dir + "fermo_citta/000.png") else "guardia"
	var p := dir + still + "/000.png"
	if ResFile.exists(p):
		_knight_tex = ImageTexture.create_from_image(ResFile.image(p))
	for i in 64:
		var wp := dir + walk + "/%03d.png" % i
		if not ResFile.exists(wp):
			break
		_walk_tex.append(ImageTexture.create_from_image(ResFile.image(wp)))
	_walk_anchor = Village._anchor(dir + walk + "/anim.json", _walk_anchor)
	_idle_anchor = Village._anchor(dir + still + "/anim.json", _idle_anchor)
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + walk + "/anim.json"))
	if info is Dictionary and info.has("stride") and int(info.get("frames", 0)) > 0:
		_walk_step = float(info["stride"]) / float(info["frames"]) * KNIGHT_SCALE   # feet planted on the ground
	_draw_clip = _load_clip("sguaina")
	if not _draw_clip.is_empty():
		_armed_idle = _load_clip("guardia")
	for f: String in ["front", "back"]:
		var wk := Village.load_walk("camminata_fronte" if f == "front" else "camminata_schiena")
		if not wk.is_empty():
			_walks[f] = wk
	# The mounted walk, cut from a clip (docs/art/clip-cavallo.md); without it the picture trots.
	var hd := "res://assets/map/cavaliere_a_cavallo/"
	for i in 128:
		var hp := hd + "%03d.png" % i
		if not ResFile.exists(hp):
			break
		_ride_tex.append(ImageTexture.create_from_image(ResFile.image(hp)))
	if not _ride_tex.is_empty():
		_ride_anchor = Village._anchor(hd + "anim.json", Vector2((_ride_tex[0] as Texture2D).get_width() * 0.5, (_ride_tex[0] as Texture2D).get_height()))
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(hd + "anim.json")) if ResFile.exists(hd + "anim.json") else null
		if j is Dictionary and j.has("fps"):
			_ride_fps = float(j["fps"])
	# Riding toward the viewer and away (docs/art/clip-cavallo.md): one four-beat cycle each, as far
	# on the ground as the side one, shortened like the walks seen from 3/4 (x 0.7).
	for f: String in ["front", "back"]:
		var rd := "res://assets/map/cavaliere_a_cavallo_%s/" % ("fronte" if f == "front" else "schiena")
		var fr: Array = []
		for i in 128:
			if not ResFile.exists(rd + "%03d.png" % i):
				break
			fr.append(ImageTexture.create_from_image(ResFile.image(rd + "%03d.png" % i)))
		if not fr.is_empty():
			var t0: Texture2D = fr[0]
			_rides[f] = {"frames": fr, "anchor": Village._anchor(rd + "anim.json", Vector2(t0.get_width() * 0.5, t0.get_height())),
				"step": RIDE_STEP * 12.0 * 0.7 / fr.size()}
	_camera = Camera2D.new()
	_camera.zoom = Vector2(ZOOM, ZOOM)
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(WorldSim.MAP_SIZE.x)
	_camera.limit_bottom = int(WorldSim.MAP_SIZE.y)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	add_child(_camera)
	_camera.make_current()
	var dc := OS.get_environment("MAP_CAM").split(",")
	if OS.get_environment("MAP_CAM") == "tana":
		_debug_cam = Vector2(-1, -1)   # follow the lair the bots are busy with (or the raided one)
		_camera.position_smoothing_enabled = false
	elif dc.size() == 2:
		_debug_cam = Vector2(float(dc[0]), float(dc[1]))
		_camera.position = _debug_cam
		_camera.position_smoothing_enabled = false
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 5
	add_child(_hud_layer)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	_hud_layer.add_child(_hud)
	village = Village.new()
	village.world = world
	village.view = self
	add_child(village)
	loot_screen = LootScreen.new()
	loot_screen.view = self
	loot_screen.confirmed.connect(_confirm_loot)
	add_child(loot_screen)


## A new game starts inside the player's castle: its courtyard opens as soon as he is on the map.
var _home_at_start := false


func start_at_home() -> void:
	_home_at_start = true


## The Castellano (village.gd): after his lesson or a trial with the white knight, the courtyard
## opens again in his alley once the knight is back from the arena. "lezione" or "prova", "" for none;
## "menu" when he walked out with Esc (main.gd).
var castellano_after := ""
var _cast_test_done := false
var _castellano_fought := false


func _castellano_back() -> void:
	if castellano_after.is_empty():
		return
	var st := int(world.me.get("state", WorldSim.PState.FREE))
	var in_arena: bool = world.game != null and world.game.in_match()
	if st == WorldSim.PState.FIGHT or in_arena:
		_castellano_fought = true
	elif _castellano_fought and st == WorldSim.PState.FREE and world.me.has("shop"):
		var after := castellano_after
		castellano_after = ""
		_castellano_fought = false
		if not shop_open():
			open_shop()
		if shop_open():
			village.open_castellano({"lezione": CastellanoTesti.AFTER_LESSON[0], "prova": "dopo_prova"}.get(after, "menu"))


func set_active(on: bool) -> void:
	if on == _active:
		return
	_active = on
	_hud_layer.visible = on
	if _fx_layer != null:
		_fx_layer.visible = on
	if on:
		_camera.make_current()


func is_typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit


## You stand in your house's region: the blood bond holds (WorldSim.on_home_land).
func _home_land(pos: Vector2) -> bool:
	return WorldSim.on_home_land({"home": int(world.me.get("home", -1)), "pos": pos})


func show_victory(mine: bool, p_name: String) -> void:
	_victory = tr("Hai vinto la partita!") if mine else tr("%s ha vinto la partita") % p_name


## The weather breaks over a land: the big notice at the top for a few seconds.
## The dragon's news (world.gd receive_dragon_news): the roar and the big notice.
func dragon_news(phase: String) -> void:
	_dragon_shown = phase
	_dragon_since = _time
	if phase != "beaten" and _dragon != null:
		_dragon.roar()


func show_weather(zone: String) -> void:
	_weather_shown = zone
	_weather_since = _time


## Visual zone of every mask pixel: the gameplay quadrants with ragged, noise-warped borders.
func _zone_grid() -> PackedByteArray:
	var w := MASK_SIZE.x
	var h := MASK_SIZE.y
	var grid := PackedByteArray()
	grid.resize(w * h)
	var k := WorldSim.MAP_SIZE.x / w
	for y in h:
		for x in w:
			grid[y * w + x] = WorldSim.ZONES.find(_visual_zone(Vector2(x, y) * k))
	return grid


var _warp: FastNoiseLite = null


## Zone as painted on the ground (borders wander up to ~700 units from the straight lines).
func _visual_zone(p: Vector2) -> String:
	if _warp == null:
		_warp = FastNoiseLite.new()
		_warp.seed = 5
		_warp.frequency = 0.012
	var q := p * (MASK_SIZE.x / WorldSim.MAP_SIZE.x)
	var wp := p + Vector2(_warp.get_noise_2d(q.x, q.y), _warp.get_noise_2d(q.x + 300, q.y)) * 700.0
	return WorldSim.zone_at(wp.clamp(Vector2.ZERO, WorldSim.MAP_SIZE - Vector2.ONE))


func _terrain(zone: String) -> Texture2D:
	var p := "res://assets/map/terreno_%s.png" % zone
	if not ResFile.exists(p):
		return null
	if _prova_ab and ResFile.exists("res://assets/map/terreno_prova/%s.png" % zone):
		p = "res://assets/map/terreno_prova/%s.png" % zone   # trial: brushed, lightly
	var img := ResFile.image(p)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_ground() -> void:
	var w := MASK_SIZE.x
	var h := MASK_SIZE.y
	var grid := _zone_grid()
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.02
	n.fractal_octaves = 4
	# Placeholder colours (also the minimap until there is a parchment map).
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var cols: Array = ZONE_COLORS[WorldSim.ZONES[grid[y * w + x]]]
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var c: Color = (cols[0] as Color).lerp(cols[1], smoothstep(0.3, 0.75, v))
			c = c.lerp(cols[2], smoothstep(0.55, 0.9, n.get_noise_2d(x * 2.3 + 90, y * 2.3)))
			var e := minf(minf(x, w - x), minf(y, h - y)) / 40.0
			c = c.darkened(0.35 * (1.0 - clampf(e, 0.0, 1.0)))
			img.set_pixel(x, y, c)
	_minimap_tex = ImageTexture.create_from_image(img)
	var tex: Array = []
	for z: String in WorldSim.ZONES:
		tex.append(_terrain(z))
	if not tex.has(null):
		var mask := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var macro := Image.create(w, h, false, Image.FORMAT_RGB8)
		for y in h:
			for x in w:
				var c := Color(0, 0, 0, 0)
				c[grid[y * w + x]] = 1.0
				mask.set_pixel(x, y, c)
				macro.set_pixel(x, y, Color(n.get_noise_2d(x * 1.7, y * 1.7) * 0.5 + 0.5,
					n.get_noise_2d(x * 0.9 + 500, y * 0.9) * 0.5 + 0.5, 0))
		_ground.texture = ImageTexture.create_from_image(mask)
		_mask_tex = _ground.texture
		var mat := ShaderMaterial.new()
		mat.shader = TERRAIN_SHADER
		for i in WorldSim.ZONES.size():
			mat.set_shader_parameter("t_" + WorldSim.ZONES[i], tex[i])
		mat.set_shader_parameter("macro", ImageTexture.create_from_image(macro))
		mat.set_shader_parameter("map_size", WorldSim.MAP_SIZE)
		mat.set_shader_parameter("mask_texel", Vector2(1.0 / w, 1.0 / h))
		_ground.material = mat
	elif ResFile.exists("res://assets/map/mappa.png"):
		_ground.texture = ImageTexture.create_from_image(ResFile.image("res://assets/map/mappa.png"))
		_minimap_tex = _ground.texture
	else:
		_ground.texture = _minimap_tex


# --- Painted UI ------------------------------------------------------------------------

func _ui_image(path: String, width: int) -> Image:
	if not ResFile.exists(path):
		return null
	var img := ResFile.image(path)
	img.resize(width, maxi(1, roundi(img.get_height() * float(width) / img.get_width())), Image.INTERPOLATE_LANCZOS)
	return img


func _load_ui() -> void:
	var panel := _ui_image("res://assets/ui/pannello.png", UI_PANEL_W)
	if panel != null:
		var sb := StyleBoxTexture.new()
		sb.texture = ImageTexture.create_from_image(panel)
		sb.set_texture_margin_all(UI_PANEL_MARGIN)
		sb.set_content_margin_all(UI_PANEL_MARGIN - 8.0)
		_ui["panel"] = sb
	var button := _ui_image("res://assets/ui/pulsante.png", UI_BUTTON_W)
	if button != null:
		var tex := ImageTexture.create_from_image(button)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := StyleBoxTexture.new()
			sb.texture = tex
			sb.texture_margin_left = UI_BUTTON_MARGIN.x
			sb.texture_margin_right = UI_BUTTON_MARGIN.x
			sb.texture_margin_top = UI_BUTTON_MARGIN.y
			sb.texture_margin_bottom = UI_BUTTON_MARGIN.y
			sb.set_content_margin_all(14.0)
			sb.modulate_color = {"hover": Color(1.2, 1.15, 1.05), "pressed": Color(0.8, 0.75, 0.7),
				"disabled": Color(0.55, 0.55, 0.55), "focus": Color(1, 1, 1, 0)}.get(state, Color.WHITE)
			_ui["button_" + state] = sb
	# The backpack's and the loot's slots (a leather tray in a wooden frame) and the bag's plaque.
	for k: String in ["slot", "plaque"]:
		var sb: StyleBoxTexture = Ink.patch("res://assets/ui/casella.png", 112, Vector4(13, 13, 13, 13)) if k == "slot" \
			else Ink.patch("res://assets/ui/targa.png", 560, Vector4(42, 11, 42, 11))
		if sb != null:
			_ui[k] = sb
	var frame := _ui_image("res://assets/ui/cornice_minimappa.png", 1503)
	if frame != null:
		_ui["frame"] = ImageTexture.create_from_image(frame)
	if ResFile.exists("res://assets/map/pergamena.png"):
		_ui["parchment"] = ImageTexture.create_from_image(ResFile.image("res://assets/map/pergamena.png"))
	for i in ICONS.size():
		var big := _ui_image("res://assets/ui/icona_%d.png" % i, 64)
		var small := _ui_image("res://assets/ui/icona_%d.png" % i, 26)
		if big != null:
			_ui["icon_" + ICONS[i]] = ImageTexture.create_from_image(big)
			_ui["icon_small_" + ICONS[i]] = ImageTexture.create_from_image(small)


## Draw an icon fitted in a square, dimmed when the item is missing.
func _hud_icon(name: String, r: Rect2, have: bool = true) -> void:
	var tex: Texture2D = _ui.get("icon_" + name)
	if tex == null:
		return
	var k := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var sz := tex.get_size() * k
	_hud.draw_texture_rect(tex, Rect2(r.position + (r.size - sz) * 0.5, sz), false,
		Color.WHITE if have else Color(0.35, 0.33, 0.3, 0.55))


# --- Props ---------------------------------------------------------------------------

func _load_decor() -> void:
	for z: String in WorldSim.ZONES:
		var list: Array = []
		var i := 0
		while ResFile.exists("res://assets/map/decor/%s_%d.png" % [z, i]):
			var path := "res://assets/map/decor/%s_%d.png" % [z, i]
			if _prova_ab and ResFile.exists("res://assets/map/decor_prova/%s_%d.png" % [z, i]):
				path = "res://assets/map/decor_prova/%s_%d.png" % [z, i]
			list.append(ImageTexture.create_from_image(ResFile.image(path)))
			i += 1
		while _prova_ab and ResFile.exists("res://assets/map/decor_prova/%s_%d.png" % [z, i]):   # new props
			list.append(ImageTexture.create_from_image(ResFile.image("res://assets/map/decor_prova/%s_%d.png" % [z, i])))
			i += 1
		_decor_tex[z] = list


## A building standing on the map at p, sorted with the knights.
func _add_marker(name: String, p: Vector2, banner: Color = Color.TRANSPARENT) -> Sprite2D:
	if not _marker_tex.has(name):
		return null
	var tex: Texture2D = _marker_tex[name]
	var info: Dictionary = MARKERS[name]
	var s := Sprite2D.new()
	s.texture = tex
	var k: float = float(info["width"]) / tex.get_width()
	s.scale = Vector2(k, k * _upright())
	s.position = p
	s.offset = Vector2(0, -tex.get_height() * (0.5 - float(info["foot"])))
	_ysort.add_child(s)
	if MARKER_MELT.has(name):
		_ground_marker(s, name, p, float(info["width"]))
	else:
		_cast_shadow(s)
	if PLACE_LIFE.has(name) and _fx_on:
		var life := Node2D.new()   # in the picture's own pixels
		life.draw.connect(_draw_place_life.bind(life, name, int(absf(p.x) * 7.0 + absf(p.y) * 3.0)))
		s.add_child(life)
		_place_life.append(life)
	if banner.a > 0.0 and _marker_tex.has(name + "_stendardo"):
		var b := Sprite2D.new()
		b.texture = _marker_tex[name + "_stendardo"]
		b.offset = s.offset
		b.modulate = Color(banner.r * BANNER_GLOW, banner.g * BANNER_GLOW, banner.b * BANNER_GLOW)
		if _fx_on:   # the cloth ripples in the wind
			var mat := ShaderMaterial.new()
			mat.shader = Shader.new()
			mat.shader.code = BANNER_SHADER
			mat.set_shader_parameter("seed", fposmod(p.x * 0.013 + p.y * 0.007, TAU))
			b.material = mat
		s.add_child(b)
	return s


## A castle's banners (castello_stendardo.png, a grey mask of the cloth) rippling: waves run along
## the cloth, pushing it a little sideways and shading its folds.
const BANNER_SHADER := """
shader_type canvas_item;
uniform float seed = 0.0;
void fragment() {
	float wave = sin(UV.y * 22.0 - TIME * 3.2 + seed) + 0.5 * sin(UV.y * 37.0 + UV.x * 9.0 - TIME * 5.1 + seed * 2.0);
	vec2 uv = UV + vec2(wave * 0.004, 0.0);
	vec4 c = texture(TEXTURE, uv);
	c.rgb *= 0.86 + 0.14 * wave;
	COLOR = c * COLOR;
}
"""


## The light of the Observatory, lit again (the prologue's last words): a soft golden beam rising
## from the dome's opening into the sky, breathing slowly.
const BEAM_FROM := Vector2(554, 40)    # the dome's opening in osservatorio.png (pixels)
const BEAM_SIZE := Vector2(150, 3200)  # in the picture's pixels (the marker scales it down)
const BEAM_SHADER := """
shader_type canvas_item;
render_mode blend_add;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float core = exp(-x * x * 22.0) + 0.3 * exp(-x * x * 3.0);
	float up = pow(UV.y, 1.8);
	float breath = 0.82 + 0.12 * sin(TIME * 1.3) + 0.06 * sin(TIME * 4.7);
	COLOR = vec4(1.0, 0.84, 0.5, clamp(core * up * breath, 0.0, 1.0));
}
"""


func _tower_beam(tower: Sprite2D) -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var beam := Sprite2D.new()
	beam.texture = ImageTexture.create_from_image(img)
	beam.scale = BEAM_SIZE / 4.0
	var size := Vector2(tower.texture.get_width(), tower.texture.get_height())
	beam.position = tower.offset + BEAM_FROM - size * 0.5 - Vector2(0, BEAM_SIZE.y * 0.5)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = BEAM_SHADER
	beam.material = mat
	tower.add_child(beam)


## Lair pictures follow the server's list: darkened once raided, removed once empty.
func _sync_lairs() -> void:
	var seen := {}
	for l: Dictionary in world.lairs:
		var id := int(l["id"])
		seen[id] = true
		var s: Sprite2D = _lair_sprites.get(id)
		if s == null:
			s = _add_marker("tana_" + str(l["zone"]), l["pos"])
			if s == null:
				continue
			if int(l["id"]) % 2 == 1:
				s.scale.x = -s.scale.x   # mirror every other one, for variety
			_lair_sprites[id] = s
			var life := Node2D.new()   # in the picture's own pixels, mirrored with it
			life.draw.connect(_draw_lair_life.bind(life, id, str(l["zone"])))
			s.add_child(life)
			_lair_life[id] = life
		s.modulate = RAIDED_SHADE if bool(l["raided"]) else Color.WHITE
	for id: int in _lair_sprites.keys():
		if not seen.has(id):
			(_lair_sprites[id] as Node).queue_free()
			_lair_sprites.erase(id)
			_lair_life.erase(id)


## A safe place's edge, painted on the ground (under the paint pass, so it takes the brush): a band
## of warm light at the border fading inwards, no hard line. Faint from afar; it comes up as you
## near the edge, from either side, when knowing in or out matters.
const BAND_W := 150.0   # map px, the light's depth inside the edge

func _safe_band(c: Vector2, r: float, col: Color, me_at: Vector2) -> void:
	var near := 0.0
	if me_at != Vector2.INF:
		near = 1.0 - smoothstep(40.0, 260.0, absf(me_at.distance_to(c) - r))
	var a := (0.16 + 0.16 * near) * (0.92 + 0.08 * sin(_time * 1.3 + c.x * 0.01))
	var steps := 24
	for i in steps:   # outermost first: strongest at the border
		var k := float(i) / steps
		draw_arc(c, r - BAND_W * k, 0.0, TAU, 96, Color(col, a * 0.55 * pow(1.0 - k, 1.8)), BAND_W / steps + 2.0, true)
	draw_arc(c, r, 0.0, TAU, 96, Color(col.lerp(Color.WHITE, 0.3), minf(a * 2.2, 0.75)), 4.0, true)


## A knight who cannot be attacked for a while after a fight or a respawn: a ward of light on the
## ground under him, draining like an hourglass as the seconds run out (it bursts open when it
## starts), and a shield over his name emptying with it (_ward_badge, on the names' layer, crisp).
## Not in a safe place (the place says it) nor while fighting.
var _ward_since := {}   # knight id -> _time when his protection was first seen
var _wards: Node2D       # where they are drawn: over the ground, under the knights, added as light
var _ward_left := {}    # knight id -> share of it still left, for the shield over his name
const WARD_R := 84.0
const WARD_COL := Color(0.8, 0.92, 1.0)

func _draw_wards(c: Node2D) -> void:
	var mine: Array = world.my_row()
	_ward_left.clear()
	for r: Array in world.others:
		var id := int(r[0])
		var pos := Vector2(float(r[1]), float(r[2]))
		if not bool(r[5]) or int(r[3]) != WorldSim.PState.FREE or _safe(pos):
			_ward_since.erase(id)
			continue
		if not _ward_since.has(id):
			_ward_since[id] = _time
		var age := _time - float(_ward_since[id])
		var left := WorldSim.PROTECT_TIME - age
		if not mine.is_empty() and id == int(mine[0]):
			left = float(world.me.get("protect", left))
		var frac := clampf(left / WorldSim.PROTECT_TIME, 0.0, 1.0)
		if frac <= 0.0:
			continue
		_ward_left[id] = frac
		var fade := smoothstep(0.0, 0.06, frac)
		var pulse := 0.85 + 0.15 * sin(_time * 4.0 + id)
		var open := ease(clampf(age / 0.35, 0.0, 1.0), 0.4)   # it unfolds from the feet
		var r0 := WARD_R * (0.4 + 0.6 * open)
		c.draw_set_transform(pos + Vector2(0, 6), 0.0, Vector2(1.0, 0.45))   # flat on the ground
		for i in 5:
			_disc(c, Vector2.ZERO, r0 * (1.15 - i * 0.18), Color(WARD_COL, 0.10 * fade * pulse))
		if age < 0.8:   # the burst: a ring running out and fading
			var k := age / 0.8
			c.draw_arc(Vector2.ZERO, r0 * (1.0 + k * 0.9), 0.0, TAU, 64, Color(1, 1, 1, 0.8 * (1.0 - k)), 10.0 * (1.0 - k) + 2.0, true)
		c.draw_arc(Vector2.ZERO, r0, 0.0, TAU, 64, Color(WARD_COL, 0.3 * fade), 4.0, true)
		var start := -PI / 2.0
		c.draw_arc(Vector2.ZERO, r0, start, start + TAU * frac, 64, Color(WARD_COL, 0.45 * fade), 26.0, true)   # its glow
		c.draw_arc(Vector2.ZERO, r0, start, start + TAU * frac, 64, Color(1, 1, 1, fade * pulse), 10.0, true)
		c.draw_arc(Vector2.ZERO, r0 * 0.72, 0.0, TAU, 48, Color(WARD_COL, 0.35 * fade), 3.0, true)   # an inner line
		for k in 8:   # motes circling along what is left of it
			var ang := start + TAU * frac * fposmod(float(k) / 8.0 + _time * 0.06, 1.0)
			_disc(c, Vector2(cos(ang), sin(ang)) * r0, 9.0, Color(1, 1, 1, fade))
		c.draw_set_transform(Vector2.ZERO)


## The shield over a protected knight's name: dark with a gold rim, its pale fill sinking as the
## protection runs out. On the names' layer (s: the size the view gives a 1 px name).
static func _ward_badge(c: CanvasItem, p: Vector2, s: float, frac: float) -> void:
	var h := 30.0 * s
	var w := 24.0 * s
	var top := p + Vector2(0, -h * 0.5)
	var shield := PackedVector2Array()   # a heater shield: flat top, sides curving to a point
	for i in 9:   # left side, top to the point
		var t := float(i) / 8.0
		shield.append(top + Vector2(-w * 0.5 * (1.0 - t * t), h * (0.3 + 0.7 * t) if i > 0 else 0.0))
	for i in range(7, -1, -1):   # right side, back up
		var t := float(i) / 8.0
		shield.append(top + Vector2(w * 0.5 * (1.0 - t * t), h * (0.3 + 0.7 * t) if i > 0 else 0.0))
	c.draw_colored_polygon(shield, Color(0.07, 0.06, 0.08, 0.9))
	var fill_top := top.y + h * (1.0 - frac)
	var below := PackedVector2Array([Vector2(top.x - w, fill_top), Vector2(top.x + w, fill_top),
		Vector2(top.x + w, top.y + h * 2.0), Vector2(top.x - w, top.y + h * 2.0)])
	if frac >= 0.98:
		c.draw_colored_polygon(shield, Color(WARD_COL, 0.95))
	elif frac > 0.02:   # nearly full or empty the cut leaves slivers the renderer cannot triangulate
		for part: PackedVector2Array in Geometry2D.intersect_polygons(shield, below):
			if part.size() >= 3 and absf(_area(part)) > 1.0:
				c.draw_colored_polygon(part, Color(WARD_COL, 0.95))
	var rim := shield.duplicate()
	rim.append(shield[0])
	c.draw_polyline(rim, Color("d9a441"), maxf(1.5, 2.2 * s), true)


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


## Each house's castle is built like its land (castello_<zone>); the old common one if that is missing.
func _castle_marker(i: int) -> String:
	var m := "castello_" + WorldSim.zone_at(WorldSim.CASTLES[i])
	if _marker_tex.has(m):
		return m
	return "castello" if _marker_tex.has("castello") else ""


## Outposts alternate between the two painted ones; "" when neither picture is there.
func _town_marker(t: Dictionary) -> String:
	var m := "avamposto_%d" % (int(t.get("id", 0)) % 2 + 1)
	if _marker_tex.has(m):
		return m
	return "citta" if _marker_tex.has("citta") else ""


## Where an outpost's name goes: just under its picture.
func _town_label_y(t: Dictionary) -> float:
	var m := _town_marker(t)
	if m == "":
		return 75.0
	var tex: Texture2D = _marker_tex[m]
	var info: Dictionary = MARKERS[m]
	var k: float = float(info["width"]) / tex.get_width()
	return tex.get_height() * k * float(info["foot"]) + 45.0


## Abandoned horses stand on the map, sorted with the knights and buildings.
func _sync_horses() -> void:
	if not _marker_tex.has("cavallo_libero"):
		return
	while _horse_sprites.size() < world.horses.size():
		var s := _add_marker("cavallo_libero", Vector2.ZERO)
		if _horse_sprites.size() % 2 == 1:
			s.scale.x = -s.scale.x
		_horse_sprites.append(s)
	while _horse_sprites.size() > world.horses.size():
		(_horse_sprites.pop_back() as Node).queue_free()
	for i in world.horses.size():
		(_horse_sprites[i] as Sprite2D).position = world.horses[i]["pos"]


## Hardcore: a cross where a knight fell for good; once robbed bare it greys.
func _sync_graves() -> void:
	if not _marker_tex.has("croce"):
		return
	while _grave_sprites.size() < world.graves.size():
		_grave_sprites.append(_add_marker("croce", Vector2.ZERO))
	while _grave_sprites.size() > world.graves.size():
		(_grave_sprites.pop_back() as Node).queue_free()
	for i in world.graves.size():
		var s: Sprite2D = _grave_sprites[i]
		s.position = world.graves[i]["pos"]
		s.self_modulate = Color(0.62, 0.6, 0.58) if bool(world.graves[i]["empty"]) else Color.WHITE


## Walking frames while a knight moves, the guard pose when still; on horseback the rider
## picture, which trots (bobs and rocks) while moving. The feet point stays on the position.
func _pose_knight(id: int, s: Sprite2D, moving: bool, delta: float, dist: float, step := Vector2.ZERO) -> void:
	var g: Dictionary = _gait.get(id, {"t": 0.0, "still": 1.0})
	# Facing: mostly up or down shows him from behind or from the front, else in profile.
	if moving and step.length() > 3.0:
		g["face"] = ("front" if step.y > 0.0 else "back") if absf(step.y) > absf(step.x) * 1.2 else "side"
	g["still"] = 0.0 if moving else float(g["still"]) + delta
	var walking := float(g["still"]) < 0.15   # bridge the gaps between server updates
	if walking:
		g["t"] = float(g["t"]) + delta
		g["d"] = float(g.get("d", 0.0)) + dist
	_gait[id] = g
	var t := float(g["t"])
	var d := float(g.get("d", 0.0))
	var side := signf(s.scale.x) if s.scale.x != 0.0 else 1.0
	if bool(_mounted.get(id, false)):
		g["arm"] = 0.0   # on horseback the sword stays in its scabbard
	if bool(_mounted.get(id, false)) and not _ride_tex.is_empty():
		var face_r: String = g.get("face", "side")
		var frames: Array = _ride_tex
		var anchor_r := _ride_anchor
		var step_r := RIDE_STEP
		var rk := MOUNTED_HEIGHT / (_ride_anchor.y * 0.95)
		if _rides.has(face_r):   # from behind or the front: never mirrored, the same height on the map
			frames = _rides[face_r]["frames"]
			anchor_r = _rides[face_r]["anchor"]
			step_r = float(_rides[face_r]["step"])
			rk = MOUNTED_HEIGHT / (anchor_r.y * 0.95)
			side = 1.0
		var rt: Texture2D = frames[int(d / step_r) % frames.size()] if walking else frames[0]
		s.texture = rt
		s.rotation = 0.0
		s.scale = Vector2(rk * side, rk)
		s.offset = Vector2(rt.get_width() * 0.5 - anchor_r.x, rt.get_height() * 0.5 - anchor_r.y)
		return
	var horse: Texture2D = _marker_tex.get("cavaliere_a_cavallo")
	if bool(_mounted.get(id, false)) and horse != null:
		s.texture = horse
		var k := MOUNTED_HEIGHT / horse.get_height()
		s.scale = Vector2(k * side, k)
		var h := float(horse.get_height())
		var bob := absf(sin(t * TAU * HORSE_TROT_HZ)) * h * 0.035 if walking else 0.0
		s.offset = Vector2(0, -h * (0.5 - MOUNTED_FOOT) - bob)
		s.rotation = sin(t * TAU * HORSE_TROT_HZ * 0.5) * 0.035 if walking else 0.0
		return
	s.rotation = 0.0
	if _pose_armed(id, g, s, delta, t):
		return
	var tex: Texture2D = _knight_tex
	var anchor := _idle_anchor
	var face: String = g.get("face", "side")
	if _walks.has(face):   # front and back: never mirrored (the sword stays on his right)
		var wk: Dictionary = _walks[face]
		var fr: Array = wk["frames"]
		tex = fr[int(d / (float(wk["step"]) * KNIGHT_SCALE)) % fr.size()] if walking else fr[0]
		anchor = wk["anchor"]
		side = 1.0
	elif walking and not _walk_tex.is_empty():
		tex = _walk_tex[int(d / _walk_step) % _walk_tex.size()]
		anchor = _walk_anchor
	if tex == null:
		return
	s.texture = tex
	s.scale = Vector2(KNIGHT_SCALE * side, KNIGHT_SCALE)
	s.offset = Vector2(tex.get_width() * 0.5 - anchor.x, tex.get_height() * 0.5 - anchor.y)


## In a fight: the draw on the spot (DRAW_TIME), then the breathing guard, in profile toward the
## foe. False: sheathed, the town poses (back at once when the fight is over).
func _pose_armed(id: int, g: Dictionary, s: Sprite2D, delta: float, t: float) -> bool:
	if _draw_clip.is_empty() or _armed_idle.is_empty() or not bool(_fighting.get(id, false)):
		g["arm"] = 0.0
		return false
	if float(g.get("arm", 0.0)) <= 0.0:
		g["foe"] = _foe_side(id, s.position)
	var arm := minf(float(g.get("arm", 0.0)) + delta / DRAW_TIME, 1.0)
	g["arm"] = arm
	var c: Dictionary = _draw_clip if arm < 1.0 else _armed_idle
	var fr: Array = c["frames"]
	var i := int(arm * float(fr.size() - 1)) if arm < 1.0 else int(t * float(c["fps"])) % fr.size()
	var tex: Texture2D = fr[i]
	var anchor: Vector2 = c["anchor"]
	var side := float(g.get("foe", 1.0))
	s.texture = tex
	s.scale = Vector2(KNIGHT_SCALE / CLIP_LOD * side, KNIGHT_SCALE / CLIP_LOD)
	s.offset = Vector2(tex.get_width() * 0.5 - anchor.x, tex.get_height() * 0.5 - anchor.y)
	return true


## Which way his foe is: the nearest lair, or the nearest other knight in a fight. 1: right.
func _foe_side(id: int, at: Vector2) -> float:
	var best := INF
	var dx := 0.0
	for l: Dictionary in world.lairs:
		var d := at.distance_to(l["pos"])
		if d < best:
			best = d
			dx = (l["pos"] as Vector2).x - at.x
	for other: int in _knights:
		if other != id and bool(_fighting.get(other, false)):
			var d := at.distance_to((_knights[other] as Node2D).position)
			if d < best:
				best = d
				dx = (_knights[other] as Node2D).position.x - at.x
	return -1.0 if dx < 0.0 else 1.0


## A clip of the knight (knight_sprites/<name>): its frames, feet point, speed and ground per frame.
func _load_clip(name: String) -> Dictionary:
	var dir := "res://assets/characters/knight_sprites/%s/" % name
	if not ResFile.exists(dir + "anim.json"):
		return {}
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "anim.json"))
	if not info is Dictionary:
		return {}
	var frames: Array = []
	for i in int(info.get("frames", 0)):
		var p := dir + "%03d.png" % i
		if not ResFile.exists(p):
			break
		var img := ResFile.image(p)
		img.resize(maxi(int(img.get_width() * CLIP_LOD), 1), maxi(int(img.get_height() * CLIP_LOD), 1), Image.INTERPOLATE_LANCZOS)
		frames.append(ImageTexture.create_from_image(img))
	if frames.is_empty():
		return {}
	return {"frames": frames, "anchor": Village._anchor(dir + "anim.json", Vector2(76, 306)) * CLIP_LOD,
		"fps": float(info.get("fps", 24.0)),
		"step": float(info["stride"]) / float(frames.size()) if info.has("stride") else WALK_STEP / KNIGHT_SCALE}


## Scatter the props once towns and lairs are known. Fixed seed, so every client sees the same.
func _build_decor() -> void:
	_decor_built = true
	var tower := _add_marker("osservatorio", WorldSim.OBSERVATORY)
	if tower != null:
		_tower_beam(tower)
	for i in WorldSim.CASTLES.size():
		# Foot a little above the castle point: a knight at home stands in front of the gate.
		_add_marker(_castle_marker(i), WorldSim.CASTLES[i] + Vector2(0, -40), PALETTE[i])
	for t: Dictionary in world.towns:
		_add_marker(_town_marker(t), t["pos"])
	var rng := RandomNumberGenerator.new()
	rng.seed = DECOR_SEED
	var keep_out: Array = []   # [point, radius]
	keep_out.append([WorldSim.OBSERVATORY, WorldSim.OBSERVATORY_RADIUS + 200.0])
	for c: Vector2 in WorldSim.CASTLES:
		keep_out.append([c, WorldSim.CASTLE_RADIUS + 160.0])
	for t: Dictionary in world.towns:
		keep_out.append([t["pos"], WorldSim.TOWN_RADIUS + 140.0])
	for l: Dictionary in world.lairs:
		keep_out.append([l["pos"], WorldSim.LAIR_RADIUS + 110.0])
	var roads: Array = []
	# Roads: castle -> town -> Observatory.
	for t: Dictionary in world.towns:
		var castle: Vector2 = WorldSim.CASTLES[WorldSim.ZONES.find(t["zone"])]
		roads.append(_road_points(castle, t["pos"]))
		roads.append(_road_points(t["pos"], WorldSim.OBSERVATORY))
		_road(castle, t["pos"])
		_road(t["pos"], WorldSim.OBSERVATORY)
	var placed: Array = []
	var cell := DECOR_SPACING
	var buckets := {}
	if _prova_ab:
		_ab_mass = FastNoiseLite.new()
		_ab_mass.seed = 31
		_ab_mass.frequency = 0.0011
		_ab_kind = FastNoiseLite.new()
		_ab_kind.seed = 32
		_ab_kind.frequency = 0.0007
	for i in DECOR_TRIES + (AB_EXTRA_TRIES if _prova_ab and not "extra" in _ab_senza else 0):
		var p := Vector2(rng.randf_range(80, WorldSim.MAP_SIZE.x - 80), rng.randf_range(160, WorldSim.MAP_SIZE.y - 40))
		var pick := rng.randf()
		var keep := rng.randf()
		var flip := rng.randf() < 0.5
		var sc := rng.randf_range(0.85, 1.15)
		if _blocked(p, keep_out, roads):
			continue
		var zone := _visual_zone(p)
		var kind := _ab_place(p, zone) if _prova_ab else ""
		if kind == "radura" or (kind.is_empty() and i >= DECOR_TRIES):
			continue
		var spacing: float = AB_SPACING.get(kind, DECOR_SPACING)
		var b := Vector2i(int(p.x / cell), int(p.y / cell))
		var near := false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for q: Vector2 in buckets.get(b + Vector2i(dx, dy), []):
					if q.distance_to(p) < spacing:
						near = true
		if near:
			continue
		var list: Array = _decor_tex.get(zone, [])
		if not buckets.has(b):
			buckets[b] = []
		(buckets[b] as Array).append(p)   # a skipped spot stays empty: no refill next to it
		if list.is_empty() or keep > (0.85 if kind in ["massa1", "massa2"] else 0.45 if kind == "sparso" \
				else float(DECOR_DENSITY.get(zone, 1.0))):
			continue
		var idx := _pick_decor(zone, list.size(), pick) if kind.is_empty() else _ab_pick(zone, kind, pick)
		if not kind.is_empty():   # B: sizes vary, the masses' edges thin out
			sc = lerpf(0.7, 1.2, fposmod(keep * 7.31, 1.0)) * (0.75 if kind == "massa2" and zone in ["monti", "rovine"] else 1.0) \
				* (AB_SHEET2_SCALE if idx >= 8 else 1.0)
		var tex: Texture2D = list[idx]
		var s := Sprite2D.new()
		s.texture = tex
		s.position = p
		var flat: bool = (DECOR_FLAT.get(zone, []) as Array).has(idx) or (not kind.is_empty() and (AB_FLAT[zone] as Array).has(idx))
		var small: bool = (DECOR_SMALL.get(zone, []) as Array).has(idx)
		var k := DECOR_SCALE * sc * (0.7 if small else 1.0)
		s.scale = Vector2(-k if flip else k, k * (1.0 if flat else _upright()))
		var hgt := float(tex.get_height())
		s.offset = Vector2(0, -hgt * 0.42) if not flat else Vector2.ZERO
		if flat:
			s.z_index = -1   # under everything standing
		var sway := 0.0 if flat else float((DECOR_WIND.get(zone, {}) as Dictionary).get(idx, 0.0))
		s.material = _prop_mat(sway if _fx_on else 0.0, flat, zone if _prova_ab else "")
		_ysort.add_child(s)
		if not flat and not (_prova_ab and (zone in AB_NO_SHADOW or "ombre" in _ab_senza)):
			_cast_shadow(s)
		placed.append(p)


## B: what kind of place p is: one of its land's two masses, a clearing (empty) or open land with a
## few lone things.
func _ab_place(p: Vector2, zone: String) -> String:
	var m := _ab_mass.get_noise_2dv(p)
	if m > float(AB_MASS_AT.get(zone, 0.2)):
		return "massa1" if _ab_kind.get_noise_2dv(p) > -0.05 else "massa2"
	if m < -0.12:
		return "radura"
	return "sparso"


func _ab_pick(zone: String, kind: String, r: float) -> int:
	var w: Dictionary = AB_PROPS[zone][kind]
	var total := 0.0
	for k: int in w:
		total += float(w[k])
	var t := r * total
	for k: int in w:
		t -= float(w[k])
		if t <= 0.0:
			return k
	return int(w.keys()[0])


func _pick_decor(zone: String, count: int, r: float) -> int:
	var rare: Array = DECOR_RARE.get(zone, [])
	var total := 0.0
	for i in count:
		total += DECOR_RARE_WEIGHT if rare.has(i) else 1.0
	var acc := 0.0
	for i in count:
		acc += (DECOR_RARE_WEIGHT if rare.has(i) else 1.0) / total
		if r < acc:
			return i
	return count - 1


func _blocked(p: Vector2, keep_out: Array, roads: Array) -> bool:
	for k: Array in keep_out:
		if p.distance_to(k[0]) < float(k[1]):
			return true
	for pts: PackedVector2Array in roads:
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < 110.0:
				return true
	return false


func _process(delta: float) -> void:
	Watchdog.step = "mappa (disegno)"
	_time += delta
	if world == null:
		return
	if not _decor_built and not world.towns.is_empty() and not world.lairs.is_empty():
		_build_decor()
	if _decor_built:
		_sync_lairs()
		_sync_horses()
		_sync_graves()
	_preload_near_lair()
	if _high_clouds != null:
		_high_clouds.set_shader_parameter("cam", _camera.get_screen_center_position())
	if _debug_cam == Vector2(-1, -1):
		for l: Dictionary in world.lairs:
			if bool(l["busy"]) or bool(l["raided"]):
				_camera.position = l["pos"]
				break
	var me := multiplayer.get_unique_id()
	var seen := {}
	for r: Array in world.others:
		var id := int(r[0])
		seen[id] = true
		var s: Sprite2D = _knights.get(id)
		if s == null:
			s = _make_knight(int(r[4]))
			_knights[id] = s
		var target := Vector2(float(r[1]), float(r[2]))
		if s.position.distance_to(target) > 600.0:
			s.position = target
		var step := target - s.position
		var before := s.position
		s.position = s.position.lerp(target, 1.0 - exp(-14.0 * delta))
		if absf(step.x) > 2.0:
			s.scale.x = absf(s.scale.x) * signf(step.x)
		var st := int(r[3])
		_mounted[id] = r.size() > 6 and bool(r[6])
		_fighting[id] = st == WorldSim.PState.FIGHT
		_pose_knight(id, s, step.length() > 3.0, delta, s.position.distance_to(before), step)
		_light_knight(s)
		s.visible = not st in [WorldSim.PState.DEAD, WorldSim.PState.OUT]
		s.modulate.a = 0.55 if bool(r[5]) else 1.0
		if id == me:
			_me_moving = step.length() > 3.0 and st == WorldSim.PState.FREE
		if id == me and _debug_cam == Vector2.INF and st != WorldSim.PState.OUT:
			_camera.position = s.position
		_sync_ghost(id, s)
	for id: int in _knights.keys():
		if not seen.has(id):
			(_knights[id] as Node).queue_free()
			_knights.erase(id)
			if _ghosts.has(id):
				(_ghosts[id] as Node).queue_free()
				_ghosts.erase(id)
	_spectate(delta)
	_update_air(delta)
	_update_ambience(delta)
	_update_loot_panel()
	_near_view = _view_area()
	_castellano_back()
	if _home_at_start and world.me.has("shop"):
		_home_at_start = false
		if not shop_open():
			open_shop()
		if shop_open():   # the Castellano comes to meet him: shall he teach him to fight?
			village.open_castellano("offerta")
	# Test: UI_CASTELLANO=<line> opens the castle's Castellano saying it (offerta, menu, pozioni...);
	# UI_CASTELLANO=lezione|prova goes straight to his arena (with --bot the lesson plays itself).
	var cast := OS.get_environment("UI_CASTELLANO")
	if cast != "" and not _cast_test_done and world.me.has("shop"):
		_cast_test_done = true
		open_shop()
		if cast in WorldSim.TRAINING:
			castellano_after = cast
			world.request_training.rpc_id(1, cast)
		elif shop_open():
			village.open_castellano(cast)
	if OS.get_environment("UI_TEST") in ["shop", "castello"] and not _ui_test_done and world.me.has("shop"):
		_ui_test_done = true
		open_shop()
		if OS.get_environment("UI_MERCHANT") != "":
			village._enter_shop(OS.get_environment("UI_MERCHANT"))
	queue_redraw()
	_overlay.queue_redraw()
	# The breath of the lairs and the windows of the places: only those near the screen move (all of
	# them, every frame, were most of the map's drawing). The others keep their last picture until
	# they come near again, drawn anew before they show.
	for life: Node2D in _lair_life.values():
		if _near_view.has_point(life.global_position):
			life.queue_redraw()
	for life: Node2D in _place_life:
		if _near_view.has_point(life.global_position):
			life.queue_redraw()
	_wards.queue_redraw()
	if _text_layer != null:
		_text_layer.queue_redraw()
	_hud.queue_redraw()


## A knight behind a lair, a building or a big tree shows through it as a pale silhouette.
func _sync_ghost(id: int, s: Sprite2D) -> void:
	if GHOST_SHADER == null:
		GHOST_SHADER = Shader.new()
		GHOST_SHADER.code = GHOST_SHADER_CODE
	var hidden := s.visible and _hidden(s)
	var g: Sprite2D = _ghosts.get(id)
	if not hidden:
		if g != null:
			g.visible = false
		return
	if g == null:
		g = Sprite2D.new()
		var mat := ShaderMaterial.new()
		mat.shader = GHOST_SHADER
		var tint: Vector3 = (s.material as ShaderMaterial).get_shader_parameter("tint")
		mat.set_shader_parameter("tint", Color(tint.x, tint.y, tint.z).lightened(0.35))
		g.material = mat
		_overlay.add_child(g)
		_ghosts[id] = g
	g.visible = true
	g.texture = s.texture
	g.centered = s.centered
	g.offset = s.offset
	g.position = s.position
	g.rotation = s.rotation
	g.scale = s.scale
	g.modulate = Color(1, 1, 1, s.modulate.a)


## Is a good part of this knight behind something standing in front of him?
func _hidden(k: Sprite2D) -> bool:
	var body := k.get_transform() * k.get_rect()
	var pts := [body.get_center(), body.get_center() + Vector2(0, body.size.y * 0.25),
		body.get_center() - Vector2(0, body.size.y * 0.25)]
	var covered := 0
	for pt: Vector2 in pts:
		for c in _ysort.get_children():
			if c == k or not (c is Sprite2D) or _knights.values().has(c) or c.z_index < 0:
				continue
			var o := c as Sprite2D
			if o.position.y <= k.position.y or absf(o.position.x - pt.x) > 500.0 or o.position.y - pt.y > 900.0:
				continue
			if _solid_at(o, pt):
				covered += 1
				break
	return covered >= 2


func _solid_at(o: Sprite2D, world_pt: Vector2) -> bool:
	if o.texture == null:
		return false
	var local := o.get_transform().affine_inverse() * world_pt
	var size := o.texture.get_size()
	var px := local - o.offset + (size * 0.5 if o.centered else Vector2.ZERO)
	if px.x < 0.0 or px.y < 0.0 or px.x >= size.x or px.y >= size.y:
		return false
	var rid := o.texture.get_rid()
	if not _alpha_img.has(rid):
		_alpha_img[rid] = o.texture.get_image()
	var img: Image = _alpha_img[rid]
	return img != null and img.get_pixel(int(px.x), int(px.y)).a > 0.5


# --- Atmosphere ---------------------------------------------------------------------

## A building or lair sits in the ground instead of on it: its painted foot melts into the terrain
## and takes its colour, a soft dark rings its foot, and its cast shadow is light and soft.
func _ground_marker(s: Sprite2D, name: String, p: Vector2, width: float) -> void:
	var zone := _visual_zone(p)
	var key := name + "/" + zone
	if not _marker_mats.has(key):
		var melt: Array = MARKER_MELT[name]
		var m := ShaderMaterial.new()
		m.shader = PROP_SHADER
		m.set_shader_parameter("amount", 0.0)
		m.set_shader_parameter("flat_prop", 0.0)
		m.set_shader_parameter("ground_from", float(melt[0]))
		m.set_shader_parameter("reach", float(melt[1]))
		m.set_shader_parameter("darken", 0.55)
		m.set_shader_parameter("ground", _zone_ground(zone))
		m.set_shader_parameter("grade", 0.95)
		m.set_shader_parameter("desat", 0.06)
		_marker_mats[key] = m
	s.material = _marker_mats[key]
	# The dark round the foot, on the ground (behind the picture).
	if _contact_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 1))
		g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.5, Color(0, 0, 0, 0.55))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_contact_tex = gt
	var c := Sprite2D.new()
	c.texture = _contact_tex
	c.show_behind_parent = true
	c.modulate = Color(1, 1, 1, CONTACT_SHADE)
	# In the picture's own pixels (the sprite is scaled): as wide as the building, flat.
	var k := absf(s.scale.x)
	c.scale = Vector2(width * 1.15 / k, width * 0.42 / absf(s.scale.y)) / 128.0
	c.position = Vector2(0, -width * 0.06 / absf(s.scale.y))
	s.add_child(c)
	var light := _light_at(p).duplicate()
	light["shadow"] = MARKER_SHADOW
	var sh := SceneLight.make_shadow(light)
	(sh.material as ShaderMaterial).set_shader_parameter("soft", MARKER_SHADOW_SOFT)
	sh.show_behind_parent = true
	s.add_child(sh)
	SceneLight.lay_child_shadow(sh, s, light)


## The mean colour of a zone's terrain, a little darker (what a building's foot melts into).
func _zone_ground(zone: String) -> Color:
	if not _ground_col.has(zone):
		var c := Color(0.2, 0.16, 0.1)
		var path := "res://assets/map/terreno_%s.png" % zone
		if ResFile.exists(path):
			var img := ResFile.image(path)
			if img.is_compressed():
				img.decompress()
			img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
			c = img.get_pixel(0, 0).darkened(0.25)
		_ground_col[zone] = c
	return _ground_col[zone]


## A prop or building casts its shadow on the ground, with the same sun as the knights.
func _cast_shadow(s: Sprite2D) -> void:
	if _prova_ab:
		_cast_pool(s)
		return
	var sh := SceneLight.make_shadow(_light_at(s.position))
	sh.show_behind_parent = true
	s.add_child(sh)
	SceneLight.lay_child_shadow(sh, s, _light_at(s.position))


## Trial: the soft pool of shadow at a prop's foot (see AB_SHADOW_FLAT).
func _cast_pool(s: Sprite2D) -> void:
	var light := _light_at(s.position)
	var key := "pozza/%.3f" % float(light["shadow"])
	if not _wind_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = PROP_SHADOW_SHADER
		m.set_shader_parameter("strength", float(light["shadow"]) * AB_SHADOW_DARK / MAP_SHADOW)
		m.set_shader_parameter("soft", AB_SHADOW_SOFT)
		m.set_shader_parameter("foot_v", 0.5 - s.offset.y / float(s.texture.get_height()))
		_wind_mats[key] = m
	var used := _used_rect(s.texture)
	var tall := float(used.size.y) / maxf(1.0, float(used.size.x))
	var dy := minf(AB_SHADOW_MAX, AB_SHADOW_FLAT + AB_SHADOW_TALL * tall)
	var d: Vector2 = light["dir"]
	var dx := -d.x * AB_SHADOW_SIDE * dy / AB_SHADOW_MAX
	var sh := Sprite2D.new()
	sh.texture = s.texture
	sh.centered = s.centered
	sh.offset = s.offset
	sh.flip_h = s.flip_h
	sh.material = _wind_mats[key]
	sh.show_behind_parent = true
	var sx := s.scale.x if s.scale.x != 0.0 else 1.0
	var sy := absf(s.scale.y) if s.scale.y != 0.0 else 1.0
	sh.transform = Transform2D(Vector2(1, 0), Vector2(-sy * dx / sx, -dy), Vector2.ZERO)
	s.add_child(sh)


## Trial: the part of a picture that is not see-through. Measured once per picture.
func _used_rect(tex: Texture2D) -> Rect2i:
	var key := "usato/%s" % tex.get_rid()
	if not _wind_mats.has(key):
		_wind_mats[key] = tex.get_image().get_used_rect()
	return _wind_mats[key]


## Material of a map prop: its grass patch melts into the ground, and it may sway.
func _prop_mat(amount: float, flat: bool, zone: String = "") -> ShaderMaterial:
	var key := "%s/%s/%s" % [amount, flat, zone]
	if not _wind_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = PROP_SHADER
		if flat and AB_MELT_FLAT.has(zone):   # trial: paving and slabs lie in the sand, its colour
			for k: String in (AB_MELT_FLAT[zone] as Dictionary):
				m.set_shader_parameter(k, AB_MELT_FLAT[zone][k])
		m.set_shader_parameter("amount", amount)
		m.set_shader_parameter("speed", 1.0 + amount * 0.03)
		m.set_shader_parameter("flat_prop", 1.0 if flat else 0.0)
		if not zone.is_empty():   # trial: the foot melts into this land's own ground colour
			m.set_shader_parameter("ground", _zone_ground(zone))
			for k: String in (AB_MELT.get(zone, {}) as Dictionary):
				if not (flat and (AB_MELT_FLAT.get(zone, {}) as Dictionary).has(k)):
					m.set_shader_parameter(k, AB_MELT[zone][k])
		_wind_mats[key] = m
	return _wind_mats[key]


## The tilted view squashes the screen's height (the ground is seen at a slant): what stands up
## is drawn this much taller, so it keeps its painted proportions on screen.
func _upright() -> float:
	return 1.0 / (1.0 - MAP_TILT * 0.5) if _fx_on else 1.0


## Cloud shadows and zone colour, mist, the floating bits and the tilted view.
func _make_atmosphere() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.008
	noise.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = noise
	if _mask_tex != null:
		for sh: Shader in [CLOUDS_SHADER, MIST_SHADER]:
			var air := Node2D.new()
			air.z_index = 4   # over the props and knights, under names and markers
			var mat := ShaderMaterial.new()
			mat.shader = sh
			mat.set_shader_parameter("clouds", nt)
			mat.set_shader_parameter("zones", _mask_tex)
			mat.set_shader_parameter("map_size", WorldSim.MAP_SIZE)
			air.material = mat
			if sh == MIST_SHADER:
				_mist_mat = mat
			air.draw.connect(func() -> void: air.draw_rect(Rect2(Vector2.ZERO, WorldSim.MAP_SIZE), Color.WHITE))
			add_child(air)
		(_ground.material as ShaderMaterial).set_shader_parameter("sun", SceneLight.NEUTRAL["dir"])
		if _prova_ab:
			_mist_mat.set_shader_parameter("strength", 0.45)   # the clouds now give the air its depth
			for want_shadow: bool in ([] if "nuvole" in _ab_senza else [true, false]):
				var hc := Node2D.new()
				hc.z_index = 4
				var hm := ShaderMaterial.new()
				hm.shader = HIGH_CLOUDS_SHADER
				hm.set_shader_parameter("shadow", want_shadow)
				hm.set_shader_parameter("clouds", nt)
				hc.material = hm
				if not want_shadow:
					_high_clouds = hm
				hc.draw.connect(func() -> void: hc.draw_rect(Rect2(Vector2.ZERO, WorldSim.MAP_SIZE), Color.WHITE))
				add_child(hc)
	for z: String in AIR_BITS:
		_air_bits[z] = _make_bits(AIR_BITS[z])
	for z: String in WEATHER_BITS:
		_weather_bits[z] = _make_bits(WEATHER_BITS[z])
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 3   # over the world, under the HUD (5), the village (8) and the loot (20)
	add_child(_fx_layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = VIEW_SHADER
	vm.set_shader_parameter("tilt", float(OS.get_environment("MAP_TILT")) if OS.get_environment("MAP_TILT") != "" else MAP_TILT)
	# Painted over like the arenas (map_view.gdshader "paint"); UI_PAINT=0 shows the map as drawn.
	vm.set_shader_parameter("paint", float(OS.get_environment("UI_PAINT")) if OS.has_environment("UI_PAINT") \
		else 0.0 if _prova_ab else SpriteKnightView.PAINT)
	rect.material = vm
	_fx_layer.add_child(rect)
	# The weather on the glass, over the tilted view (env MAP_GLASS=0 leaves it out).
	if OS.get_environment("MAP_GLASS") != "0":
		var copy := BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		_fx_layer.add_child(copy)
		_glass = ColorRect.new()
		_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
		_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gm := ShaderMaterial.new()
		gm.shader = GLASS_SHADER
		_glass.material = gm
		_glass.visible = false
		_fx_layer.add_child(_glass)
	_tilt = float(vm.get_shader_parameter("tilt"))
	# The names go over the tilted view, not under it: the paint would smear them into blots.
	var tl := CanvasLayer.new()
	tl.layer = 4   # over the view (3), under the HUD (5)
	add_child(tl)
	_text_layer = Node2D.new()
	_text_layer.draw.connect(_draw_labels)
	tl.add_child(_text_layer)


func _make_bits(cfg: Dictionary) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.z_index = 4
	p.amount = int(cfg["amount"])
	p.lifetime = float(cfg["life"])
	p.preprocess = float(cfg["life"])
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1280, 720) / ZOOM * 0.62
	p.direction = (cfg["drift"] as Vector2).normalized() if (cfg["drift"] as Vector2).length() > 0.0 else Vector2.RIGHT
	p.spread = 35.0
	p.initial_velocity_min = (cfg["drift"] as Vector2).length() * 0.5
	p.initial_velocity_max = (cfg["drift"] as Vector2).length() * 1.3
	p.gravity = Vector2(0, float(cfg["fall"]))
	p.angular_velocity_min = -float(cfg["spin"])
	p.angular_velocity_max = float(cfg["spin"])
	p.angle_max = 360.0
	if bool(cfg.get("align", false)):
		p.particle_flag_align_y = true
		p.angle_max = 0.0
	var sz: Vector2 = cfg["size"]
	p.texture = _bit_texture(String(cfg["shape"]))
	p.scale_amount_min = sz.x / 16.0
	p.scale_amount_max = sz.y / 16.0
	var col: Color = cfg["color"]
	var ramp := Gradient.new()
	ramp.set_color(0, Color(col, 0.0))
	ramp.set_color(1, Color(col, 0.0))
	ramp.add_point(0.15, col)
	ramp.add_point(0.8, col)
	p.color_ramp = ramp
	if String(cfg["shape"]) == "glow":
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
	p.modulate.a = 0.0
	add_child(p)
	return p


## 16 px pictures for the floating bits: a soft dot, a glowing dot, a leaf.
func _bit_texture(shape: String) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5)
			var a := 0.0
			match shape:
				"leaf":
					a = 1.0 - smoothstep(0.75, 1.0, Vector2(d.x / 7.5, d.y / 3.6).length())
				"glow":
					a = pow(maxf(0.0, 1.0 - d.length() / 7.5), 2.2)
				"streak":   # a raindrop: a thin line, along y
					a = (1.0 - smoothstep(0.3, 1.0, absf(d.x) / 1.6)) * (1.0 - smoothstep(0.6, 1.0, absf(d.y) / 7.5))
				"puff":     # a bank of fog: very soft all the way
					a = pow(maxf(0.0, 1.0 - d.length() / 7.5), 1.6) * 0.8
				_:
					a = 1.0 - smoothstep(0.5, 1.0, d.length() / 7.5)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## The floating bits follow the camera and fade in and out with the zone it looks at.
func _update_air(delta: float) -> void:
	if _air_bits.is_empty():
		return
	var at := _camera.get_screen_center_position()
	var zone := _visual_zone(at.clamp(Vector2.ZERO, WorldSim.MAP_SIZE - Vector2.ONE))
	for z: String in _air_bits:
		var p: CPUParticles2D = _air_bits[z]
		p.position = at
		var want := 1.0 if z == zone else 0.0
		p.modulate.a = move_toward(p.modulate.a, want, delta * 0.5)
		p.emitting = p.modulate.a > 0.0 or want > 0.0
	_update_weather(delta, at, zone)


## The foul weather of a land: its veil in map_mist (over the whole land, seen from anywhere), its
## bits round the camera while the camera looks at that land, the rain heard.
func _update_weather(delta: float, at: Vector2, zone: String) -> void:
	var w: Dictionary = world.me.get("weather", {})
	var foul := str(w.get("zone", "")) if bool(w.get("on", false)) else ""
	var target := Vector4.ZERO
	for i in WorldSim.ZONES.size():
		if WorldSim.ZONES[i] == foul:
			target[i] = 1.0
	for i in 4:
		_storm[i] = move_toward(_storm[i], target[i], delta / WEATHER_FADE)
	if _mist_mat != null:
		_mist_mat.set_shader_parameter("storm", _storm)
	if _glass != null:
		# Only while the camera looks at the land under the weather; less for its own house.
		var strength := 1.0 if bool(world.me.get("weather_hits", false)) else GLASS_SPARED
		var shown := false
		for i in 4:
			var want: float = _storm[i] * strength if WorldSim.ZONES[i] == zone and _active else 0.0
			_glass_on[i] = move_toward(_glass_on[i], want, delta / GLASS_FADE)
			(_glass.material as ShaderMaterial).set_shader_parameter(GLASS_PARAM[i], _glass_on[i])
			shown = shown or _glass_on[i] > 0.001
		_glass.visible = shown
	for z: String in _weather_bits:
		var p: CPUParticles2D = _weather_bits[z]
		p.position = at
		var k: float = _storm[WorldSim.ZONES.find(z)] if z == zone else 0.0
		p.modulate.a = move_toward(p.modulate.a, k, delta * 0.5)
		p.emitting = p.modulate.a > 0.0
	# Heard while the camera looks at that land: from inside a shop, muffled and lower; not in a fight.
	if _weather_sound == null:
		_weather_sound = WeatherSound.new()
		add_child(_weather_sound)
	var heard_zone := foul if foul == zone and _active else ""
	var inside := shop_open() and village.mode == "shop"
	var i_foul := WorldSim.ZONES.find(foul)
	_weather_sound.set_weather(heard_zone, _storm[i_foul] if i_foul >= 0 else 0.0, inside)
	# Its lightning: over the map, or over the town square (under its names); not inside a shop.
	if not shop_open():
		_weather_sound.flash_parent = _fx_layer
	else:
		_weather_sound.flash_parent = null if inside else (village._weather if village._weather != null else village)
	# The glass starts icing over: its crackle, once (the town square plays its own, WeatherFX.add_glass).
	if _glass != null and _glass_on[3] > 0.0 and not _frost_heard and not shop_open():
		_frost_heard = true
		WeatherSound.frost(self, 1.0 if bool(world.me.get("weather_hits", false)) else GLASS_SPARED)
	elif _glass_on[3] <= 0.0:
		_frost_heard = false


## The sound of each zone (assets/audio/mappa/<zona>.ogg), a loop on the effects bus. The one the
## camera looks at fades in and the others fade out; all fade away in a fight, and drop low in town.
const AMBIENCE_DIR := "res://assets/audio/mappa/"
const AMBIENCE_DB := -24.0       # the loops are normalised to -20 LUFS
const AMBIENCE_FADE := 2.5       # seconds to fade a zone in or out
const AMBIENCE_IN_TOWN := 0.3    # loudness under the town square
## The map's music (scripts/music.gd): the zone the camera looks at, the Observatory's near it;
## lower in a town square, none in a fight (the fight's own takes over).
const OBSERVATORY_MUSIC := 900.0     # how near the Observatory its music begins
const MUSIC_IN_TOWN_DB := -6.0


## The map the camera shows, grown by most of a screen on each side: the tilted view shows a little
## more than the camera's rectangle, and what is drawn just outside is ready when the view moves.
func _view_area() -> Rect2:
	var size := get_viewport_rect().size / _camera.zoom
	return Rect2(_camera.get_screen_center_position() - size * 0.5, size).grow(maxf(size.x, size.y) * 0.6)


## Something at p, of this reach around it, near enough to the screen to be drawn.
func _near(p: Vector2, reach: float) -> bool:
	return _near_view.grow(reach).has_point(p)


func _exit_tree() -> void:
	Music.want("mappa", "")
	Music.want("citta", "")


func _make_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for z: String in WorldSim.ZONES:
		var path: String = AMBIENCE_DIR + z + ".ogg"
		if not ResFile.exists(path):
			continue
		var stream := ResFile.ogg(path)
		if stream == null:
			continue
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
		p.volume_db = -80.0
		p.set_meta("level", 0.0)
		add_child(p)
		_ambience[z] = p
	_sounds = MapSounds.new()
	add_child(_sounds)


func _update_ambience(delta: float) -> void:
	var seen := _camera.get_screen_center_position().clamp(Vector2.ZERO, WorldSim.MAP_SIZE - Vector2.ONE)
	var zone := _visual_zone(seen)
	var music := ""
	if _active:
		music = "osservatorio" if seen.distance_to(WorldSim.OBSERVATORY) < OBSERVATORY_MUSIC else "mappa_" + zone
	Music.want("mappa", music, MUSIC_IN_TOWN_DB if shop_open() else 0.0)
	if _sounds != null and world.me.has("inv"):
		var me_id := multiplayer.get_unique_id()
		var inv: Dictionary = world.me.get("inv", {})
		var st := int(world.me.get("state", 0))
		var lair := _lair_heard()
		_sounds.update(delta, _active, _me_moving, bool(_mounted.get(me_id, false)),
			(inv.get("stones", []) as Array).size(), st == WorldSim.PState.DEAD, st == WorldSim.PState.FIGHT,
			seen, zone, shop_open(), str(lair.get("kind", "")), float(lair.get("dist", INF)))
	if _ambience.is_empty():
		return
	var heard := 0.0
	if _active:
		heard = AMBIENCE_IN_TOWN if shop_open() else 1.0
	for z: String in _ambience:
		var p: AudioStreamPlayer = _ambience[z]
		var level := move_toward(float(p.get_meta("level")), heard if z == zone else 0.0, delta / AMBIENCE_FADE)
		p.set_meta("level", level)
		p.volume_db = AMBIENCE_DB + linear_to_db(level) if level > 0.001 else -80.0
		if level > 0.0 and not p.playing:
			p.play(randf() * p.stream.get_length())   # not always from the same second
		elif level <= 0.0 and p.playing:
			p.stop()


## The nearest open lair to my knight, for its monster's growls (map_sounds.gd): {kind, dist} or {}.
func _lair_heard() -> Dictionary:
	var my := _my_pos()
	if my == Vector2.INF:
		return {}
	var best := {}
	for l: Dictionary in world.lairs:
		if bool(l["busy"]) or bool(l["raided"]):
			continue
		var d := my.distance_to(l["pos"])
		if d < float(best.get("dist", MapSounds.LAIR_HEARD)):
			best = {"kind": Monsters.for_lair(str(l["zone"]), int(l["level"])), "dist": d}
	return best


func _make_knight(color: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _knight_tex
	s.centered = true
	s.offset = Vector2(0, -150)   # stand on the point
	s.scale = Vector2(KNIGHT_SCALE, KNIGHT_SCALE)
	var mat := ShaderMaterial.new()
	mat.shader = TINT_SHADER
	var c: Color = PALETTE[color % PALETTE.size()]
	mat.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	s.material = mat
	var sh := SceneLight.make_shadow(_light_at(Vector2.ZERO))
	sh.show_behind_parent = true
	s.add_child(sh)
	s.set_meta("shadow", sh)
	_ysort.add_child(s)
	return s


## The light of the zone a map knight stands in, and the shadow he casts.
func _light_knight(s: Sprite2D) -> void:
	var light := _light_at(s.position)
	SceneLight.apply(s.material as ShaderMaterial, light, signf(s.scale.x), MAP_RIM_PX)
	var sh: Sprite2D = s.get_meta("shadow", null)
	if sh != null:
		SceneLight.lay_child_shadow(sh, s, light)


## Each zone's light, read from its ground painting; the sun is the same everywhere.
func _light_at(p: Vector2) -> Dictionary:
	var zone := _visual_zone(p)
	if not _zone_light.has(zone):
		var l: Dictionary = SceneLight.analyse("res://assets/map/terreno_%s.png" % zone).duplicate()
		l["dir"] = SceneLight.NEUTRAL["dir"]
		l["shadow"] = MAP_SHADOW
		var rim: Color = l["rim"]
		rim.a = maxf(rim.a, 0.3)
		l["rim"] = rim
		_zone_light[zone] = l
	return _zone_light[zone]


# --- Map drawing (world space) ----------------------------------------------------

func _draw() -> void:
	if world == null:
		return
	_labels[self] = []
	var font := ThemeDB.fallback_font
	# Observatory.
	var o := WorldSim.OBSERVATORY
	var me_at := _my_pos()
	if _near_view.size == Vector2.ZERO:
		_near_view = _view_area()
	if _near(o, WorldSim.OBSERVATORY_RADIUS):
		_safe_band(o, WorldSim.OBSERVATORY_RADIUS, Color(0.98, 0.86, 0.52), me_at)
	if not _marker_tex.has("osservatorio"):
		_tower(o, 1.6, Color("8a8070"))
		_label(font, o + Vector2(0, 70), "Osservatorio", 30, Color("f0e2b8"))
	# Castles.
	for i in WorldSim.CASTLES.size():
		var c: Vector2 = WorldSim.CASTLES[i]
		if not _near(c, WorldSim.CASTLE_RADIUS):
			continue   # the safe bands are many rings each: only those on screen
		_safe_band(c, WorldSim.CASTLE_RADIUS, (PALETTE[i] as Color).lerp(Color.WHITE, 0.25), me_at)
		if _castle_marker(i) == "":
			_castle(c, PALETTE[i])
	# Towns (safe).
	for t: Dictionary in world.towns:
		var p: Vector2 = t["pos"]
		if not _near(p, WorldSim.TOWN_RADIUS):
			continue
		_safe_band(p, WorldSim.TOWN_RADIUS, Color(1.0, 0.82, 0.45), me_at)
		if _town_marker(t) == "":
			_town(p)
			_label(font, p + Vector2(0, 75), t["name"], 26, Color("f0e2b8"))
	# Lairs.
	var my := _my_pos()
	for l: Dictionary in world.lairs:
		if not _near(l["pos"], 300.0):
			continue
		if not _lair_sprites.has(int(l["id"])):
			_lair(l, font, my)
		else:
			_lair_glow(l)



## Over the props: names, fights in progress.
func _draw_overlay() -> void:
	if world == null:
		return
	_canvas = _overlay
	_labels[_overlay] = []
	var font := ThemeDB.fallback_font
	var my := _my_pos()
	for l: Dictionary in world.lairs:
		if _lair_sprites.has(int(l["id"])):
			_lair_marks(l, font, my)
	# Names of the painted places, under the pictures (the pictures would hide them otherwise).
	if _marker_tex.has("osservatorio"):
		_label(font, WorldSim.OBSERVATORY + Vector2(0, 185), "Osservatorio", 30, Color("f0e2b8"))
	for t: Dictionary in world.towns:
		var y := _town_label_y(t)
		if _town_marker(t) != "":
			_label(font, (t["pos"] as Vector2) + Vector2(0, y), t["name"], 26, Color("f0e2b8"))
		# Seen from afar: which merchants are there (not what they sell).
		_merchant_row(_overlay, t.get("merchants", []), (t["pos"] as Vector2) + Vector2(0, y + 40), 1.9)
	# Abandoned horses.
	for h: Dictionary in world.horses:
		if not _marker_tex.has("cavallo_libero"):
			_horse_shape(_overlay, h["pos"], 1.4)
		if my != Vector2.INF and my.distance_to(h["pos"]) < 900.0:
			_label(font, (h["pos"] as Vector2) + Vector2(0, 34), "Cavallo sellato", 20, Color("f0e2b8"))
	# Crosses (hardcore): drawn when there is no picture; near one, whose it is.
	for g: Dictionary in world.graves:
		if not _marker_tex.has("croce"):
			_cross_shape(_overlay, g["pos"], 1.3, bool(g["empty"]))
		if my != Vector2.INF and my.distance_to(g["pos"]) < 900.0:
			_label(font, (g["pos"] as Vector2) + Vector2(0, 34), tr("Croce di %s") % str(g["name"]), 20,
				Color("b8b0a0") if bool(g["empty"]) else Color("f0e2b8"))
	# Lairs the tavern talk pointed at.
	for zone: String in world.me.get("rumours", {}):
		var r: Dictionary = world.me["rumours"][zone]
		if int(r.get("level", 0)) >= 3:
			for l: Dictionary in world.lairs:
				if int(l["id"]) == int(r["lair"]):
					_label(font, (l["pos"] as Vector2) + Vector2(0, -250), tr("Qui c'è il %s, dicono") % tr(WorldSim.seal_name(zone)), 22, GOLD_EDGE)
	for id: int in _knights:
		var s: Sprite2D = _knights[id]
		if s.visible:
			var top := -MOUNTED_HEIGHT + 5.0 if bool(_mounted.get(id, false)) else -115.0
			_label(font, s.position + Vector2(0, top), str(world.names.get(id, "?")), 22, Color("f3ead2"))
			if _ward_left.has(id) and _text_layer != null:   # protected: a shield over the name, emptying
				_labels[_canvas].append([s.position + Vector2(0, top - 34.0), "", 1, Color.WHITE, _ward_left[id]])
			if bool(_mounted.get(id, false)) and not _marker_tex.has("cavaliere_a_cavallo"):   # no picture: a horseshoe over the name
				_merchant_glyph(_overlay, "maniscalco", s.position + Vector2(0, -150), 1.1)
	for r: Array in world.others:
		var st := int(r[3])
		var pos := Vector2(float(r[1]), float(r[2]))
		if st == WorldSim.PState.FIGHT or st == WorldSim.PState.LOOT:
			var mark := _fight_mark(int(r[0]), pos)
			if mark != Vector2.INF:
				_battle(_overlay, mark + Vector2(0, -40), 1.0, float(r[0]))
	if Demo.on():   # the shut zones: veiled, over everything in them
		for zone: String in WorldSim.ZONES:
			if zone == WorldSim.DEMO_ZONE:
				continue
			var zr := WorldSim.zone_rect(zone)
			for i in DEMO_VEIL_STEPS:   # darker and darker inward from the border: no hard cut
				_overlay.draw_rect(zr.grow(-DEMO_VEIL_FADE * i / DEMO_VEIL_STEPS), Color(0.04, 0.03, 0.02, 0.115))
			_label(font, zr.get_center(), tr(WorldSim.ZONE_NAMES[zone]), 64, Color("f0e2b8"))
			_label(font, zr.get_center() + Vector2(0, 70), tr("Nel gioco completo"), 34, Color(GOLD_EDGE, 0.9))
	_canvas = self


## One pair of crossed swords per fight: at a lair it already has its own (busy); in a duel one,
## between the two. INF: none for this knight.
func _fight_mark(id: int, pos: Vector2) -> Vector2:
	for l: Dictionary in world.lairs:
		if bool(l["busy"]) and pos.distance_to(l["pos"]) <= PRELOAD_RADIUS:
			return Vector2.INF
	for r: Array in world.others:
		var st := int(r[3])
		var other := Vector2(float(r[1]), float(r[2]))
		if int(r[0]) != id and (st == WorldSim.PState.FIGHT or st == WorldSim.PState.LOOT) \
				and pos.distance_to(other) <= PRELOAD_RADIUS:
			return Vector2.INF if int(r[0]) < id else (pos + other) * 0.5
	return pos


func _road_points(a: Vector2, b: Vector2) -> PackedVector2Array:
	var mid := (a + b) * 0.5 + (b - a).orthogonal().normalized() * 120.0
	var side := (b - a).orthogonal().normalized()
	var seed := fmod(absf(a.x * 0.013 + a.y * 0.007 + b.x * 0.011 + b.y * 0.017), 100.0)
	var n := maxi(24, int(a.distance_to(b) / 40.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		# A trodden path does not follow the curve exactly: it wanders a little (not at its ends).
		var wander := (sin(t * 9.0 + seed) * 0.6 + sin(t * 23.0 + seed * 1.7) * 0.4) * sin(t * PI)
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t) + side * wander * ROAD_WOBBLE)
	return pts


## A road on the ground (under the props): trodden earth with soft, ragged edges and two ruts.
func _road(a: Vector2, b: Vector2) -> void:
	if _road_tex == null:
		_road_tex = _make_road_texture()
	var l := Line2D.new()
	l.points = _road_points(a, b)
	l.width = ROAD_WIDTH
	l.texture = _road_tex
	l.texture_mode = Line2D.LINE_TEXTURE_TILE
	l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.antialiased = true
	l.z_index = -2   # over the terrain, under the flat props and everything standing
	add_child(l)


## The road's picture, along its length (tiled) and across it: worn earth, darker in two ruts,
## its edges fraying into the grass.
func _make_road_texture() -> Texture2D:
	var w := 512
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.035
	var fine := FastNoiseLite.new()
	fine.seed = 11
	fine.frequency = 0.18
	# Darker than the ground round it: trodden, damp earth (a light road reads as a beam of
	# light under the map's haze).
	var earth := Color(0.27, 0.21, 0.14)
	var worn := Color(0.36, 0.29, 0.2)
	var rut := Color(0.14, 0.11, 0.07)
	for x in w:
		for y in h:
			var v := absf((y + 0.5) / h * 2.0 - 1.0)   # 0 in the middle, 1 at the edges
			var ragged := noise.get_noise_2d(x, y * 0.3) * 0.22 + fine.get_noise_2d(x, y) * 0.08
			var body := 1.0 - smoothstep(0.45, 0.95, v + ragged)
			var c := earth.lerp(worn, (1.0 - smoothstep(0.0, 0.3, v)) * 0.6)
			var ruts := exp(-pow((v - 0.42) / 0.07, 2.0)) * (0.7 + 0.3 * fine.get_noise_2d(x * 0.5, 3.0))
			c = c.lerp(rut, clampf(ruts, 0.0, 1.0) * 0.6)
			c = c.lightened(fine.get_noise_2d(x, y) * 0.08)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, body * (0.72 + 0.2 * ruts)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _label(_font: Font, p: Vector2, text: String, size: int, col: Color) -> void:
	text = tr(text)   # a key drawn as it is; a text built with % is already translated
	if _text_layer != null:
		_labels[_canvas].append([p, text, size, col])   # drawn by _draw_labels, over the tilted view
		return
	var z := _canvas.get_global_transform_with_canvas().get_scale().x
	_canvas.draw_set_transform(p, 0.0, Vector2.ONE / z)
	Ink.label(_canvas, Vector2.ZERO, text, size * z, col)
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const LABEL_MAX := 64.0   # px: the biggest a name on the map is drawn (close to the camera)

## The labels of this frame, where the tilted view shows their spot (map_view.gdshader maps a screen
## point uv to the picture point s; here the other way), at the size the view magnifies them to.
func _draw_labels() -> void:
	if not is_visible_in_tree():
		return   # the map is hidden (a fight, a square): its names with it
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var total := 1.0 - _tilt * 0.5
	for ci: CanvasItem in _labels:
		if not is_instance_valid(ci) or not ci.is_visible_in_tree():
			continue
		var xf := ci.get_global_transform_with_canvas()
		var z := xf.get_scale().x
		for l: Array in _labels[ci]:
			var s: Vector2 = xf * (l[0] as Vector2) / view
			var y := s.y if _tilt <= 0.0 else (1.0 - sqrt(maxf(0.0, 1.0 - 2.0 * _tilt * s.y * total))) / _tilt
			var w := (1.0 - _tilt * y) / total
			var x := 0.5 + (s.x - 0.5) / (w * total)
			# Off the screen (past the bottom the tilt magnifies a name up to ~1700 px): not drawn.
			# Every new font size rasterizes its glyphs anew, and the huge ones froze the map for
			# hundreds of ms (once 3 s) and broke the text server's 4096 px limit.
			if w <= 0.05 or y < -0.15 or y > 1.15 or x < -0.4 or x > 1.4:
				continue
			if l.size() > 4:
				_ward_badge(_text_layer, Vector2(x, y) * view, z / (w * total), float(l[4]))
			else:
				# In 2 px steps, at most LABEL_MAX: fewer sizes for the font to rasterize while the view moves.
				var px := minf(float(l[2]) * z / (w * total), LABEL_MAX)
				Ink.label(_text_layer, Vector2(x, y) * view, l[1], roundf(px * 0.5) * 2.0, l[3])


func _tower(p: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(p + Vector2(-22, -110) * s, Vector2(44, 110) * s), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-30, -110) * s, p + Vector2(30, -110) * s, p + Vector2(0, -160) * s]), col.darkened(0.3))
	draw_rect(Rect2(p + Vector2(-7, -85) * s, Vector2(14, 18) * s), Color("f2d27a"))


func _castle(p: Vector2, banner: Color) -> void:
	var stone := Color("7d7468")
	draw_rect(Rect2(p + Vector2(-80, -70), Vector2(160, 70)), stone)
	for x in [-80, -20, 40]:
		draw_rect(Rect2(p + Vector2(x, -110), Vector2(40, 110)), stone.darkened(0.1))
		for b in 3:
			draw_rect(Rect2(p + Vector2(x + b * 15, -122), Vector2(10, 12)), stone.darkened(0.1))
	draw_rect(Rect2(p + Vector2(-14, -40), Vector2(28, 40)), Color("2a2420"))
	draw_line(p + Vector2(0, -110), p + Vector2(0, -170), Color("3a2f2a"), 4.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -170), p + Vector2(50, -155), p + Vector2(0, -140)]), banner)


func _town(p: Vector2) -> void:
	for h: Vector2 in [Vector2(-60, 10), Vector2(10, -20), Vector2(60, 20), Vector2(-15, 40)]:
		var b := p + h
		draw_rect(Rect2(b + Vector2(-22, -26), Vector2(44, 26)), Color("8a6e4b"))
		draw_colored_polygon(PackedVector2Array([b + Vector2(-28, -26), b + Vector2(28, -26), b + Vector2(0, -50)]), Color("6b3a2a"))
		draw_rect(Rect2(b + Vector2(-5, -14), Vector2(10, 14)), Color("2a2420"))


func _lair(l: Dictionary, font: Font, my: Vector2) -> void:
	var p: Vector2 = l["pos"]
	var lv := int(l["level"])
	var raided := bool(l["raided"])
	var rock := Color("4a4038") if not raided else Color("3a3632")
	draw_colored_polygon(PackedVector2Array([p + Vector2(-70, 10), p + Vector2(-50, -50), p + Vector2(0, -75),
		p + Vector2(55, -45), p + Vector2(72, 10)]), rock)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-30, 10), p + Vector2(-20, -28), p + Vector2(0, -38),
		p + Vector2(22, -26), p + Vector2(30, 10)]), Color("0e0b09"))
	for i in lv:
		_disc(self, p + Vector2(-16 + i * 16, 26), 6.0, LEVEL_COLORS[lv] if not raided else Color("6b625a"))
	if raided:
		draw_line(p + Vector2(-26, -34), p + Vector2(26, 6), Color("c9b37a", 0.8), 5.0)
		draw_line(p + Vector2(26, -34), p + Vector2(-26, 6), Color("c9b37a", 0.8), 5.0)
	if bool(l["busy"]):
		_battle(_canvas, p, 1.0, float(l["id"]))
	if my != Vector2.INF and my.distance_to(p) < 900.0:
		var txt := tr("%s (liv. %d)%s") % [tr(l["monster"]), lv, (tr(" - depredata, riapre tra %s") % _mmss(world.shut_left(l))) if raided else ""]
		_label(font, p + Vector2(0, 62), txt, 20, Color("f0e2b8") if not raided else Color("b8ad98"))


## Under a painted lair: a soft pool of its level colour, so lairs stand out from the props.
func _lair_glow(l: Dictionary) -> void:
	var p: Vector2 = l["pos"]
	var col: Color = LEVEL_COLORS[int(l["level"])] if not bool(l["raided"]) else Color("6b625a")
	var pulse := 0.5 + 0.5 * sin(_time * 2.0 + float(l["id"]))
	draw_set_transform(p + Vector2(0, -20), 0.0, Vector2(1.0, 0.5))
	for i in 4:
		_disc(self, Vector2.ZERO, 300.0 - i * 55.0, Color(col, 0.09 + 0.05 * pulse))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Over a painted lair: level pips, a cross once raided, swords while someone fights there, name.
func _lair_marks(l: Dictionary, font: Font, my: Vector2) -> void:
	var p: Vector2 = l["pos"]
	var lv := int(l["level"])
	var raided := bool(l["raided"])
	for i in lv:
		var c := p + Vector2(-18 + i * 18, 62)
		_disc(_overlay, c, 8.0, Color(0, 0, 0, 0.6))
		_disc(_overlay, c, 6.0, LEVEL_COLORS[lv] if not raided else Color("6b625a"))
	# A raided lair is boarded up, a fight inside shows at its mouth: both drawn over the picture
	# (_draw_lair_life).
	if my != Vector2.INF and my.distance_to(p) < 900.0:
		var txt := tr("%s (liv. %d)%s") % [tr(l["monster"]), lv, (tr(" - depredata, riapre tra %s") % _mmss(world.shut_left(l))) if raided else ""]
		_label(font, p + Vector2(0, 95), txt, 20, Color("f0e2b8") if not raided else Color("b8ad98"))


## A fight going on at p: a hot glow beating like blows landing, dust and smoke rising, sparks
## thrown up. u: the canvas's pixels per map pixel (a lair picture's are bigger).
func _battle(c: CanvasItem, p: Vector2, u: float, seed: float) -> void:
	var t := _time + seed * 1.37
	var beat := pow(absf(sin(t * 4.0)), 6.0)
	_soft(c, p, 75.0 * u * (0.8 + 0.4 * beat), Color(1.0, 0.55, 0.2, 0.2 + 0.25 * beat))
	for i in 5:
		var ph := fposmod(t * 0.35 + i / 5.0, 1.0)
		var q := p + Vector2(sin(i * 2.3 + t * 0.8) * 30.0, -ph * 170.0 - 20.0) * u
		_soft(c, q, (25.0 + 55.0 * ph) * u, Color(0.16, 0.13, 0.11, 0.3 * sin(ph * PI)))
	for i in 9:
		var ph := fposmod(t * 0.9 + i * 0.137, 1.0)
		var q := p + (Vector2(sin(i * 12.9898) * 0.8, -1.0) * ph * 130.0 + Vector2(0, ph * ph * 70.0)) * u
		_disc(c, q, 4.0 * u * (1.0 - ph * 0.7), Color(1.0, 0.8, 0.4, 1.0 - ph))


## A soft round blot of colour (four rings of fading alpha): mist, smoke, glow.
## A castle's or an outpost's life (PLACE_LIFE), drawn over its picture in its pixels. Each window
## has its own slow rhythm: lit for a while, dark for a while, fading between (a castle's dark
## windows: about half lit at any time); the painted-lit ones and the lanterns only flicker.
func _draw_place_life(c: Node2D, name: String, seed: int) -> void:
	var s := c.get_parent() as Sprite2D
	if s == null:
		return
	var info: Dictionary = PLACE_LIFE[name]
	var org := s.offset - s.texture.get_size() * 0.5
	var t := _time
	var half: Vector2 = info.get("win", Vector2(8, 14))
	var i := 0
	for w: Vector2 in info.get("dark", []):   # windows that come and go
		var h := hash(Vector2i(seed, i))
		var period := 14.0 + float(h % 1000) / 1000.0 * 22.0
		var ph := fposmod(t / period + float((h >> 10) % 1000) / 1000.0, 1.0)
		var on := smoothstep(0.0, 0.06, ph) * (1.0 - smoothstep(0.5, 0.56, ph))   # lit for half its period
		if on > 0.01:
			_window_glow(c, org + w, half, on * _flicker(t, h))
		i += 1
	for w: Vector2 in info.get("lit", []):
		_window_glow(c, org + w, half, 0.75 * _flicker(t, hash(Vector2i(seed, i))))
		i += 1
	for p: Vector2 in info.get("lamps", []):
		var f := _flicker(t * 1.6, hash(Vector2i(seed, i)))
		_soft(c, org + p, 26.0 + 4.0 * f, Color(1.0, 0.7, 0.3, 0.22 * f))
		_disc(c, org + p, 5.0, Color(1.0, 0.85, 0.5, 0.8 * f))
		i += 1
	for p: Vector2 in info.get("smoke", []):   # puffs rising, leaning with the wind, swelling and thinning
		for k in 7:
			var ph := fposmod(t * 0.11 + k / 7.0 + float(i) * 0.37, 1.0)
			var q := org + p + Vector2(ph * ph * 70.0 + sin(t * 0.7 + k) * 6.0, -ph * 150.0)
			var a := 0.5 * smoothstep(0.0, 0.12, ph) * (1.0 - ph)
			_soft(c, q, 14.0 + ph * 40.0, Color(0.68, 0.66, 0.62, a))
		i += 1


## A candle's unsteady light: about 1, dipping now and then.
func _flicker(t: float, h: int) -> float:
	var o := float(h % 997)
	return 0.82 + 0.1 * sin(t * 7.3 + o) + 0.08 * sin(t * 13.1 + o * 1.7)


func _window_glow(c: Node2D, p: Vector2, half: Vector2, a: float) -> void:
	_soft(c, p, half.y * 2.6, Color(WINDOW_LIGHT, 0.28 * a))   # the light spilling on the wall
	c.draw_rect(Rect2(p - half, half * 2.0), Color(WINDOW_LIGHT, 0.85 * a))
	c.draw_rect(Rect2(p - half * Vector2(0.5, 0.6), half * Vector2(1.0, 1.2)), Color(1.0, 0.86, 0.55, 0.9 * a))


## A soft round glow: once four stacked circles, but every circle drawn is a new polygon made and
## thrown away each frame (most of the map's drawing time on macOS): now one quad of a ready-made
## picture of those same four rings, softened.
func _soft(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	if _soft_tex == null:
		_soft_tex = _make_soft_tex()
	c.draw_texture_rect(_soft_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


static var _soft_tex: Texture2D = null
static var _disc_tex: Texture2D = null


## A filled circle as one quad of a ready-made disc (draw_circle makes and throws away a polygon
## every frame: slow on macOS), its edge a pixel soft at any size.
func _disc(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	if _disc_tex == null:
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(n * 0.5 - d, 0.0, 1.0)))
		img.generate_mipmaps()
		_disc_tex = ImageTexture.create_from_image(img)
	c.draw_texture_rect(_disc_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## The four rings of _soft (radius 1, .78, .56, .34, each 40% opaque), alpha only, edges eased.
static func _make_soft_tex() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			var a := 0.0
			for i in 4:
				var rr := 1.0 - i * 0.22
				a = a + (1.0 - a) * 0.4 * (1.0 - smoothstep(rr - 0.06, rr, d))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## Over a lair's picture, in its pixels: breath drifting out of the mouth and, now and then, two
## eyes in the dark (the colour of its level); a fight inside instead lights the mouth and throws
## sparks and smoke; the torches of the ruins flicker. Raided: boards nailed across, nothing alive.
func _draw_lair_life(c: Node2D, id: int, zone: String) -> void:
	var l := {}
	for x: Dictionary in world.lairs:
		if int(x["id"]) == id:
			l = x
			break
	var s := c.get_parent() as Sprite2D
	if l.is_empty() or s == null or not LAIR_MOUTH.has(zone):
		return
	var org := s.offset - s.texture.get_size() * 0.5   # picture pixel -> this node
	var mouth: Vector2 = org + (LAIR_MOUTH[zone][0] as Vector2)
	var w := float(LAIR_MOUTH[zone][1])
	var u := 1.0 / absf(s.scale.y)                   # picture pixels per map pixel
	var test := OS.get_environment("UI_LAIR")         # to look at it: open, eyes or busy
	if test != "":
		l = l.duplicate()
		l["raided"] = false
		l["busy"] = test == "busy"
	if bool(l["raided"]):
		if _boards == null and ResFile.exists("res://assets/ui/assi_sbarrate.png"):
			_boards = ImageTexture.create_from_image(ResFile.image("res://assets/ui/assi_sbarrate.png"))
		if _boards != null:
			var bw := w * 2.1
			var bh := bw * _boards.get_height() / _boards.get_width()
			c.draw_texture_rect(_boards, Rect2(mouth - Vector2(bw, bh) * 0.5 + Vector2(0, w * 0.1), Vector2(bw, bh)), false,
				Color(1.6, 1.55, 1.5))   # brought back up from the lair's dark shade
		return
	var t := _time + float(id) * 1.7
	var mc: Color = LAIR_MIST[zone]
	for i in 6:   # breath: low mist spilling out of the mouth over the ground, spreading and thinning
		var ph := fposmod(t * 0.09 + i / 6.0, 1.0)
		var side := (i - 2.5) / 2.5
		var p := mouth + Vector2(side * w * (0.2 + ph * 0.9) + sin(t * 0.5 + i) * w * 0.1, w * (0.55 + ph * 0.7))
		c.draw_set_transform(p, 0.0, Vector2(1.0, 0.42))
		_soft(c, Vector2.ZERO, w * (0.35 + ph * 0.6), Color(mc, 0.2 * sin(ph * PI)))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for tp: Vector2 in LAIR_TORCHES.get(zone, []):
		var f := 0.8 + 0.15 * sin(t * 13.0 + tp.x) + 0.1 * sin(t * 29.0 + tp.y)
		_soft(c, org + tp, 70.0 * f, Color(1.0, 0.6, 0.22, 0.22 * f))
	if bool(l["busy"]):
		_battle(c, mouth + Vector2(0, w * 0.2), u, float(id))
		return
	var cyc := fposmod(t, 7.0 + float(id % 4)) if test != "eyes" else 1.0   # the eyes: a couple of seconds every 7-10
	if cyc < 2.4:
		var open := smoothstep(0.0, 0.35, cyc) * (1.0 - smoothstep(1.9, 2.4, cyc))
		var blink := 0.12 if absf(cyc - 1.15) < 0.07 else 1.0
		var col: Color = (LEVEL_COLORS[int(l["level"])] as Color).lightened(0.35)
		var e := mouth + Vector2(sin(float(id)) * w * 0.18, w * 0.02)
		for sx: float in [-1.0, 1.0]:   # big enough to outlast the map's paint pass
			var ep := e + Vector2(sx * w * 0.12, 0)
			_soft(c, ep, w * 0.16, Color(col, 0.55 * open))
			c.draw_set_transform(ep, 0.0, Vector2(1.0, 0.6 * blink))
			_disc(c, Vector2.ZERO, w * 0.055, Color(col.lightened(0.3), open))
			_disc(c, Vector2.ZERO, w * 0.028, Color(1.0, 0.95, 0.75, open))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _mmss(t: float) -> String:
	var n := ceili(t)
	return "%d:%02d" % [n / 60, n % 60]


func _my_pos() -> Vector2:
	var r: Array = world.my_row()
	return Vector2(float(r[1]), float(r[2])) if not r.is_empty() else Vector2.INF


## Close to a lair, its monster is decoded in the background: the fight then opens at once.
func _preload_near_lair() -> void:
	var my := _my_pos()
	if my == Vector2.INF or DisplayServer.get_name() == "headless" \
			or int(world.me.get("state", 0)) != WorldSim.PState.FREE:
		return   # only walking on the map: never while a fight is on screen
	SpriteKnightView.preload_knight(str((world.me.get("inv", {}) as Dictionary).get("weapon", "")))
	if my.distance_to(WorldSim.OBSERVATORY) <= PRELOAD_RADIUS + WorldSim.OBSERVATORY_RADIUS:
		SpriteKnightView.preload_monster(Monsters.GUARDIAN)   # the guardian at its door
		return
	for l: Dictionary in world.lairs:
		if my.distance_to(l["pos"]) <= PRELOAD_RADIUS:
			SpriteKnightView.preload_monster(Monsters.for_lair(str(l["zone"]), int(l["level"])))
			return


## The lair I could enter from here (client-side guess, for the prompt only).
func _lair_here(my: Vector2) -> Dictionary:
	for l: Dictionary in world.lairs:
		if not bool(l["busy"]) and my.distance_to(l["pos"]) <= WorldSim.LAIR_RADIUS:
			return l
	return {}


# --- HUD (screen space) ------------------------------------------------------------

func _draw_hud() -> void:
	if world == null:
		return
	if loot_screen != null and loot_screen.is_open():
		return   # the backpack and the loot cover the screen: the map's lines would show through their veil
	var font := ThemeDB.fallback_font
	var me: Dictionary = world.me
	var inv: Dictionary = me.get("inv", {})
	var my := _my_pos()
	var stones: Array = inv.get("stones", [])   # what I carry is in the backpack (I); here only what I drank
	var buffs: Dictionary = me.get("buffs", {})
	for k: String in OS.get_environment("UI_BUFFS").split(",", false):   # to check the plaques: UI_BUFFS=forza,cura
		buffs = buffs.duplicate()
		buffs[k] = true
	_draw_buffs(font, buffs)
	# What the place gives you, small, under the minimap (its plate already names the zone): your
	# own lands' bonus, safety. The one goal worth shouting, every Seal in hand, goes at the top.
	var state := int(me.get("state", 0))
	if my != Vector2.INF and state != WorldSim.PState.OUT:   # fallen for good, the place no longer matters
		var notes := []
		if _home_land(my):
			notes.append([tr("Legame di Sangue: +10% passo, vita e danno"), Color("e8a08a")])
		var w: Dictionary = me.get("weather", {})
		if not w.is_empty():
			var wz := str(w["zone"])
			if bool(w["on"]):
				notes.append([tr("%s · %s") % [tr(WEATHER_TITLE[wz]), _mmss(float(w["left"]))], WEATHER_COLOR])
				if bool(me.get("weather_hits", false)):
					notes.append([tr(WEATHER_EFFECT[wz]), WEATHER_COLOR])
			else:
				notes.append([tr("Presagio: %s tra %ds") % [tr(WEATHER_TITLE[wz]).to_lower(), ceili(float(w["left"]))], WEATHER_COLOR])
		if _safe(my):
			notes.append([tr("Al sicuro"), Color("f3ead2")])
		elif float(me.get("protect", 0.0)) > 0.0:
			notes.append([tr("Protetto ancora %ds") % ceili(float(me.get("protect", 0.0))), Color("f3ead2")])
		var ny := MINIMAP.end.y + 44.0 + (LIVES_H if int(me.get("lives_max", 0)) > 0 else 0.0)   # under the lives
		for n: Array in notes:
			_hud.draw_string_outline(font, Vector2(MINIMAP.position.x - 60.0, ny), n[0], HORIZONTAL_ALIGNMENT_RIGHT, MINIMAP.size.x + 60.0, 16, 5, Color(0, 0, 0, 0.75))
			_hud.draw_string(font, Vector2(MINIMAP.position.x - 60.0, ny), n[0], HORIZONTAL_ALIGNMENT_RIGHT, MINIMAP.size.x + 60.0, 16, n[1])
			ny += 22.0
		if (stones as Array).size() >= 4:
			_notice(tr("Hai tutti i Sigilli: vai all'Osservatorio!"), "", 46.0, 22)
	# Prompt: what E does here (or why E does nothing: a raided lair, a sealed door) under the knight.
	var prompt := {}
	if state == WorldSim.PState.FREE and my != Vector2.INF and not shop_open():
		var l := _lair_here(my)
		var foe := foe_here()
		var grave := grave_here()
		if not horse_here().is_empty():
			prompt = {"title": "Prendi il cavallo", "sub": "sellato, senza padrone"}
		elif not grave.is_empty():
			prompt = {"title": "Fruga la croce", "sub": str(grave["name"])}
		elif foe != 0:
			prompt = {"title": "Attacca", "sub": str(world.names.get(foe, "?"))}
		elif me.has("shop"):
			var sh: Dictionary = me["shop"]
			prompt = {"title": "Mercanti",
				"sub": " · ".join((sh["merchants"] as Array).map(func(m: String) -> String: return tr(WorldSim.MERCHANT_NAMES[m]).to_lower()))}
		elif not l.is_empty():
			var left: float = world.shut_left(l)
			if left > 0.0:
				prompt = {"title": "Tana depredata", "sub": tr("i mostri tornano con un nuovo tesoro tra %s") % _mmss(left), "nokey": true}
			else:
				prompt = {"title": "Entra nella tana", "sub": tr("%s · livello %d") % [tr(l["monster"]), int(l["level"])]}
		elif my.distance_to(WorldSim.OBSERVATORY) <= WorldSim.OBSERVATORY_RADIUS and stones.size() < WorldSim.ZONES.size():
			# At the Observatory without every Seal: its door stays shut.
			prompt = {"title": "Il portone è sigillato", "sub": tr("servono i quattro Sigilli per entrare: ne hai %d") % stones.size(), "nokey": true}
	_world_prompt(font, prompt, my)
	var lives_max := int(me.get("lives_max", 0))
	if lives_max > 0:
		_draw_lives(int(me.get("lives", 0)), lives_max)
	if state == WorldSim.PState.DEAD:
		var sub := tr("rinasci al castello tra %ds") % ceili(float(me.get("respawn", 0.0)))
		if lives_max > 0:
			var lives := int(me.get("lives", 0))
			sub += " · " + (tr("ultima vita") if lives == 1 else tr("%d vite") % lives)
		_plaque(font, "Sconfitto", sub, 330)
	elif state == WorldSim.PState.OUT:
		var who := str(world.names.get(_watch, "")) if _watch != 0 else ""
		_plaque(font, "Caduto per sempre", (tr("guardi %s · ←/→ un altro cavaliere · Esc per uscire dalla partita") % who) \
			if who != "" else tr("nessun cavaliere da guardare · Esc per uscire dalla partita"), 110)
	if not _victory.is_empty():
		_plaque(font, _victory, "", 300)
	elif _time - _dragon_since < WEATHER_SHOW and _dragon_shown == "coming":
		_notice(tr("Il Drago Vermiglio!"), tr("Mettiti al riparo in un castello o in un avamposto: chi resta sotto la sua ombra è preso."), 150.0, 30)
	elif _time - _weather_since < WEATHER_SHOW and WEATHER_TITLE.has(_weather_shown):
		var home := int(me.get("home", -1))
		var native: bool = home >= 0 and home < WorldSim.ZONES.size() and WorldSim.ZONES[home] == _weather_shown
		var house: String = WorldSim.HOUSES[WorldSim.ZONES.find(_weather_shown)]
		var sub := tr("È la tua terra: a te non fa niente.") if native \
			else tr("Per chi non è dei %s: %s") % [house, tr(WEATHER_EFFECT[_weather_shown])]
		if Demo.on():   # the demo's one land spares nobody, its own house neither
			sub = tr(WEATHER_EFFECT[_weather_shown])
			sub = sub.left(1).to_upper() + sub.substr(1)
		_notice(tr(WEATHER_TITLE[_weather_shown]), sub, 150.0, 30)
	# Messages, bottom left (the key hints that were under them are gone: the controls are in Options).
	var y := 700.0
	var now: float = world._now()
	for i in range(world.log_lines.size() - 1, -1, -1):
		var line: Dictionary = world.log_lines[i]
		var age := now - float(line["t"])
		if age > 12.0:
			continue
		var a := clampf(1.5 - age / 8.0, 0.0, 1.0)
		var text := str(line["text"])   # a long one wraps, growing upwards, instead of being cut
		var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, LOG_W, 16).y
		var p := Vector2(24, y - tall + font.get_ascent(16) + 6.0)
		_hud.draw_multiline_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, LOG_W, 16, -1, 5, Color(0, 0, 0, 0.7 * a))
		_hud.draw_multiline_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, LOG_W, 16, -1, Color(0.95, 0.92, 0.82, a))
		y -= tall + 6.0
	_draw_minimap(my)


func _safe(p: Vector2) -> bool:
	for c: Vector2 in WorldSim.CASTLES:
		if p.distance_to(c) <= WorldSim.CASTLE_RADIUS:
			return true
	for t: Dictionary in world.towns:
		if p.distance_to(t["pos"]) <= WorldSim.TOWN_RADIUS:
			return true
	return false


## The E key as a brass medallion, centred on c.
## What E does here, written under the knight's feet on the map (his name is over his head),
## on a soft smoky shade so it reads on any ground; it fades in.
func _world_prompt(font: Font, prompt: Dictionary, my: Vector2) -> void:
	var key := str(prompt.get("title", "")) + str(prompt.get("sub", ""))
	if key != _prompt_key:
		_prompt_key = key
		_prompt_since = _time
	if prompt.is_empty() or my == Vector2.INF:
		return
	var a := clampf((_time - _prompt_since) / 0.25, 0.0, 1.0)
	var feet := get_viewport().get_canvas_transform() * (my + Vector2(0, PROMPT_DROP))
	KeyPrompt.draw(_hud, font, tr(str(prompt["title"])), tr(str(prompt.get("sub", ""))),
		bool(prompt.get("nokey", false)), feet, a)


## A notice that is not about pressing E (a raided lair, a sealed door, defeat): no plaque, the words
## on the same soft smoke as the E prompt, the title in the title font. Centred at height y.
func _plaque(_font: Font, title: String, sub: String, y: float) -> void:
	_notice(tr(title), tr(sub), y, 30)


func _notice(title: String, sub: String, y: float, size: int) -> void:
	var tf := Ink.title_font(700)
	var font := ThemeDB.fallback_font
	var tw := tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var w := maxf(tw, sw)
	var h := float(size) + (30.0 if not sub.is_empty() else 0.0)
	for i in 6:
		var k := 1.0 - i / 6.0
		var e := Vector2(w * 0.5 + 40.0 * k + 12.0, h * 0.5 + 18.0 * k + 6.0)
		_hud.draw_set_transform(Vector2(640.0, y), 0.0, e / e.y)
		_disc(_hud, Vector2.ZERO, e.y, Color(0, 0, 0, 0.13))
	_hud.draw_set_transform(Vector2.ZERO)
	var ty := y - h * 0.5 + size * 0.8
	_hud.draw_string_outline(tf, Vector2(0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, 6, Color(0, 0, 0, 0.8))
	_hud.draw_string(tf, Vector2(0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, PROMPT_GOLD)
	if not sub.is_empty():
		_hud.draw_string_outline(font, Vector2(0, ty + 28.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 17, 5, Color(0, 0, 0, 0.8))
		_hud.draw_string(font, Vector2(0, ty + 28.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 17, Color(0.96, 0.92, 0.82))


const LOG_W := 760.0   # the messages' width before they wrap (px)
const MINIMAP_PLATE_W := 64.0   # the writable width of the brass plate under the minimap (px)


func _draw_minimap(my: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var r := MINIMAP
	var k := r.size / WorldSim.MAP_SIZE
	_hud.draw_texture_rect(_ui.get("parchment", _minimap_tex), r, false)
	if _ui.has("frame"):
		var ft: Texture2D = _ui["frame"]
		var k2 := r.size / FRAME_HOLE.size
		_hud.draw_texture_rect(ft, Rect2(r.position - FRAME_HOLE.position * k2, ft.get_size() * k2), false)
		if my != Vector2.INF:   # the brass plate at the bottom names the zone you are in
			# Only the name fits on the plate (shrunk if it must): your own lands are told by its
			# colour, blood red, and spelled out under the minimap ("Legame di Sangue").
			var name := tr(WorldSim.ZONE_NAMES[WorldSim.zone_at(my)])
			var size := 11
			while size > 8 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > MINIMAP_PLATE_W:
				size -= 1
			_hud.draw_string(font, Vector2(r.position.x, r.end.y + 9), name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size,
				Color("7a1a10") if _home_land(my) else Color("2a1c10"))
	else:
		_hud.draw_rect(r, Ink.INK, false, 2.0)
	var to := func(p: Vector2) -> Vector2: return r.position + p * k
	_disc(_hud, to.call(WorldSim.OBSERVATORY), 5.0, Color("f2d27a"))
	for i in WorldSim.CASTLES.size():
		_hud.draw_rect(Rect2(to.call(WorldSim.CASTLES[i]) - Vector2(4, 4), Vector2(8, 8)), PALETTE[i])
	for t: Dictionary in world.towns:
		_disc(_hud, to.call(t["pos"]), 3.5, Color("f0e2b8"))
	for l: Dictionary in world.lairs:
		_disc(_hud, to.call(l["pos"]), 2.2, LEVEL_COLORS[int(l["level"])] if not bool(l["raided"]) else Color("8a8070"))
	for h: Dictionary in world.horses:
		_disc(_hud, to.call(h["pos"]), 3.0, Color("6b4423"))
	# Tavern talk: the half of the zone, then the lair (a gold ring).
	for zone: String in world.me.get("rumours", {}):
		var rr: Dictionary = world.me["rumours"][zone]
		var zr := WorldSim.zone_rect(zone)
		var half := Rect2(zr.position, Vector2(zr.size.x * 0.5, zr.size.y))
		if rr["half"] == "est":
			half.position.x += zr.size.x * 0.5
		if int(rr["level"]) >= 3:
			for l: Dictionary in world.lairs:
				if int(l["id"]) == int(rr["lair"]):
					_hud.draw_arc(to.call(l["pos"]), 6.0, 0, TAU, 16, GOLD_EDGE, 2.0)
		else:
			_hud.draw_rect(Rect2(to.call(half.position), half.size * k), Color(GOLD_EDGE, 0.12))
			_hud.draw_rect(Rect2(to.call(half.position), half.size * k), Color(GOLD_EDGE, 0.5), false, 1.0)
	if Demo.on():   # the shut zones
		for zone: String in WorldSim.ZONES:
			if zone != WorldSim.DEMO_ZONE:
				var zr := WorldSim.zone_rect(zone)
				_hud.draw_rect(Rect2(to.call(zr.position), zr.size * k), Color(0.1, 0.07, 0.04, 0.55))
	for row: Array in world.others:
		var p := Vector2(float(row[1]), float(row[2]))
		var c: Color = PALETTE[int(row[4]) % PALETTE.size()]
		_disc(_hud, to.call(p), 4.5 if int(row[0]) == multiplayer.get_unique_id() else 3.5, c)
	if my != Vector2.INF:
		var view := Vector2(1280, 720) / ZOOM * k
		_hud.draw_rect(Rect2(to.call(my) - view * 0.5, view), Color(1, 1, 1, 0.5), false, 1.0)


# --- Loot panel -----------------------------------------------------------------------

func _update_loot_panel() -> void:
	if loot_screen == null:
		return
	var test := OS.get_environment("UI_TEST")
	if test == "loot" or test == "zaino":   # a sample backpack / loot screen, to check the art
		if not loot_screen.is_open() and not _loot_test_done:
			_loot_test_done = true
			var inv := {"gold": 40, "chest": 0, "stones": ["palude"], "armour": "maglia", "weapon": "spada",
				"shield": "scudo_monti", "ring": "anello_brace", "ring2": "anello_lupo", "horse": true, "ferri": false,
				"pack": [{"item": "spadone_palude", "x": 0, "y": 0}, {"item": "cura", "x": 1, "y": 0}, {"item": "cuoio", "x": 2, "y": 0},
					{"item": "ascia_palude", "x": 1, "y": 1}, {"item": "scudo_ferro", "x": 2, "y": 2}]}
			if OS.get_environment("UI_PACK_FULL") != "":   # test: gear that moves every stat (the board scrolls)
				inv.merge({"armour": "piastre_foresta", "weapon": "spadone_monti", "shield": "",
					"ring": "anello_vigore", "ring2": "anello_brace"}, true)
				inv["pack"] = [{"item": "scudo_monti", "x": 0, "y": 0}, {"item": "cura", "x": 3, "y": 0}]
			if Demo.on():   # the demo's shots: only what the Ruins hold
				inv.merge({"stones": ["rovine"], "armour": "piastre_rovine", "weapon": "spada_rovine", "shield": "scudo_rovine",
					"ring": "anello_brace", "ring2": "anello_lupo", "gold": 85}, true)
				inv["pack"] = [{"item": "spadone_rovine", "x": 0, "y": 0}, {"item": "cura", "x": 1, "y": 0},
					{"item": "cuoio", "x": 2, "y": 0}, {"item": "ascia_rovine", "x": 1, "y": 1}, {"item": "forza", "x": 3, "y": 0}]
			WorldPack.sync(inv)
			if test == "zaino":
				loot_screen.open_pack(inv)
			else:
				loot_screen.open({"budget": 150, "has_chest": false, "until": 30.0, "source": {"lair": 0},
					"pile": {"stones": ["monti", "palude"], "chest": 1, "potions": 2, "forza": 1, "vigore": 0, "gold": 37,
						"gear": ["scudo_ferro", "spadone_rovine", "anello_vita"]}}, inv, "Bottino della tana")
				for k: String in OS.get_environment("UI_LOOT_PICK").split(",", false):   # pieces already taken
					loot_screen._toggle(int(k))
				if OS.get_environment("UI_LOOT_LEAVE") != "":   # test: "Prendi e vai" pressed at once
					loot_screen._leave()
		if test == "zaino" and OS.get_environment("UI_ASK") != "" and loot_screen._ask.is_empty():
			loot_screen._release_pack({"i": 1, "item": "cura"}, false, true, Vector2i.ZERO)   # the question before drinking
			loot_screen._canvas.queue_redraw()
		return
	var me: Dictionary = world.me
	if loot_screen.mode == "pack":
		loot_screen.update_info(me.get("inv", {}), 0.0)
		if int(me.get("state", 0)) != WorldSim.PState.FREE:
			loot_screen.close()
		return
	var looting: bool = int(me.get("state", 0)) == WorldSim.PState.LOOT and me.has("offer") and not world.use_bot \
		and not world._loot_sent
	if not looting:
		if loot_screen.is_open():
			loot_screen.close()
		return
	var offer: Dictionary = me["offer"]
	if not loot_screen.is_open():
		var src: Dictionary = offer["source"]
		var title := tr("Bottino della tana") if src.has("lair") else tr("Hai vinto: il bottino di %s") % world.names.get(int(src.get("player", 0)), "?")
		if src.has("grave"):
			var whose := "?"
			for g: Dictionary in world.graves:
				if int(g["id"]) == int(src["grave"]):
					whose = str(g["name"])
			title = tr("La croce di %s") % whose
		loot_screen.open(offer, me.get("inv", {}), title)
	else:
		loot_screen.update_info(me.get("inv", {}), float(offer.get("until", 0.0)))


## I on the map: my backpack.
func open_pack() -> void:
	if loot_screen != null and not loot_screen.is_open():
		loot_screen.open_pack(world.me.get("inv", {}))


func pack_open() -> bool:
	return loot_screen != null and loot_screen.mode == "pack"


func _confirm_loot(want: Dictionary) -> void:
	loot_screen.close()
	if OS.get_environment("UI_TEST") == "loot":
		print("loot chosen: ", want)
		return
	world.send_loot(want)


# --- Merchants: symbols, shop panel --------------------------------------------------

const GOLD_EDGE := Color("f2d27a")

var _mounted: Dictionary = {}    # peer id -> on horseback
var village: Village = null       # the square and the shops of an outpost / castle
var _ui_test_done := false


## A merchant's sign drawn on a parchment disc: anvil, horseshoe, mortar, mug.
func _merchant_glyph(c: CanvasItem, kind: String, p: Vector2, s: float) -> void:
	_disc(c, p, 17.0 * s, Color(0, 0, 0, 0.55))
	_disc(c, p, 15.0 * s, Color("e9dcb8"))
	var ink := Color("2a1c10")
	match kind:
		"armaiolo":   # anvil
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -6) * s, p + Vector2(10, -6) * s,
				p + Vector2(7, -1) * s, p + Vector2(3, -1) * s, p + Vector2(4, 4) * s, p + Vector2(8, 8) * s,
				p + Vector2(-8, 8) * s, p + Vector2(-4, 4) * s, p + Vector2(-3, -1) * s, p + Vector2(-8, -1) * s]), ink)
		"maniscalco":   # horseshoe, open side down
			c.draw_arc(p + Vector2(0, -1) * s, 8.0 * s, PI * 0.85, PI * 2.15, 16, ink, 4.0 * s)
			for a: float in [PI * 1.15, PI * 1.5, PI * 1.85]:
				_disc(c, p + Vector2(0, -1) * s + Vector2.from_angle(a) * 8.0 * s, 1.0 * s, Color("e9dcb8"))
		"pozionista":   # mortar and pestle
			c.draw_line(p + Vector2(2, -2) * s, p + Vector2(9, -10) * s, ink, 3.0 * s)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -2) * s, p + Vector2(10, -2) * s,
				p + Vector2(7, 5) * s, p + Vector2(0, 8) * s, p + Vector2(-7, 5) * s]), ink)
		"taverna":   # mug with a handle and foam
			c.draw_rect(Rect2(p + Vector2(-8, -5) * s, Vector2(12, 13) * s), ink)
			c.draw_arc(p + Vector2(4, 1.5) * s, 4.5 * s, -PI * 0.5, PI * 0.5, 8, ink, 2.5 * s)
			_disc(c, p + Vector2(-5, -6) * s, 3.0 * s, ink)
			_disc(c, p + Vector2(0, -7) * s, 3.2 * s, ink)


func _merchant_row(c: CanvasItem, merchants: Array, center: Vector2, s: float) -> void:
	var step := 38.0 * s
	var x0 := center.x - step * (merchants.size() - 1) * 0.5
	for i in merchants.size():
		_merchant_glyph(c, merchants[i], Vector2(x0 + i * step, center.y), s)


## A saddled horse on the map (until its painting arrives): body, neck, legs, red saddle.
func _horse_shape(c: CanvasItem, p: Vector2, s: float) -> void:
	var coat := Color("6b4423")
	for x: float in [-26.0, -16.0, 16.0, 26.0]:
		c.draw_line(p + Vector2(x, -22) * s, p + Vector2(x, 0) * s, coat.darkened(0.3), 5.0 * s)
	c.draw_set_transform(p + Vector2(0, -30) * s, 0.0, Vector2(1.0, 0.45) * s)
	_disc(c, Vector2.ZERO, 34.0, coat)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(22, -36) * s, p + Vector2(36, -62) * s,
		p + Vector2(50, -58) * s, p + Vector2(40, -50) * s, p + Vector2(32, -28) * s]), coat)
	c.draw_line(p + Vector2(-30, -34) * s, p + Vector2(-42, -16) * s, Color("2a1c10"), 4.0 * s)
	c.draw_rect(Rect2(p + Vector2(-10, -46) * s, Vector2(20, 12) * s), Color("8a2a24"))


## The abandoned horse next to me, if I can take it.
## The knight you could attack from here (0 if none), as WorldSim.foe_near sees it: the server
## decides, this only shows the prompt. He sees the same prompt for you.
func foe_here() -> int:
	var my := _my_pos()
	if my == Vector2.INF or float(world.me.get("protect", 0.0)) > 0.0 or _safe(my):
		return 0
	var best := 0
	var best_d := WorldSim.ATTACK_RADIUS
	var me_id := multiplayer.get_unique_id()
	for r: Array in world.others:
		var pos := Vector2(float(r[1]), float(r[2]))
		if int(r[0]) == me_id or int(r[3]) != WorldSim.PState.FREE or bool(r[5]) or _safe(pos):
			continue
		if my.distance_to(pos) <= best_d:
			best_d = my.distance_to(pos)
			best = int(r[0])
	return best


## Hardcore: the cross next to me that still has something on it (WorldSim.grave_near).
func grave_here() -> Dictionary:
	var my := _my_pos()
	if my == Vector2.INF:
		return {}
	for g: Dictionary in world.graves:
		if not bool(g["empty"]) and my.distance_to(g["pos"]) <= WorldSim.GRAVE_RADIUS:
			return g
	return {}


## Fallen for good: the camera follows another knight still standing; ←/→ (or E) to change.
func _spectate(delta: float) -> void:
	if int(world.me.get("state", 0)) != WorldSim.PState.OUT or _debug_cam != Vector2.INF:
		_watch = 0
		return
	var me_id := multiplayer.get_unique_id()
	var alive: Array = []
	for r: Array in world.others:
		if int(r[0]) != me_id and int(r[3]) != WorldSim.PState.OUT:
			alive.append(int(r[0]))
	if alive.is_empty():
		_watch = 0
		return
	alive.sort()
	var i := alive.find(_watch)
	var turn := 0
	if not is_typing() and not shop_open() and not pack_open():
		if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("interact"):
			turn = 1
		elif Input.is_action_just_pressed("move_left"):
			turn = -1
	if i < 0:
		i = 0
	_watch = alive[posmod(i + turn, alive.size())]
	var s: Sprite2D = _knights.get(_watch)
	if s != null:
		_camera.position = _camera.position.lerp(s.position, 1.0 - exp(-6.0 * delta))


const LIVES_H := 36.0   # the hearts' row under the minimap pushes its notes down


## Hardcore: the lives left, gold hearts under the minimap (a spent one is a dark socket).
func _draw_lives(lives: int, most: int) -> void:
	var heart: Texture2D = _pic("res://assets/ui/statistiche/max_hp.png")
	var sz := 26.0
	var gap := 4.0
	var x := MINIMAP.end.x - most * (sz + gap) + gap
	var y := MINIMAP.end.y + 30.0   # under the brass plate
	for i in most:
		var r := Rect2(x + i * (sz + gap), y, sz, sz)
		var full := i < lives
		if heart != null:
			_hud.draw_texture_rect(heart, r, false, Color.WHITE if full else Color(0.2, 0.18, 0.16, 0.75))
		else:
			_disc(_hud, r.get_center(), sz * 0.42, Color("c8343c") if full else Color(0.2, 0.18, 0.16, 0.75))


var _pics: Dictionary = {}


func _pic(path: String) -> Texture2D:
	if not _pics.has(path):
		_pics[path] = ImageTexture.create_from_image(ResFile.image(path)) if ResFile.exists(path) else null
	return _pics[path]


## A cross on a little mound, when there is no picture (assets/map/markers/croce.png).
func _cross_shape(c: CanvasItem, p: Vector2, s: float, empty: bool) -> void:
	var earth := Color("4a3826") if not empty else Color("4a4440")
	c.draw_set_transform(p, 0.0, Vector2(1.0, 0.4) * s)
	_disc(c, Vector2.ZERO, 34.0, earth)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var wood := Color("8a6a44") if not empty else Color("7a7470")
	c.draw_rect(Rect2(p + Vector2(-5, -78) * s, Vector2(10, 78) * s), wood.darkened(0.15))
	c.draw_rect(Rect2(p + Vector2(-26, -62) * s, Vector2(52, 10) * s), wood)
	if not empty:   # his things hung on it
		_disc(c, p + Vector2(0, -56) * s, 7.0 * s, Color("c9a24a"))


func horse_here() -> Dictionary:
	var my := _my_pos()
	if my == Vector2.INF or bool(world.me.get("inv", {}).get("horse", false)):
		return {}
	for h: Dictionary in world.horses:
		if my.distance_to(h["pos"]) <= WorldSim.HORSE_RADIUS:
			return h
	return {}


func shop_open() -> bool:
	return village != null and village.is_open()


## E in an outpost or at the castle: walk into its square.
func open_shop() -> void:
	var r: Array = world.my_row()
	if world.me.has("shop") and not r.is_empty():
		village.open(world.me["shop"], PALETTE[int(r[4]) % PALETTE.size()])


## The potions I drank, waiting for my next fight: a gold-ringed medallion each, top left, with what it gives.
## As one goes down, its name rises in the middle of the screen for a moment ("Hai bevuto: Pozione di forza").
const BUFF_TEXT := {"cura": "+%d vita", "forza": "+%d%% danno", "vigore": "fiato x%d"}
const BUFF_POP := 0.6        # s: a new medallion swells in
const BUFF_SAY := 2.6        # s: the name in the middle of the screen, then it goes
const BUFF_R := 30.0
var _buff_since: Dictionary = {}   # potion -> when I saw it come on


func _draw_buffs(font: Font, buffs: Dictionary) -> void:
	var now := _time
	var x := 22.0 + BUFF_R
	var say := []
	var say_age := INF
	for k: String in ["cura", "forza", "vigore"]:
		if not bool(buffs.get(k, false)):
			_buff_since.erase(k)
			continue
		if not _buff_since.has(k):
			_buff_since[k] = now
		var age := now - float(_buff_since[k])
		var amount: int = {"cura": int(WorldSim.CURE_HP), "forza": roundi((WorldSim.STRENGTH_POWER - 1.0) * 100.0),
			"vigore": roundi(WorldSim.VIGOUR_REGEN)}[k]
		var effect := tr(BUFF_TEXT[k]) % amount
		var t := clampf(age / BUFF_POP, 0.0, 1.0)
		var c := Vector2(x, 22.0 + BUFF_R)
		var r := BUFF_R * (ease(t, 0.4) + 0.18 * sin(t * PI))   # swells in, a little past its size
		var breathe := 0.5 + 0.5 * sin(now * 2.2 + x)
		_disc(_hud, c, r + 6.0, Color(1.0, 0.8, 0.35, 0.10 + 0.10 * breathe))
		_disc(_hud, c, r, Color(0.09, 0.07, 0.06, 0.88))
		_hud.draw_arc(c, r, 0.0, TAU, 48, GOLD_EDGE, 3.0, true)
		_hud.draw_arc(c, maxf(r - 5.0, 0.0), 0.0, TAU, 48, Color(GOLD_EDGE, 0.35), 1.0, true)
		var icon := r * 1.3
		GearIcons.draw(_hud, k, Rect2(c - Vector2(icon, icon) * 0.5, Vector2(icon, icon)))
		_hud_label(font, Vector2(c.x - 60.0, c.y + BUFF_R + 20.0), effect, 14, 120.0, t)
		if age < BUFF_SAY and age < say_age:   # only the last one drunk is named
			say = [k, effect]
			say_age = age
		x += BUFF_R * 2.0 + 42.0
	if not say.is_empty():
		_say_drunk(font, say[0], say[1], say_age)


func _say_drunk(font: Font, k: String, effect: String, age: float) -> void:
	var a := minf(clampf(age / 0.25, 0.0, 1.0), clampf((BUFF_SAY - age) / 0.6, 0.0, 1.0))
	var y := _hud.size.y * 0.30 - 12.0 * (1.0 - clampf(age / 0.4, 0.0, 1.0))
	var band := Rect2(_hud.size.x * 0.25, y - 40.0, _hud.size.x * 0.5, 84.0)
	_hud.draw_rect(band, Color(0, 0, 0, 0.45 * a))
	_hud.draw_line(band.position, band.position + Vector2(band.size.x, 0), Color(GOLD_EDGE, 0.6 * a), 1.5)
	_hud.draw_line(band.end - Vector2(band.size.x, 0), band.end, Color(GOLD_EDGE, 0.6 * a), 1.5)
	_hud_label(font, Vector2(0, y), tr("Hai bevuto: %s") % (tr("Pozione di %s") % tr(k)), 30, _hud.size.x, a, GOLD_EDGE)
	_hud_label(font, Vector2(0, y + 32.0), effect + "  ·  " + tr("prossimo scontro"), 18, _hud.size.x, a)


func _hud_label(font: Font, p: Vector2, t: String, size: int, width: float, alpha: float, col := Color("f3e3c0")) -> void:
	_hud.draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_CENTER, width, size, 6, Color(0, 0, 0, 0.8 * alpha))
	_hud.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_CENTER, width, size, Color(col, alpha))
