extends CanvasLayer
const ResFile = preload("res://scripts/res_file.gd")
const WeatherFX = preload("res://scripts/weather_fx.gd")
const ArenaAir = preload("res://scripts/arena_air.gd")
const Lingua = preload("res://scripts/lingua.gd")
const Controls = preload("res://scripts/controls.gd")
const Watchdog = preload("res://scripts/watchdog.gd")
## Inside an outpost or a castle. Two screens, both full screen over the map:
##
## - the square, seen from above at 3/4 like the map: the knight walks around it (WASD / stick)
##   to the doors of the four shops (forge and stable at the top, herbalist on the left,
##   tavern on the right). A merchant missing from this outpost has his door boarded up.
##   E at a door goes in; the gate at the bottom (or Esc) goes back to the map.
## - a merchant's shop, 80s style: the merchant behind his counter with the goods laid out,
##   a speech bubble, ←→ to choose, E / A to buy, Esc / B (or the last slot) to step out.
##
## Purely a client view: buying goes through world.gd's RPCs, the server checks everything.
## Paintings (optional, placeholders are drawn without them):
##   assets/village/<piazza_palude|piazza_rovine|piazza_foresta|piazza_monti|cortile_castello>/full.png
##     plus hotspots.json there to move doors, gate, well and the walkable area onto the painting;
##   assets/merchants/<armaiolo|maniscalco|pozionista|oste>.png   the shop scene, 16:9;
##   assets/ui/negozio/<item>.png                                   goods on the counter.

const WorldSim = preload("res://scripts/world_sim.gd")
const UiSound = preload("res://scripts/ui_sound.gd")
const Ink = preload("res://scripts/ink.gd")
const Ribbon = preload("res://scripts/ribbon.gd")
const KeyPrompt = preload("res://scripts/key_prompt.gd")
const Pack = preload("res://scripts/pack.gd")
const GearIcons = preload("res://scripts/gear_icons.gd")
const TINT_SHADER := preload("res://scripts/knight_tint.gdshader")
const SceneLight = preload("res://scripts/scene_light.gd")
const Music = preload("res://scripts/music.gd")
const DadiTavolo = preload("res://scripts/dadi_tavolo.gd")
const CastellanoTesti = preload("res://scripts/castellano_testi.gd")
const RIM_PX := 8.0   # the square's rim light on the knight, in picture pixels

const SCREEN := Vector2(1280, 720)
const WALK_SPEED := 90.0   # px/s on the square: a brisk stroll (the town walk plays about 2.3x its own pace)
## Walking frames follow the ground covered: one frame every stride / frames picture pixels (anim.json);
## without a stride, the map's fighting walk step (world_view.gd WALK_STEP / KNIGHT_SCALE).
const WALK_STEP_SRC := 12.5
const DOOR_RADIUS := 70.0
## The well's footprint is this much shorter than wide (the ground is seen at 3/4).
const WELL_FLAT := 0.5
## Default layout of a square (the placeholder is drawn like this; a painting can move it).
const LAYOUT := {
	"doors": {"armaiolo": [300, 262], "maniscalco": [980, 262], "pozionista": [222, 470], "taverna": [1058, 470]},
	"buildings": {"armaiolo": [90, 40, 420, 222], "maniscalco": [770, 40, 420, 222],
		"pozionista": [0, 330, 205, 260], "taverna": [1075, 330, 205, 260]},
	"gate": [640, 700],
	"well": [640, 440, 52],
	"walk": [205, 262, 1075, 712],
	"start": [640, 640],
}
const MERCHANT_FACE := {"armaiolo": "armaiolo", "maniscalco": "maniscalco", "pozionista": "pozionista", "taverna": "oste"}
const SHOP_NAMES := {"armaiolo": "Forgia", "maniscalco": "Stalla", "pozionista": "Erborista", "taverna": "Taverna"}
const GOOD_INFO := {
	"cuoio": "+15 vita in combattimento",
	"spada": "L'arma di sempre: equilibrata. Occupa 1×3 nello zaino.",
	"ascia": "Colpi più forti (+25%), ma più lenti e più faticosi.",
	"mazza": "Sfonda le parate: chi para perde molta più stamina.",
	"spadone": "Il più forte (+35%) e lungo, ma lento e a due mani: niente scudo.",
	"scudo": "Lo scudo di sempre. Occupa 2×2 nello zaino.",
	"scudo_ferro": "In parata perdi meno stamina, e la parata perfetta è più facile.",
	"maglia": "+30 vita in combattimento",
	"piastre": "+45 vita in combattimento",
	"cavallo": "Sulla mappa vai quasi il doppio più veloce (x1,8).",
	"ferri": "I Sigilli non rallentano il tuo cavallo.",
	"cura": "Si beve prima: +40 vita nel prossimo combattimento.",
	"forza": "+25% danni nel prossimo combattimento.",
	"vigore": "Stamina due volte più rapida nel prossimo combattimento.",
	"voce": "Un indizio su un Sigillo che non hai.",
	# The epic pieces (WorldSim.EPICS): not sold, only a line of their legend.
	"spada_palude": "La serpe non conosce fretta, eppure nessuno sfugge al suo morso.",
	"spadone_palude": "La palude restituì il ferro, ma custodì il nome del cavaliere.",
	"ascia_palude": "Anche le radici più antiche temono ciò che dorme sott'acqua.",
	"mazza_palude": "Le campane affondarono, ma il loro ultimo rintocco rimase nel ferro.",
	"scudo_palude": "Sotto il peso dei secoli, la serpe attende ancora.",
	"piastre_palude": "La nebbia ne vestì il padrone, le acque ne cancellarono il cammino.",
	"spada_rovine": "Quando il sole moriva, la sua lama sorrideva ancora.",
	"spadone_rovine": "Ogni muro è polvere che non conosce ancora il proprio destino.",
	"ascia_rovine": "Non pianse mai i suoi padroni, né conobbe fedeltà.",
	"mazza_rovine": "Dei regni caduti rimane la polvere, della loro collera il ferro.",
	"scudo_rovine": "La torre cadde; il suo ultimo difensore non conobbe resa.",
	"piastre_rovine": "Quando ogni cosa bruciò, il ferro ereditò la memoria degli uomini.",
	"spada_foresta": "Ogni foglia che cade ricorda una primavera che non tornerà.",
	"spadone_foresta": "Nessuna foglia udì il suo passo, nessun nemico vide l'alba.",
	"ascia_foresta": "Il ramo reciso muore, ma le radici ricordano l'offesa.",
	"mazza_foresta": "Quando gli uomini tacquero, il cuore del bosco continuò a battere.",
	"scudo_foresta": "Muoiono i padri, cadono i figli, ma il cervo veglia ancora.",
	"piastre_foresta": "L'autunno gli cucì un mantello, il silenzio gli diede sepoltura.",
	"spada_monti": "L'inverno non porta rancore, eppure non risparmia nessuno.",
	"spadone_monti": "Solo chi ha sostenuto il cielo conosce il peso della terra.",
	"ascia_monti": "Persino le montagne portano cicatrici che il tempo non rimargina.",
	"mazza_monti": "La montagna custodisce il tuono delle battaglie che nessuno ricorda.",
	"scudo_monti": "Quando la tempesta piega gli uomini, il corvo dispiega le ali.",
	"piastre_monti": "Il gelo reclamò la sua carne, ma non il suo ferro.",
	"anello_cuore": "La morte bussò alla sua porta, ma nessuno le aprì.",
	"anello_fiato": "Finché il vento avrà voce, il viandante non conoscerà riposo.",
	"anello_furia": "Vi sono promesse che soltanto il sangue può mantenere.",
	"anello_drago": "Il drago divorò il mondo, ma una brace gli sopravvisse.",
	"anello_quercia": "Le tempeste passano, i regni svaniscono, le radici rimangono.",
	"anello_lupo": "Quando ogni altra bestia si arrende, il lupo continua la caccia.",
}
## What the merchants say. Original lines; the answer to a purchase comes from the server.
const GREET := {
	"armaiolo": ["Acciaio buono, cavaliere. Il resto è ruggine.", "Le tane non perdonano. Una corazza sì.", "Batto il ferro da quando avevo sei anni."],
	"maniscalco": ["Un buon cavallo vale più di una buona spada.", "Questi animali sentono i mostri prima di te.", "Ferri nuovi, zoccoli sani."],
	"pozionista": ["Rosso per le ferite, arancio per il braccio, blu per il fiato.", "Non chiedermi cosa c'è dentro.", "Bevi in fretta: i mostri non aspettano."],
	"locanda": ["Niente dadi qui, ma un letto pulito c'è sempre.", "Una stanza? Dieci monete e dormi tranquillo.", "Chi cade nelle tane si risveglia dove ha dormito."],
	"taverna": ["Siediti. I dadi sono onesti... quasi sempre.", "Chi ha soldi da perdere è sempre il benvenuto.", "Ho sentito cose, sui Sigilli. Le voci costano."],
}
## The shop door, and the greetings said aloud (ElevenLabs, tools/suoni_elevenlabs.py): one file per
## line of GREET, in each language. Missing: the bubble alone.
const DOOR := "res://assets/audio/citta/porta.ogg"
const GREET_VOICE := "res://assets/audio/citta/voci/%s/%s_%d.ogg"
const GREET_AFTER := 0.5   # s after the door
var _voice: AudioStreamPlayer = null
const GOLD := Color("f2d27a")
const WOOD := Color("5a3d26")
const PALE := Color("eadfc6")   # light text over the dark fade at the bottom of a shop
const ZONE_GROUND := {"palude": Color("4a5446"), "rovine": Color("8a8070"), "foresta": Color("5b5a40"),
	"monti": Color("777072"), "castello": Color("7d7468")}

var world: Node = null          # world.gd
var view: Node = null           # world_view.gd (for its glyphs and icons)
var _pack_was_up := false       # the backpack (I) was open last frame
var mode := ""                  # "", "square", "shop", "castellano" (his alley, behind the courtyard's arch)
var merchant := ""
var _shop: Dictionary = {}      # the server's shop info (name, merchants, goods...)
var _place := ""                # piazza_<zone> or cortile_castello
var _layout: Dictionary = LAYOUT
var _bg: Texture2D = null
var _faces: Dictionary = {}     # merchant -> Texture2D
var _icons: Dictionary = {}     # item -> Texture2D
const BOARDS_TINT := Color(1.0, 0.86, 0.72)
var _boards: Texture2D          # the boards nailed across a closed shop's door
var _canvas: Control
var _knight: Sprite2D
var _walk: Array = []           # walking frames
var _idle: Texture2D = null
var _walk_anchor := Vector2(76, 306)
var _idle_anchor := Vector2(50, 308)
var _pos := Vector2.ZERO
var _phase := 0.0
var _walk_step := WALK_STEP_SRC   # picture pixels of ground per walking frame
## Walking toward the viewer and away: {"front"|"back": load_walk()}; "side" uses _walk above.
var _walks: Dictionary = {}
var _facing := "side"
var _time := 0.0
var _prompt_key := ""              # the E prompt on show, to fade a new one in
var _prompt_since := 0.0
var _sel := 0
var _slots: Array = []
var _bubble := ""
var _since := 0.0               # messages after this time answer what I did here
var _dice: Dictionary = {}      # the hand on the table, see show_dice(); "phase": wait/choose/settle/done
var _rules := false             # the Keeper's Judgement rules shown over the shop
var _faces_dice: Array = []     # the six dice faces (assets/ui/dadi/<0-5>.png, WorldSim.DICE_FACES)
var _table: DadiTavolo = null  # the tavern table seen from above, with the 3D dice (dadi_tavolo.gd)
var _closed_at := -1.0
var _front: Control
var _anim: VideoStreamPlayer       # the square's painting alive (fire, smoke), through a mask
var _anim_front: TextureRect       # the same clip over the walls in front of the knight
var _doors: Control                # boarded / glowing doors, over the clip
var _labels: Control               # texts, over everything
var _cuts: Dictionary = {}       # path -> Texture2D: cutouts of the pieces in front (the well)
var _light: Dictionary = SceneLight.NEUTRAL   # the square's light, read from its painting
var _shadow: Sprite2D
var _contact: Sprite2D             # the dark under his soles, so he stands on the stones
var _ghost_clip: Control           # the pieces in front again, only to clip the ghost to them
var _ghost: Sprite2D               # the knight seen through what hides him, as on the map
var _rng := RandomNumberGenerator.new()
var _loops: Dictionary = {}        # sound loop name -> AudioStreamPlayer (made the first time it is heard)
var _coins: Array = []             # the coin clinks
var _coin_player: AudioStreamPlayer = null
var _gold := -1                    # money seen last frame in a shop (-1: not in a shop)
var _weather: Node2D = null        # the land's foul weather over the square, as on the map (not in the shops)
var _weather_key := ""             # which: "<zone>/<strength>", "" for none


func _ready() -> void:
	layer = 8
	visible = false
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP   # nothing on the map underneath gets clicks
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	# The clip of the painting (tools/arte/village/animazioni/anima.py): shown only through its mask.
	_anim = VideoStreamPlayer.new()
	_anim.expand = true
	_anim.loop = true
	_anim.volume_db = -80.0
	_anim.size = SCREEN
	_anim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anim.material = _mask_material()
	_anim.visible = false
	_canvas.add_child(_anim)
	_doors = Control.new()
	_doors.size = SCREEN
	_doors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_doors.draw.connect(_draw_doors)
	_canvas.add_child(_doors)
	_knight = Sprite2D.new()
	_knight.centered = false
	var mat := ShaderMaterial.new()
	mat.shader = TINT_SHADER
	# Painted like the square around him (tools/dipingi.py, knight_tint.gdshader "paint").
	mat.set_shader_parameter("paint", float(OS.get_environment("UI_PAINT")) if OS.has_environment("UI_PAINT") else 1.0)
	mat.set_shader_parameter("cloth_shade", 1.0)
	_knight.material = mat
	add_child(_knight)
	_shadow = SceneLight.make_shadow(_light)
	_shadow.show_behind_parent = true
	_knight.add_child(_shadow)
	# The cast shadow leaves the feet towards the viewer, hidden by the legs where they touch the
	# ground: without this soft dark right under the soles he seems to hover over the square.
	_contact = Sprite2D.new()
	var blob := GradientTexture2D.new()
	blob.fill = GradientTexture2D.FILL_RADIAL
	blob.fill_from = Vector2(0.5, 0.5)
	blob.fill_to = Vector2(1.0, 0.5)
	blob.width = 128
	blob.height = 128
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.015, 0.03, 0.95))
	g.set_color(1, Color(0.02, 0.015, 0.03, 0.0))
	g.add_point(0.5, Color(0.02, 0.015, 0.03, 0.6))
	blob.gradient = g
	_contact.texture = blob
	_contact.show_behind_parent = true
	_knight.add_child(_contact)
	_front = Control.new()   # painted pieces that stand in front of the knight, and the texts
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_anim_front = TextureRect.new()
	_anim_front.size = SCREEN
	_anim_front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_anim_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anim_front.material = _mask_material()
	_anim_front.visible = false
	_front.add_child(_anim_front)
	# Where a piece in front hides the knight he shows through it as a pale silhouette, like
	# behind a town or a lair on the map: a copy of him clipped to the same pieces.
	_ghost_clip = Control.new()
	_ghost_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ghost_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_ghost_clip.draw.connect(func() -> void: _draw_pieces(_ghost_clip))
	add_child(_ghost_clip)
	_ghost = Sprite2D.new()
	_ghost.centered = false
	var gm := ShaderMaterial.new()
	var gs := Shader.new()
	gs.code = load("res://scripts/world_view.gd").GHOST_SHADER_CODE
	gm.shader = gs
	_ghost.material = gm
	_ghost_clip.add_child(_ghost)
	_labels = Control.new()
	_labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.draw.connect(_draw_labels)
	add_child(_labels)
	# In town the knight strolls with his sword sheathed (camminata_citta, fermo_citta); the
	# fighting walk and guard only if those are missing.
	var dir := "res://assets/characters/knight_sprites/"
	var walk := "camminata_citta" if ResFile.exists(dir + "camminata_citta/000.png") else "camminata"
	var still := "fermo_citta" if ResFile.exists(dir + "fermo_citta/000.png") else "guardia"
	for i in 64:
		var p := dir + walk + "/%03d.png" % i
		if not ResFile.exists(p):
			break
		_walk.append(ImageTexture.create_from_image(ResFile.image(p)))
	if ResFile.exists(dir + still + "/000.png"):
		_idle = ImageTexture.create_from_image(ResFile.image(dir + still + "/000.png"))
	_walk_anchor = _anchor(dir + walk + "/anim.json", _walk_anchor)
	_idle_anchor = _anchor(dir + still + "/anim.json", _idle_anchor)
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + walk + "/anim.json"))
	if info is Dictionary and info.has("stride") and int(info.get("frames", 0)) > 0:
		_walk_step = float(info["stride"]) / float(info["frames"])   # ground per frame, no sliding feet
	for f: String in ["front", "back"]:
		var wk := load_walk("camminata_fronte" if f == "front" else "camminata_schiena")
		if not wk.is_empty():
			_walks[f] = wk
	for m: String in MERCHANT_FACE.values() + ["castellano"]:
		var t := _tex("res://assets/merchants/%s.png" % m)
		if t != null:
			_faces[m] = t
	for i in WorldSim.DICE_FACES.size():
		_faces_dice.append(_tex("res://assets/ui/dadi/%d.png" % i))
	_boards = _tex("res://assets/ui/assi_sbarrate.png")
	for item: String in WorldSim.GOODS.keys() + ["dadi", "stanza", "esci"]:
		var t := _tex("res://assets/ui/negozio/%s.png" % item)
		if t != null:
			_icons[item] = t


static func _tex(path: String) -> Texture2D:
	if not ResFile.exists(path):
		return null
	return ImageTexture.create_from_image(ResFile.image(path))


## A walk cut from a clip: {"frames": [Texture2D], "anchor": feet point, "step": picture pixels of
## ground per frame (anim.json stride / frames)}; empty if the frames are missing.
static func load_walk(name: String) -> Dictionary:
	var dir := "res://assets/characters/knight_sprites/%s/" % name
	var frames: Array = []
	for i in 64:
		var p := dir + "%03d.png" % i
		if not ResFile.exists(p):
			break
		frames.append(ImageTexture.create_from_image(ResFile.image(p)))
	if frames.is_empty():
		return {}
	var out := {"frames": frames, "anchor": _anchor(dir + "anim.json", Vector2(76, 306)), "step": WALK_STEP_SRC}
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "anim.json"))
	if info is Dictionary and info.has("stride") and int(info.get("frames", 0)) > 0:
		out["step"] = float(info["stride"]) / float(info["frames"])
	return out


static func _anchor(path: String, fallback: Vector2) -> Vector2:
	if not ResFile.exists(path):
		return fallback
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary and d.has("anchor"):
		return Vector2(float(d["anchor"][0]), float(d["anchor"][1]))
	return fallback


func is_open() -> bool:
	return mode != ""


## Enter the outpost / castle the knight stands in (world.me["shop"]).
func open(shop: Dictionary, color: Color) -> void:
	if _time - _closed_at < 0.3:   # the key that closed it is not a new press
		return
	_shop = shop
	var sid := int(shop["id"])
	if sid >= WorldSim.CASTLE_SHOP:
		_place = "cortile_castello"
	else:
		_place = "piazza_" + str(world.towns.filter(func(t: Dictionary) -> bool: return int(t["id"]) == sid)[0]["zone"]) \
			if world.towns.any(func(t: Dictionary) -> bool: return int(t["id"]) == sid) else "piazza_foresta"
	if OS.get_environment("UI_VILLAGE_PLACE") != "":   # test: another square's painting
		_place = OS.get_environment("UI_VILLAGE_PLACE")
	_bg = _tex("res://assets/village/%s/full.png" % _place)
	_light = SceneLight.analyse("res://assets/village/%s/full.png" % _place, Vector2(0.5, 0.6)).duplicate()
	_light["bump"] = 0.0   # 2D lights do not reach this CanvasLayer: no relief to light
	(_shadow.material as ShaderMaterial).set_shader_parameter("strength", float(_light["shadow"]))
	_layout = LAYOUT.duplicate(true)
	var hp := "res://assets/village/%s/hotspots.json" % _place
	if ResFile.exists(hp):
		var d = JSON.parse_string(FileAccess.get_file_as_string(hp))
		if d is Dictionary:
			_layout.merge(d, true)
	(_knight.material as ShaderMaterial).set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	(_ghost.material as ShaderMaterial).set_shader_parameter("tint", color.lightened(0.35))
	_pos = Vector2(_layout["start"][0], _layout["start"][1])
	var at := OS.get_environment("UI_VILLAGE_POS").split(",")   # test: stand the knight here
	if at.size() == 2:
		_pos = Vector2(float(at[0]), float(at[1]))
	_start_anim()
	mode = "square"
	visible = true
	if OS.get_environment("UI_VILLAGE_DICE") != "":   # test: straight to the dice table (bet, choose, done, rules)
		_dice_test.call_deferred(OS.get_environment("UI_VILLAGE_DICE"))


func _dice_test(step: String) -> void:
	_shop["dice"] = true
	_enter_shop("taverna")
	_sit_at_table()
	if step == "rules":
		_rules = true
	if step in ["choose", "done"]:
		await get_tree().create_timer(1.0).timeout
		_dice = {"phase": "wait", "t": _time, "mine": [], "his": [], "bet_i": 1}
		world.roll_dice.rpc_id(1, int(WorldSim.DICE_BETS[1]))
	if step == "done":
		await get_tree().create_timer(3.0).timeout
		_dice["phase"] = "settle"
		_since = world._now()
		world.keep_dice.rpc_id(1, [true, false, false])


func close() -> void:
	mode = ""
	visible = false
	_anim.stop()


const ANIM_MASK_SHADER := """
shader_type canvas_item;
uniform sampler2D mask : filter_linear;
void fragment() {
	COLOR.a *= texture(mask, UV).r;
}
"""
static var _anim_shader: Shader = null


func _mask_material() -> ShaderMaterial:
	if _anim_shader == null:
		_anim_shader = Shader.new()
		_anim_shader.code = ANIM_MASK_SHADER
	var m := ShaderMaterial.new()
	m.shader = _anim_shader
	return m


## The square's clip, if it has one: anima.ogv with anima_maschera.png (behind the knight) and
## anima_davanti.png (the part over the walls that stand in front of him).
func _start_anim() -> void:
	_anim.stop()
	_anim.stream = null
	var dir := "res://assets/village/%s/" % _place
	if OS.get_environment("VILLAGE_ANIM") == "0" or not ResFile.exists(dir + "anima.ogv") \
			or not ResFile.exists(dir + "anima_maschera.png"):
		return
	var v := VideoStreamTheora.new()
	v.file = dir + "anima.ogv"
	_anim.stream = v
	(_anim.material as ShaderMaterial).set_shader_parameter("mask", _tex(dir + "anima_maschera.png"))
	(_anim_front.material as ShaderMaterial).set_shader_parameter("mask",
		_tex(dir + "anima_davanti.png") if ResFile.exists(dir + "anima_davanti.png") else null)
	_anim.play()
	_anim_front.texture = _anim.get_video_texture()
	_closed_at = _time


func _here() -> String:
	return _place.trim_prefix("piazza_") if _place.begins_with("piazza_") else "castello"


func _process(delta: float) -> void:
	_time += delta
	_update_sound(delta)
	if mode == "":
		return
	Watchdog.step = "piazza"   # only when open: closed, it made every slow frame on the map look like the square's
	var me: Dictionary = world.me
	if not me.has("shop") or int(me.get("state", 0)) != WorldSim.PState.FREE:
		close()
		return
	_shop = me["shop"]
	# I opens the backpack here too (selling at the merchant's counter, the diary); while it is
	# open, and the frame it closes on (its Esc must not also leave the shop), it has the keys.
	var pack_up: bool = view != null and view.pack_open()
	if pack_up or _pack_was_up:
		_pack_was_up = pack_up
		_since = world._now()   # its answers are shown in the pack, not in the bubble
	elif Input.is_action_just_pressed("inventory") and _dice.is_empty() and view != null:
		view.open_pack()
		_pack_was_up = true
	elif mode == "square":
		_square_input(delta)
	elif mode == "castellano":
		_castellano_input()
	else:
		_shop_input()
		_take_answer()
		if _dice.has("say") and not _table_view().busy():   # the hand over and the dice still: the innkeeper speaks
			_bubble = str(_dice["say"])
			_greet_voice(str(_dice.get("voice", "")), 0.2)
			_dice.erase("say")
	var alive := mode == "square" and _anim.stream != null
	_anim.visible = alive
	_anim.paused = not alive
	_anim_front.visible = alive and _anim_front.material.get_shader_parameter("mask") != null
	_canvas.queue_redraw()
	_doors.queue_redraw()
	_front.queue_redraw()
	_ghost_clip.visible = mode == "square" and _knight.visible and _ghost.texture != null
	_ghost_clip.queue_redraw()
	_update_weather()
	_labels.queue_redraw()


## The weather of this square's land, as on the map (docs/design/clima.md): what falls or blows
## across the square, and the glass. Under the texts; hidden inside a shop.
func _update_weather() -> void:
	var foul := WeatherFX.foul(world)
	var sid := int(_shop.get("id", -1))
	var land: String = WorldSim.ZONES[sid - WorldSim.CASTLE_SHOP] if sid >= WorldSim.CASTLE_SHOP \
		else _place.trim_prefix("piazza_")
	var amount := WeatherFX.strength(world)
	var key := "%s/%.2f" % [land, amount] if not foul.is_empty() and foul == land else ""
	if key != _weather_key:
		_weather_key = key
		if _weather != null:
			_weather.queue_free()
			_weather = null
		if not key.is_empty():
			_weather = Node2D.new()
			add_child(_weather)
			move_child(_weather, _labels.get_index())
			for cfg: Dictionary in ArenaAir.WEATHER.get(land, []) + ArenaAir.WEATHER_FRONT.get(land, []):
				_weather.add_child(ArenaAir._make_layer(cfg))
			var glass := Control.new()   # the glass needs a Control to fill the screen
			glass.size = SCREEN
			glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_weather.add_child(glass)
			WeatherFX.add_glass(glass, land, amount, true, false)
	if _weather != null:
		_weather.visible = mode == "square"


# --- Sound --------------------------------------------------------------------------

## The sound of the square and of each shop (assets/audio/citta/<name>.ogg), loops on the effects
## bus that cross-fade as you go in and out; the castle courtyard sounds like a square for now.
## Coins clink when your money changes in a shop (buying, a room, the dice).
const SOUND_DIR := "res://assets/audio/citta/"
const SHOP_LOOP := {"armaiolo": "forgia", "maniscalco": "stalla", "pozionista": "erborista", "taverna": "taverna"}
const LOOP_DB := -16.0                          # the loops are normalised to -20 LUFS
const LOOP_TRIM := {"forgia": 4.0, "stalla": 2.0}  # these came out quieter
const LOOP_FADE := 1.0                          # seconds
const COIN_DB := -14.0


func _update_sound(delta: float) -> void:
	# The music (scripts/music.gd): the tavern's in the tavern, the castle's in its courtyard;
	# a town square keeps the map's, lower (world_view.gd).
	var music := ""
	if mode == "shop" and merchant == "taverna":
		music = "taverna"
	elif mode != "" and _place == "cortile_castello":
		music = "castello"
	Music.want("citta", music)
	if DisplayServer.get_name() == "headless":
		return
	var want := ""
	if mode == "square":
		want = "piazza"
	elif mode == "shop":
		want = SHOP_LOOP.get(merchant, "")
	if want != "" and not _loops.has(want):
		_loops[want] = _make_loop(want)
	for n: String in _loops:
		var p: AudioStreamPlayer = _loops[n]
		if p == null:
			continue
		var level := move_toward(float(p.get_meta("level")), 1.0 if n == want else 0.0, delta / LOOP_FADE)
		p.set_meta("level", level)
		p.volume_db = LOOP_DB + float(LOOP_TRIM.get(n, 0.0)) + linear_to_db(level) if level > 0.001 else -80.0
		if level > 0.0 and not p.playing:
			p.play(randf() * p.stream.get_length())
		elif level <= 0.0 and p.playing:
			p.stop()
	var gold := int(world.me.get("inv", {}).get("gold", 0)) if mode == "shop" and world != null else -1
	if gold >= 0 and _gold >= 0 and gold != _gold:
		_clink()
	_gold = gold


func _make_loop(n: String) -> AudioStreamPlayer:
	var path: String = SOUND_DIR + n + ".ogg"
	var stream: AudioStreamOggVorbis = ResFile.ogg(path) if ResFile.exists(path) else null
	if stream == null:
		return null
	stream.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	p.volume_db = -80.0
	p.set_meta("level", 0.0)
	add_child(p)
	return p


func _clink() -> void:
	if _coin_player == null:
		for i in range(1, 10):
			var path := SOUND_DIR + "monete_%d.ogg" % i
			if not ResFile.exists(path):
				break
			var s := ResFile.ogg(path)
			if s != null:
				_coins.append(s)
		_coin_player = AudioStreamPlayer.new()
		_coin_player.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
		_coin_player.volume_db = COIN_DB
		add_child(_coin_player)
	if _coins.is_empty():
		return
	_coin_player.stream = _coins[randi() % _coins.size()]
	_coin_player.pitch_scale = randf_range(0.95, 1.05)
	_coin_player.play()


# --- Square -------------------------------------------------------------------------

func _square_input(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var w: Array = _layout["walk"]
	if not _on_floor(_pos):   # never stuck outside the floor (a door just off its edge)
		_pos = _onto_floor(_pos)
	var was := _pos
	var np := _pos + move * WALK_SPEED * delta
	var well: Array = _layout["well"]
	var wc := Vector2(well[0], well[1])
	# Walk round the well: its footprint is an ellipse, flat as the ground seen at 3/4.
	var sq := Vector2(1.0, 1.0 / WELL_FLAT)
	var rel := (np - wc) * sq
	if rel.length() < float(well[2]) + 20.0:
		np = wc + rel.normalized() * (float(well[2]) + 20.0) / sq
	# Feet stay on the floor: slide along its edge instead of stopping dead.
	for cand: Vector2 in [np, Vector2(np.x, _pos.y), Vector2(_pos.x, np.y)]:
		if _on_floor(cand):
			_pos = cand
			break
	# The knight: walking frames while moving, guard pose when still; a bit bigger further down.
	var sc: Array = _layout.get("scale", [0.34, 0.44])   # a painted square is drawn smaller: fit its doors
	var k := lerpf(float(sc[0]), float(sc[1]), inverse_lerp(float(w[1]), float(w[3]), _pos.y))
	_phase += _pos.distance_to(was) / k   # ground really covered, in picture pixels of the frames
	var walking := _pos.distance_to(was) > 0.01 and not _walk.is_empty()
	# Facing: mostly up or down shows him from behind or from the front, else in profile.
	if move.length() > 0.1:
		if absf(move.y) > absf(move.x) * 1.2:
			_facing = "front" if move.y > 0.0 else "back"
		else:
			_facing = "side"
	if not _walks.has(_facing):
		_facing = "side"
	var tex: Texture2D = _idle
	var anchor := _idle_anchor
	if _facing == "side":
		if walking:
			tex = _walk[posmod(int(_phase / _walk_step), _walk.size())]
			anchor = _walk_anchor
		if absf(move.x) > 0.1:
			_knight.flip_h = move.x < 0.0
	else:   # front and back: still, he stands on the walk's first frame
		var wk: Dictionary = _walks[_facing]
		var fr: Array = wk["frames"]
		tex = fr[posmod(int(_phase / float(wk["step"])), fr.size())] if walking else fr[0]
		anchor = wk["anchor"]
		_knight.flip_h = false
	_knight.texture = tex
	if tex != null:
		var ax := (tex.get_width() - anchor.x) if _knight.flip_h else anchor.x
		_knight.scale = Vector2(k, k)
		_knight.position = _pos - Vector2(ax, anchor.y) * k
		SceneLight.apply(_knight.material as ShaderMaterial, _light, -1.0 if _knight.flip_h else 1.0, RIM_PX)
		SceneLight.lay_child_shadow(_shadow, _knight, _light, Vector2(ax, anchor.y))
		_contact.position = Vector2(ax, anchor.y - 3.0)
		_contact.scale = Vector2(1.15, 0.26) * (0.75 + 0.5 * float(_light["shadow"]))
	_ghost.texture = tex
	_ghost.flip_h = _knight.flip_h
	_ghost.scale = _knight.scale
	_ghost.position = _knight.position
	if Input.is_action_just_pressed("ui_cancel") or (_at_gate(2.0) and move.y > 0.5):
		close()
		return
	if Input.is_action_just_pressed("interact"):
		var m := _door_here()
		if not m.is_empty() and (_shop["merchants"] as Array).has(m):
			_enter_shop(m)
		elif _at_castellano():
			open_castellano("menu")


## Where the feet may go: the "floor" polygon of the painting, or the "walk" rectangle.
func _on_floor(p: Vector2) -> bool:
	var f: Array = _layout.get("floor", [])
	if f.size() >= 3:
		return Geometry2D.is_point_in_polygon(p, _points(f))
	var w: Array = _layout["walk"]
	return p.x >= float(w[0]) and p.x <= float(w[2]) and p.y >= float(w[1]) and p.y <= float(w[3])


## `p` if the feet may stand there, else the nearest point of the floor's edge, a step inside.
func _onto_floor(p: Vector2) -> Vector2:
	if _on_floor(p):
		return p
	var f: Array = _layout.get("floor", [])
	if f.size() < 3:
		var w: Array = _layout["walk"]
		return Vector2(clampf(p.x, float(w[0]) + 1.0, float(w[2]) - 1.0), clampf(p.y, float(w[1]) + 1.0, float(w[3]) - 1.0))
	var pts := _points(f)
	var best := p
	var dist := INF
	for i in pts.size():
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])
		if q.distance_to(p) < dist:
			dist = q.distance_to(p)
			best = q
	var inward := (best - p).normalized() if dist > 0.01 else Vector2.DOWN
	for step: float in [4.0, 8.0, 16.0, 32.0]:
		if _on_floor(best + inward * step):
			return best + inward * step
	return Vector2(_layout["start"][0], _layout["start"][1]) if _layout.has("start") else best


## Within `margin` of the way out at the bottom.
func _at_gate(margin: float) -> bool:
	var g: Array = _layout["gate"]
	var gy := float(g[1]) if _layout.has("floor") else float(_layout["walk"][3])
	return _pos.y >= gy - margin and absf(_pos.x - float(g[0])) < float(_layout.get("gate_half", 90.0))


static func _points(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in a:
		out.append(Vector2(float(q[0]), float(q[1])))
	return out


func _door_here() -> String:
	for m: String in _layout["doors"]:
		var d: Array = _layout["doors"][m]
		if _pos.distance_to(Vector2(d[0], d[1])) <= DOOR_RADIUS:
			return m
	return ""


# --- The Castellano ------------------------------------------------------------------

## The arch at the back of a castle courtyard (hotspots.json "castellano"): his alley. Only in
## the knight's own castle: in the others the arch is just a wall.
func _at_castellano() -> bool:
	if _place != "cortile_castello" or not _layout.has("castellano") \
			or int(_shop.get("id", -1)) != WorldSim.CASTLE_SHOP + int(world.me.get("home", -1)):
		return false
	var c: Array = _layout["castellano"]
	return _pos.distance_to(Vector2(float(c[0]), float(c[1]))) <= DOOR_RADIUS


var _cast_line := ""            # what he is saying (castellano_testi.gd id)
var _cast_opts: Array = []      # [label, action] under his words


## Into his alley, with him saying `line` (castellano_testi.gd): "offerta" at a new game, "menu"
## when the knight walks in, the first of AFTER_LESSON (the pages) back from the lesson, "dopo_prova" from a trial.
func open_castellano(line: String) -> void:
	if mode == "" or not CastellanoTesti.LINES.has(line):
		return
	mode = "castellano"
	merchant = ""
	_knight.visible = false
	_dice = {}
	_rules = false
	_since = world._now()
	UiSound.play(self, DOOR, -8.0)
	_cast_say(line)


func _cast_say(line: String) -> void:
	_cast_line = line
	_bubble = str(CastellanoTesti.LINES[line])
	_sel = 0
	var pages: Array = CastellanoTesti.AFTER_LESSON
	if line == "offerta":
		_cast_opts = [["Mostrami", "lezione"], ["Un'altra volta", "rifiuto"]]
	elif line == "rifiuto":
		_cast_opts = [["Congedati", "esci"]]
	elif line == pages[pages.size() - 1]:
		_cast_opts = [["Prova un'arma", "prova"], ["Congedati", "esci"]]
	elif pages.has(line):
		_cast_opts = [["Continua", "avanti"], ["Basta così", "menu"]]
	else:
		_cast_opts = [["Insegnami a combattere", "lezione"], ["Prova un'arma", "prova"], ["Congedati", "esci"]]
	if _voice != null and is_instance_valid(_voice):
		_voice.queue_free()
	var path := CastellanoTesti.VOICE % line
	if ResourceLoader.exists(path):
		get_tree().create_timer(0.25).timeout.connect(func() -> void:
			if is_inside_tree() and mode == "castellano" and _cast_line == line:
				_voice = UiSound.play(self, path, 0.0))


func _castellano_input() -> void:
	if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left") \
			or Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		_sel = posmod(_sel - 1, _cast_opts.size())
	if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right") \
			or Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		_sel = posmod(_sel + 1, _cast_opts.size())
	var act := ""
	if Input.is_action_just_pressed("ui_cancel"):
		act = "rifiuto" if _cast_line == "offerta" else "esci"
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		act = str(_cast_opts[clampi(_sel, 0, _cast_opts.size() - 1)][1])
	match act:
		"lezione", "prova":
			UiSound.play(self, "conferma")
			if view != null:
				view.castellano_after = act
			world.request_training.rpc_id(1, act)   # the arena opens; the courtyard comes back after
		"rifiuto":
			_cast_say("rifiuto")
		"menu":
			_cast_say("menu")
		"avanti":
			var pages: Array = CastellanoTesti.AFTER_LESSON
			_cast_say(pages[mini(pages.find(_cast_line) + 1, pages.size() - 1)])
		"esci":
			_leave_castellano()


func _leave_castellano() -> void:
	mode = "square"
	if _voice != null and is_instance_valid(_voice):
		_voice.queue_free()
	UiSound.play(self, DOOR, -8.0)
	_knight.visible = true
	var c: Array = _layout.get("castellano", _layout["start"])
	_pos = _onto_floor(Vector2(float(c[0]), float(c[1])) + Vector2(0, 40))
	_facing = "front"


func _draw_castellano() -> void:
	var c := _canvas
	var font := ThemeDB.fallback_font
	if _faces.has("castellano"):
		var t: Texture2D = _faces["castellano"]
		var k := maxf(SCREEN.x / t.get_width(), SCREEN.y / t.get_height())
		var sz := t.get_size() * k
		c.draw_texture_rect(t, Rect2((SCREEN - sz) * 0.5, sz), false)
	else:
		c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color("2a2420"))
	_draw_bubble(c, font)
	Ink.shade_bottom(c, 520.0, 690.0, 0.88)
	c.draw_rect(Rect2(0, 690, SCREEN.x, 30), Color(0, 0, 0, 0.88))
	# His choices in a row, the chosen one framed in gold.
	var tf := Ink.text_font(700)
	var gap := 40.0
	var widths: Array = []
	var total := 0.0
	for o: Array in _cast_opts:
		var w := tf.get_string_size(tr(str(o[0])), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 56.0
		widths.append(w)
		total += w
	total += gap * (_cast_opts.size() - 1)
	var x := (SCREEN.x - total) * 0.5
	for i in _cast_opts.size():
		var r := Rect2(x, 610, float(widths[i]), 52)
		var chosen := i == _sel
		c.draw_rect(r, Color(0, 0, 0, 0.55))
		c.draw_rect(r, GOLD if chosen else Color(GOLD, 0.35), false, 3.0 if chosen else 2.0)
		if chosen:
			c.draw_rect(r, Color(GOLD, 0.14))
		var label := tr(str(_cast_opts[i][0]))
		c.draw_string_outline(tf, Vector2(r.position.x, r.position.y + 35), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, 6, Color(0, 0, 0, 0.85))
		c.draw_string(tf, Vector2(r.position.x, r.position.y + 35), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, GOLD if chosen else PALE)
		x += float(widths[i]) + gap
	c.draw_string(font, Vector2(0, 704), Lingua.t("← → scegli    E / A conferma    Esc / B esci"), HORIZONTAL_ALIGNMENT_RIGHT, SCREEN.x - 30, 14, Color(PALE, 0.6))
	c.draw_rect(Rect2(Vector2(4, 4), SCREEN - Vector2(8, 8)), GOLD.darkened(0.4), false, 6.0)
	c.draw_rect(Rect2(Vector2(12, 12), SCREEN - Vector2(24, 24)), Color("1c140e"), false, 3.0)
	_text_outline(c, font, Vector2(30, 46), "%s - %s" % [tr("Il Castellano"), tr(str(_shop.get("name", "")))], 22, GOLD, 500, HORIZONTAL_ALIGNMENT_LEFT)


func _enter_shop(m: String) -> void:
	merchant = m
	mode = "shop"
	_knight.visible = false
	_sel = 0
	_rng.randomize()
	var who: String = m if m != "taverna" or bool(_shop.get("dice", false)) else "locanda"
	var lines: Array = GREET[who]
	var n := _rng.randi_range(0, lines.size() - 1)
	_bubble = lines[n]
	UiSound.play(self, DOOR, -4.0)
	if m == "taverna" and not str(_shop.get("lore", "")).is_empty():
		_bubble = str(_shop["lore"])   # every innkeeper tells a piece of the lore, a new one every few minutes
	else:   # the greeting said aloud, in the player's language, after the door
		_greet_voice(GREET_VOICE % [Lingua.current(), who, n + 1])
	_since = world._now()
	_dice = {}
	_rules = false


func _leave_shop() -> void:
	mode = "square"
	if _voice != null and is_instance_valid(_voice):
		_voice.queue_free()   # he walked out: the merchant stops mid-sentence
	UiSound.play(self, DOOR, -8.0)
	_knight.visible = true
	var d: Array = _layout["doors"][merchant]
	_pos = _onto_floor(Vector2(d[0], d[1]) + Vector2(0, 30))


# --- Shop -----------------------------------------------------------------------------

## The slots on the counter: [{kind: buy/room/dice/exit, item, name, price, stock, why}].
func _build_slots() -> Array:
	var inv: Dictionary = world.me.get("inv", {})
	var out: Array = []
	for g: Dictionary in _shop.get("goods", []):
		var item: String = g["item"]
		if WorldSim.GOODS[item]["merchant"] != merchant:
			continue
		var why := _cannot_buy(item, inv)
		if why.is_empty() and int(g["stock"]) == 0:
			why = "finito"
		if why.is_empty() and int(inv.get("gold", 0)) < int(g["price"]):
			why = "troppo caro"
		out.append({"kind": "buy", "item": item, "name": WorldSim.GOODS[item]["name"], "price": int(g["price"]),
			"stock": int(g["stock"]), "why": why, "info": GOOD_INFO[item]})
	if merchant == "taverna":
		var price := int(_shop.get("room_price", 0))
		var mine := int(world.me.get("room", -1))
		var home_here := int(_shop.get("id", -1)) == WorldSim.CASTLE_SHOP + int(world.me.get("home", -1))
		var why := ""
		if mine == int(_shop.get("id", -1)) or (home_here and mine < 0):
			why = "è già la tua"
		elif int(inv.get("gold", 0)) < price:
			why = "troppo caro"
		out.append({"kind": "room", "item": "stanza", "name": "Torna a dormire al castello" if home_here else "Prendi una stanza",
			"price": price, "stock": -1, "why": why,
			"info": "Se cadi in una tana ti risvegli qui, non al tuo castello. Vale finché non ne prendi un'altra."})
	if merchant == "taverna" and bool(_shop.get("dice", false)):
		out.append({"kind": "rules", "item": "regole", "name": "Le regole del Giudizio del Custode", "price": 0, "stock": -1,
			"why": "", "info": "Le combinazioni dalla più forte alla più debole, a cosa servono il Custode e la Morte."})
		# one seat at the table: the stake is chosen there (_dice_bet_input)
		var why := ""
		if int(inv.get("gold", 0)) < int(WorldSim.DICE_BETS[0]):
			why = "troppo caro"
		out.append({"kind": "dice", "item": "dadi", "name": "Il Giudizio del Custode", "price": WorldSim.DICE_BETS[0],
			"stock": -1, "why": why,
			"info": "Siediti al tavolo dell'oste: tre dadi a testa, un rilancio, la posta la scegli lì."})
	out.append({"kind": "exit", "item": "", "name": "Esci", "price": 0, "stock": -1, "why": "", "info": "Torna in piazza."})
	return out


func _cannot_buy(item: String, inv: Dictionary) -> String:
	match item:
		"cuoio", "maglia", "piastre", "spada", "ascia", "mazza", "spadone", "scudo", "scudo_ferro":
			var slot := WorldSim.gear_slot(item)
			if str(inv.get(slot, "")) == item:
				return "ce l'hai addosso"
			var worn_free := str(inv.get(slot, "")) == "" and not (slot == "shield" and WorldSim.two_handed(str(inv.get("weapon", ""))))
			if not worn_free and Pack.free_spot(inv.get("pack", []), item).x < 0:
				return "zaino pieno"
		"cura", "forza", "vigore":
			if Pack.free_spot(inv.get("pack", []), item).x < 0:
				return "zaino pieno"
		"cavallo":
			if bool(inv.get("horse", false)):
				return "ce l'hai"
		"ferri":
			if not bool(inv.get("horse", false)):
				return "serve un cavallo"
			if bool(inv.get("ferri", false)):
				return "ce li hai"
		"voce":
			if bool(_shop.get("rumour_done", false)):
				return "già sentita"
	return ""


func _shop_input() -> void:
	_slots = _build_slots()
	if _rules:
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") \
				or Input.is_action_just_pressed("ui_cancel"):
			_rules = false
		return
	if _dice_input():
		return
	_sel = clampi(_sel, 0, _slots.size() - 1)
	if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
		_sel = posmod(_sel - 1, _slots.size())
	if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
		_sel = posmod(_sel + 1, _slots.size())
	if Input.is_action_just_pressed("ui_cancel"):
		_leave_shop()
		return
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		var s: Dictionary = _slots[_sel]
		if s["kind"] == "exit":
			_leave_shop()
			return
		if not str(s["why"]).is_empty():
			_bubble = _refusal(s)
			UiSound.play(self, "errore")
			return
		# The answer comes back in this same millisecond when the server is this game (solo):
		# taken from a moment before, or the bubble would miss it (the innkeeper's rumour).
		_since = world._now() - 0.01
		match s["kind"]:
			"rules": _rules = true
			"buy": world.buy_item.rpc_id(1, s["item"])
			"room": world.take_room.rpc_id(1)
			"dice":
				_sit_at_table()


func _refusal(s: Dictionary) -> String:
	match str(s["why"]):
		"troppo caro": return "Senza monete non si compra niente, cavaliere."
		"finito": return "L'ho finito. Torna un'altra volta."
		"è già la tua": return "La tua stanza è già qui, cavaliere."
	return tr(str(s["why"])).capitalize() + "."


## The server's answer (a message in world.log_lines) goes in the speech bubble.
func _take_answer() -> void:
	for line: Dictionary in world.log_lines:
		if float(line["t"]) > _since:
			if str(_dice.get("phase", "")) != "done":   # a hand over: the innkeeper has said his own words
				_bubble = str(line["text"])
			_since = float(line["t"])


## At the table, before a hand: the stake is chosen there (WorldSim.DICE_BETS). The cursor starts
## on the last one played, or a lower one if that is no longer affordable.
func _sit_at_table() -> void:
	var gold := int(world.me.get("inv", {}).get("gold", 0))
	var bets: Array = WorldSim.DICE_BETS
	var cur := maxi(0, int(_dice.get("bet_i", 0)))
	while cur > 0 and gold < int(bets[cur]):
		cur -= 1
	_dice = {"phase": "bet", "t": _time, "mine": [], "his": [], "cur": cur, "bet_i": cur}
	_table_view().clear()
	_table_view().use_table(int(_shop.get("id", 0)))   # each tavern its own table
	_load_coin_piles()
	_bubble = "Quattro Sigilli, un Custode e la Morte. Tre dadi per decidere la sorte. Quanto metti sul tavolo?"


## The stake: ← → over the stakes and the "Regole" button, E plays (or opens the rules),
## Esc goes back to the counter.
func _dice_bet_input() -> void:
	var bets: Array = WorldSim.DICE_BETS
	var n := bets.size() + 1
	var cur := int(_dice["cur"])
	if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
		_dice["cur"] = posmod(cur - 1, n)
	if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
		_dice["cur"] = posmod(cur + 1, n)
	if Input.is_action_just_pressed("ui_cancel"):
		_dice = {}
		return
	if not (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept")):
		return
	if cur == bets.size():
		_rules = true
		return
	var bet := int(bets[cur])
	if int(world.me.get("inv", {}).get("gold", 0)) < bet:
		_bubble = "Senza monete non si gioca, cavaliere."
		return
	_dice = {"phase": "wait", "t": _time, "mine": [], "his": [], "bet_i": cur}
	_table_view().clear()
	_bubble = "Vediamo chi ride per ultimo."
	_since = world._now() - 0.01
	world.roll_dice.rpc_id(1, bet)


## While a hand waits for your choice the arrows move over your three dice, the "Lancia" button
## and the "Regole" one: E keeps or frees a die, on "Lancia" throws the free ones, on "Regole"
## opens the rules (to look at them before choosing); Esc keeps them all.
## True while the dice take the input.
func _dice_input() -> bool:
	if _dice.is_empty():
		return false
	match str(_dice["phase"]):
		"bet":
			_dice_bet_input()
			return true
		"done":   # E: another hand (the stake again), Esc: back to the counter
			if _table_view().busy():
				return true
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
				_sit_at_table()
			elif Input.is_action_just_pressed("ui_cancel"):
				_dice = {}
			return true
	if str(_dice["phase"]) != "choose" or _table_view().busy():
		return true   # waiting for the server, or the dice are still rolling
	var cur := int(_dice["cur"])
	if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
		_dice["cur"] = posmod(cur - 1, 5)
	if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
		_dice["cur"] = posmod(cur + 1, 5)
	var throw := Input.is_action_just_pressed("ui_cancel")
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		if cur < 3:
			_dice["keep"][cur] = not bool(_dice["keep"][cur])
		elif cur == 4:
			_rules = true
			return true
		else:
			throw = true
	if throw:
		if Input.is_action_just_pressed("ui_cancel"):
			_dice["keep"] = [true, true, true]
		_dice["phase"] = "settle"
		_dice["t"] = _time
		_since = world._now()
		world.keep_dice.rpc_id(1, _dice["keep"])
	return true


## world.gd calls this when the dice come back: first the throw ({bet, mine, his}), then the
## settled hand ({first, mine, keep, his_first, his, his_keep, outcome, my_hand, his_hand}).
func show_dice(r: Dictionary) -> void:
	if mode != "shop":
		return
	var t := _table_view()
	if r.has("outcome"):
		_dice = {"phase": "done", "t": _time, "bet_i": int(_dice.get("bet_i", 0)), "mine": r["mine"], "his": r["his"], "keep": r["keep"],
			"his_keep": r["his_keep"], "outcome": int(r["outcome"]), "my_hand": r["my_hand"], "his_hand": r["his_hand"],
			"bet": int(_dice.get("bet", 0))}
		_dice["say"] = _dice_line(int(r["outcome"]), str(r["my_hand"]))   # said once the dice lie still
		# only the dice let go fly again; the kept ones stay where they lie
		t.throw(0, r["mine"], (r["keep"] as Array).map(func(k) -> bool: return not bool(k)))
		t.throw(1, r["his"], (r["his_keep"] as Array).map(func(k) -> bool: return not bool(k)), 0.3)
	else:
		_dice = {"phase": "choose", "t": _time, "mine": r["mine"], "his": r["his"], "keep": [true, true, true],
			"his_keep": [true, true, true], "cur": 3, "bet": int(r["bet"]), "bet_i": maxi(0, WorldSim.DICE_BETS.find(int(r["bet"])))}
		t.clear()
		t.throw(0, r["mine"], [true, true, true])
		t.throw(1, r["his"], [true, true, true], 0.35)


## The table and its dice, made the first time a hand is played.
var _last_say := ""

## The innkeeper's words on a hand just over (DICE_SAY).
func _dice_line(outcome: int, my_hand: String) -> String:
	var kind := "WIN" if outcome > 0 else ("LOSE" if outcome < 0 else "DRAW")
	if my_hand == "Giudizio Supremo" and outcome > 0:
		kind = "MY_SUPREME"
	elif my_hand == "Maledizione" and outcome < 0 and randf() < 0.6:
		kind = "MY_CURSE"
	var pool: Array = DICE_SAY[kind]
	var i := randi() % pool.size()
	if str(pool[i]) == _last_say and pool.size() > 1:
		i = (i + 1) % pool.size()
	_last_say = str(pool[i])
	# The same line spoken: voci/<lang>/oste_dadi_<kind>_<n>.ogg (tools/suoni_elevenlabs.py).
	_dice["voice"] = DICE_VOICE % [Lingua.current(), DICE_VOICE_KIND[kind], i + 1]
	return _last_say


func _table_view() -> DadiTavolo:
	if _table == null:
		_table = DadiTavolo.new()
		add_child(_table)
	return _table


# --- Drawing -----------------------------------------------------------------------------

func _draw_screen() -> void:
	if mode == "square":
		_draw_square()
	elif mode == "shop":
		_draw_shop()
	elif mode == "castellano":
		_draw_castellano()


func _draw_square() -> void:
	var c := _canvas
	if _bg != null:
		c.draw_texture_rect(_bg, Rect2(Vector2.ZERO, SCREEN), false)
	else:
		_draw_square_placeholder(c)


## Closed shops: boarded doors, drawn over the painting (and its clip) too.
func _draw_doors() -> void:
	if mode != "square":
		return
	var c := _doors
	for m: String in _layout["doors"]:
		var d: Array = _layout["doors"][m]
		var p := Vector2(d[0], d[1])
		var big := 1.0 if _bg == null else 0.72
		if not (_shop["merchants"] as Array).has(m) and _boards != null:
			# nailed over the painted door (about 44 wide and 75 tall, its middle 38 up), warmed to
			# the lantern light of the paintings
			var sz := Vector2(64.0, 80.0) * big
			c.draw_texture_rect(_boards, Rect2(p + Vector2(0.0, -40.0 * big) - sz * 0.5, sz), false, BOARDS_TINT)
		elif not (_shop["merchants"] as Array).has(m):
			c.draw_rect(Rect2(p + Vector2(-30, -62) * big, Vector2(60, 62) * big), Color(0.08, 0.06, 0.05, 0.85))
			c.draw_line(p + Vector2(-36, -52) * big, p + Vector2(36, -12) * big, Color("7a5a3a"), 9.0 * big)
			c.draw_line(p + Vector2(36, -52) * big, p + Vector2(-36, -12) * big, Color("7a5a3a"), 9.0 * big)
		elif _bg != null:   # an open door glows a little, so you see where to go
			var a := 0.18 + 0.1 * sin(_time * 3.0 + p.x)
			c.draw_set_transform(p + Vector2(0, -4), 0.0, Vector2(1.0, 0.4))
			c.draw_circle(Vector2.ZERO, 46.0, Color(1.0, 0.75, 0.35, a))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Over the knight: the painted pieces that stand in front of him, then the texts.
## A piece ({"poly": [[x, y], ...], "base": y}) is cut from the painting itself and covers the
## knight while his feet are above its base (behind it); no base: always in front (the walls).
## With "image" (a cutout next to the painting, drawn at "at") the piece is that picture
## instead: the well, cut out pixel by pixel so he shows through between roof, posts and rope
## (tools/arte/village/pozzi/pozzi.py).
func _draw_front() -> void:
	if mode == "square":
		_draw_pieces(_front)


func _draw_pieces(c: CanvasItem) -> void:
	if _bg == null:
		return
	for piece: Dictionary in _layout.get("front", []):
		if _pos.y >= float(piece.get("base", 1.0e9)):
			continue
		if piece.has("image"):
			var path := "res://assets/village/%s/%s" % [_place, piece["image"]]
			if not _cuts.has(path):
				_cuts[path] = _tex(path)
			var cut: Texture2D = _cuts[path]
			if cut != null:
				var at: Array = piece.get("at", [0, 0])
				c.draw_texture(cut, Vector2(float(at[0]), float(at[1])))
				continue
		var pts := _points(piece["poly"])
		var uv := PackedVector2Array()
		for q in pts:
			uv.append(q / SCREEN)
		var tris := Geometry2D.triangulate_polygon(pts)
		for i in range(0, tris.size(), 3):
			var t := PackedVector2Array([pts[tris[i]], pts[tris[i + 1]], pts[tris[i + 2]]])
			var tu := PackedVector2Array([uv[tris[i]], uv[tris[i + 1]], uv[tris[i + 2]]])
			c.draw_colored_polygon(t, Color.WHITE, tu, _bg)


func _draw_labels() -> void:
	if mode != "square":
		return
	var c := _labels
	var font := ThemeDB.fallback_font
	var castle := _place == "cortile_castello"
	var title: String = tr(str(_shop.get("name", "Castello")))
	var m := _door_here()
	var hint := ""
	# At a door: what E does, under the knight's feet as on the map (a closed shop: only its notice).
	var prompt := {}
	if not m.is_empty():
		prompt = {"title": tr("Entra nella bottega"), "sub": tr(WorldSim.MERCHANT_NAMES[m])} if (_shop["merchants"] as Array).has(m) \
			else {"title": tr("%s: chiusa, qui non c'è") % tr(SHOP_NAMES[m]), "sub": "", "nokey": true}
	if m.is_empty() and _at_castellano():
		prompt = {"title": tr("Vai dal Castellano"), "sub": tr("Il vicolo dietro l'arco")}
	var key := str(prompt.get("title", "")) + str(prompt.get("sub", ""))
	if key != _prompt_key:
		_prompt_key = key
		_prompt_since = _time
	if m.is_empty() and _at_gate(60.0):
		hint = "Scendi oltre il cancello per uscire"
	elif castle:
		var h := int(_shop.get("id", WorldSim.CASTLE_SHOP)) - WorldSim.CASTLE_SHOP
		var mine := h == int(world.me.get("home", -1))
		hint = "%s«%s»" % [tr("Il tuo castello - ") if mine else "", tr(WorldSim.HOUSE_MOTTOS[clampi(h, 0, 3)])]
	# The place's name on a hanging cloth (crimson at home, green in an outpost), the hint on a
	# strip of parchment under it: both at the top, so the doors and the gate stay in sight.
	Ribbon.draw(c, font, Vector2(SCREEN.x * 0.5, 50), title, hint, Ribbon.CRIMSON if castle else Ribbon.FOREST)
	if not prompt.is_empty() and _knight.visible:
		KeyPrompt.draw(c, font, str(prompt["title"]), str(prompt["sub"]), bool(prompt.get("nokey", false)),
			_pos + Vector2(0, 14), clampf((_time - _prompt_since) / 0.25, 0.0, 1.0))


func _draw_square_placeholder(c: Control) -> void:
	var ground: Color = ZONE_GROUND.get(_here(), ZONE_GROUND["foresta"])
	c.draw_rect(Rect2(Vector2.ZERO, SCREEN), ground.darkened(0.45))
	var w: Array = _layout["walk"]
	c.draw_rect(Rect2(w[0] - 20, w[1] - 10, w[2] - w[0] + 40, w[3] - w[1] + 20), ground)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 260:   # cobbles
		var p := Vector2(r.randf_range(w[0], w[2]), r.randf_range(w[1], w[3]))
		c.draw_circle(p, r.randf_range(5, 11), ground.lightened(r.randf_range(-0.12, 0.12)))
	var well: Array = _layout["well"]
	c.draw_circle(Vector2(well[0], well[1]), float(well[2]), Color("6e6658"))
	c.draw_circle(Vector2(well[0], well[1]), float(well[2]) - 14.0, Color("1a2226"))
	var g: Array = _layout["gate"]
	for dx: float in [-95.0, 95.0]:
		c.draw_rect(Rect2(g[0] + dx - 12, g[1] - 50, 24, 60), Color("4a3524"))
	for m: String in _layout["buildings"]:
		var b: Array = _layout["buildings"][m]
		var rect := Rect2(b[0], b[1], b[2], b[3])
		var open := (_shop["merchants"] as Array).has(m)
		var wall := Color("8a6e4b") if open else Color("5a4a3a")
		c.draw_rect(rect, wall)
		c.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.45)), Color("6b3a2a") if open else Color("4a3028"))
		c.draw_rect(rect, Color(0, 0, 0, 0.6), false, 3.0)
		var d: Array = _layout["doors"][m]
		var door := Vector2(d[0], d[1])
		c.draw_rect(Rect2(door + Vector2(-26, -56), Vector2(52, 56)), Color("2a1c10"))
		if open:
			c.draw_rect(Rect2(door + Vector2(-26, -56), Vector2(52, 56)), Color(1.0, 0.75, 0.35, 0.25 + 0.1 * sin(_time * 3.0)))
		var sign_at := door + Vector2(0, -86)
		if view != null:
			view._merchant_glyph(c, m, sign_at, 1.6)
		_text_outline(c, ThemeDB.fallback_font, door + Vector2(-100, -112), SHOP_NAMES[m], 18, Color("f3ead2"), 200)


func _draw_shop() -> void:
	var c := _canvas
	var font := ThemeDB.fallback_font
	if not _dice.is_empty():
		_draw_dice(c, font)
		return
	var face: String = MERCHANT_FACE[merchant]
	if _faces.has(face):
		var t: Texture2D = _faces[face]
		var k := maxf(SCREEN.x / t.get_width(), SCREEN.y / t.get_height())
		var sz := t.get_size() * k
		c.draw_texture_rect(t, Rect2((SCREEN - sz) * 0.5, sz), false)
	else:
		_draw_merchant_placeholder(c)
	# Counter with the goods (the painting has its own counter).
	var painted := _faces.has(face)
	if not painted:
		c.draw_rect(Rect2(0, 470, SCREEN.x, 130), WOOD)
		c.draw_rect(Rect2(0, 470, SCREEN.x, 10), WOOD.lightened(0.2))
	# The goods on the counter; the way out is not one of them: a door on the right edge, at the
	# end of the row (→ from the last good reaches it), with its name under it.
	var n := 0
	for sl: Dictionary in _slots:
		if sl["kind"] != "exit":
			n += 1
	var step := minf(170.0, 1000.0 / maxf(1, n))
	var x0 := (SCREEN.x - 120.0) * 0.5 - step * (n - 1) * 0.5
	var j := 0
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		if s["kind"] == "exit":
			_draw_exit(c, font, i == _sel)
			continue
		var p := Vector2(x0 + j * step, 540 if painted else 525)
		j += 1
		var dim := not str(s["why"]).is_empty()
		if i == _sel:
			var bob := sin(_time * 6.0) * 4.0
			c.draw_rect(Rect2(p + Vector2(-62, -62), Vector2(124, 124)), Color(GOLD, 0.18))
			c.draw_rect(Rect2(p + Vector2(-62, -62), Vector2(124, 124)), GOLD, false, 4.0)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -86 + bob), p + Vector2(12, -86 + bob), p + Vector2(0, -70 + bob)]), GOLD)
		_draw_good(c, s, p, dim)
		if s["kind"] in ["buy", "room"]:   # the price in gold on the counter
			_price(c, font, p + Vector2(0, 52 if painted else 62), int(s["price"]), dim)
	_draw_bubble(c, font)
	# Bottom: what is under the cursor, over a dark fade rising from the edge (no flat strip:
	# the painting goes on underneath).
	Ink.shade_bottom(c, 560.0, 690.0, 0.88)
	c.draw_rect(Rect2(0, 690, SCREEN.x, 30), Color(0, 0, 0, 0.88))
	if not _dice.is_empty() and str(_dice["phase"]) == "choose":
		_text_outline(c, font, Vector2(30, 640), "Il Giudizio del Custode: quali dadi tieni?", 22, GOLD, 900, HORIZONTAL_ALIGNMENT_LEFT)
		_text_outline(c, font, Vector2(30, 670), "← → scegli un dado, E lo tieni o lo lasci; poi E su Lancia: i dadi lasciati si rilanciano una volta. Il Custode vale come qualunque Sigillo.",
			15, PALE, 900, HORIZONTAL_ALIGNMENT_LEFT)
	elif not _slots.is_empty():
		var s: Dictionary = _slots[_sel]
		var title := tr(str(s["name"]))
		if s["kind"] == "buy":
			title += tr("  -  %d monete") % int(s["price"])
			if int(s["stock"]) > 0:
				title += tr("  (ne restano %d)") % int(s["stock"])
		if not str(s["why"]).is_empty():
			title += "  [%s]" % tr(str(s["why"]))
		_text_outline(c, font, Vector2(30, 640), title, 22, GOLD, 900, HORIZONTAL_ALIGNMENT_LEFT)
		_text_outline(c, font, Vector2(30, 670), str(s["info"]), 16, PALE, 900, HORIZONTAL_ALIGNMENT_LEFT)
	var inv: Dictionary = world.me.get("inv", {})
	_text_outline(c, font, Vector2(0, 640), Lingua.t("Monete: %d") % int(inv.get("gold", 0)), 20, GOLD, SCREEN.x - 30, HORIZONTAL_ALIGNMENT_RIGHT)
	c.draw_string(font, Vector2(0, 704), Lingua.t("← → scegli    E / A tieni o lancia    Esc / B tieni tutti" if not _dice.is_empty() and str(_dice["phase"]) == "choose" else "← → scegli    E / A compra    Esc / B esci"), HORIZONTAL_ALIGNMENT_RIGHT, SCREEN.x - 30, 14, Color(PALE, 0.6))
	# 80s frame round the whole scene.
	c.draw_rect(Rect2(Vector2(4, 4), SCREEN - Vector2(8, 8)), GOLD.darkened(0.4), false, 6.0)
	c.draw_rect(Rect2(Vector2(12, 12), SCREEN - Vector2(24, 24)), Color("1c140e"), false, 3.0)
	_text_outline(c, font, Vector2(30, 46), "%s - %s" % [tr(WorldSim.MERCHANT_NAMES[merchant]), tr(str(_shop.get("name", "")))], 22, GOLD, 500, HORIZONTAL_ALIGNMENT_LEFT)
	if _rules:
		_draw_rules(c, font)


## A price on the counter: the number in gold, outlined so it reads on the dark wood (no coin by it:
## the strip below says "coins"). Greyed when it cannot be bought.
func _price(c: Control, font: Font, p: Vector2, price: int, dim: bool) -> void:
	var text := str(price)
	var col := Color(0.62, 0.58, 0.52) if dim else GOLD
	var at := p - Vector2(60, 0)   # centred in a box 120 wide round p
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 6, Color(0, 0, 0, 0.8))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, col)


## Until the painting comes: the shop's back wall and the merchant as a big painted bust.
func _draw_merchant_placeholder(c: Control) -> void:
	var walls := {"armaiolo": Color("2e2018"), "maniscalco": Color("3a2c1c"), "pozionista": Color("24261e"), "taverna": Color("33221a")}
	var wall: Color = walls[merchant]
	for i in 12:   # vertical gradient
		c.draw_rect(Rect2(0, i * 40, SCREEN.x, 40), wall.lightened(0.02 * (12 - i)))
	match merchant:   # something of the trade on the wall
		"armaiolo":
			c.draw_circle(Vector2(1060, 330), 70.0, Color(1.0, 0.45, 0.1, 0.25))
			for x: float in [900.0, 960.0, 1020.0]:
				c.draw_line(Vector2(x, 220), Vector2(x, 420), Color("8c8c8c"), 6.0)
		"maniscalco":
			if view != null:
				view._horse_shape(c, Vector2(1080, 460), 3.0)
		"pozionista":
			for i in 10:
				var col: Color = [Color("a33"), Color("d84"), Color("47a"), Color("6a6")][i % 4]
				c.draw_rect(Rect2(860 + (i % 5) * 70, 230 + (i / 5) * 90, 34, 50), Color(col, 0.8))
		"taverna":
			c.draw_rect(Rect2(880, 250, 260, 200), Color("1a0f0a"))
			c.draw_circle(Vector2(1010, 420), 60.0, Color(1.0, 0.5, 0.1, 0.35))
	var skin := Color("c9a07a")
	var cloth: Color = {"armaiolo": Color("4a3628"), "maniscalco": Color("5a4a32"), "pozionista": Color("3c4a3a"), "taverna": Color("6a3a2a")}[merchant]
	var bx := 330.0
	c.draw_colored_polygon(PackedVector2Array([Vector2(bx - 190, 480), Vector2(bx - 150, 330), Vector2(bx - 60, 290),
		Vector2(bx + 60, 290), Vector2(bx + 150, 330), Vector2(bx + 190, 480)]), cloth)
	if merchant == "pozionista":   # hood behind the head
		c.draw_colored_polygon(PackedVector2Array([Vector2(bx - 110, 300), Vector2(bx - 95, 160), Vector2(bx, 95),
			Vector2(bx + 95, 160), Vector2(bx + 110, 300)]), Color("2e3a2c"))
	c.draw_rect(Rect2(bx - 28, 250, 56, 50), skin.darkened(0.1))
	c.draw_circle(Vector2(bx, 200), 78.0, skin)
	var blink := fmod(_time, 4.0) < 0.12
	for ex: float in [-28.0, 28.0]:
		if blink:
			c.draw_line(Vector2(bx + ex - 9, 190), Vector2(bx + ex + 9, 190), Color("2a1c10"), 3.0)
		else:
			c.draw_circle(Vector2(bx + ex, 190), 8.0, Color("f3ead2"))
			c.draw_circle(Vector2(bx + ex + 2, 191), 4.0, Color("2a1c10"))
	match merchant:
		"armaiolo":
			c.draw_rect(Rect2(bx - 70, 228, 140, 50), Color("3a2a1e"))   # beard
		"maniscalco":
			c.draw_rect(Rect2(bx - 55, 232, 110, 40), Color("9a9a96"))
		"taverna":
			c.draw_line(Vector2(bx - 50, 228), Vector2(bx + 50, 228), Color("3a2a1e"), 14.0)   # moustache
	c.draw_line(Vector2(bx - 20, 250), Vector2(bx + 20, 250), Color("6a3a2a"), 4.0)


## A good on the counter: its picture when there is one, otherwise a drawn stand-in.
## The shop's way out, on the right edge above the counter: the open door, smaller than the goods,
## "Esci" under it; chosen, it glows and the arrow points at it like at a good.
const EXIT_AT := Vector2(1196, 420)

func _draw_exit(c: Control, font: Font, chosen: bool) -> void:
	var p := EXIT_AT
	if chosen:
		var bob := sin(_time * 6.0) * 4.0
		for i in 4:
			c.draw_circle(p, 64.0 * (1.0 - i * 0.2), Color(GOLD, 0.06))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -74 + bob), p + Vector2(12, -74 + bob), p + Vector2(0, -58 + bob)]), GOLD)
	if _icons.has("esci"):
		var t: Texture2D = _icons["esci"]
		var k := 74.0 / maxf(t.get_width(), t.get_height())
		var sz := t.get_size() * k
		c.draw_texture_rect(t, Rect2(p - sz * 0.5, sz), false, Color.WHITE if chosen else Color(0.8, 0.78, 0.74))
	else:
		_draw_good(c, {"kind": "exit", "item": ""}, p, false)
	var tf := Ink.text_font(700)   # the shop speaks in the text font
	var label := tr("Esci")
	c.draw_string_outline(tf, Vector2(p.x - 80, p.y + 62), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 20, 6, Color(0, 0, 0, 0.85))
	c.draw_string(tf, Vector2(p.x - 80, p.y + 62), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 20, GOLD if chosen else PALE)


func _draw_good(c: Control, s: Dictionary, p: Vector2, dim: bool) -> void:
	var mod := Color(0.45, 0.42, 0.4, 0.8) if dim else Color.WHITE
	var item: String = s["item"]
	if s["kind"] == "rules":   # the Keeper's tile with a question mark
		var r := Rect2(p - Vector2(38, 44), Vector2(76, 76))
		_tile(c, WorldSim.KEEPER, r, mod)
		_text_outline(c, ThemeDB.fallback_font, p + Vector2(-60, 30), "?", 34, GOLD, 120)
		return
	if s["kind"] == "exit" and _icons.has("esci"):   # a door standing open (assets/ui/negozio/esci.png)
		item = "esci"
	elif s["kind"] == "exit":
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-30, -10), p + Vector2(10, -40), p + Vector2(10, 20)]), Color("f3ead2"))
		c.draw_rect(Rect2(p + Vector2(10, -18), Vector2(30, 16)), Color("f3ead2"))
		return
	if _icons.has(item):
		var t: Texture2D = _icons[item]
		var k := 92.0 / maxf(t.get_width(), t.get_height())
		var sz := t.get_size() * k
		c.draw_set_transform(p + Vector2(0, 30), 0.0, Vector2(1.0, 0.25))   # its shadow on the counter
		c.draw_circle(Vector2.ZERO, sz.x * 0.45, Color(0, 0, 0, 0.35))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c.draw_texture_rect(t, Rect2(p - sz * 0.5 - Vector2(0, 6), sz), false, mod)
		return
	if item in ["spada", "ascia", "mazza", "spadone", "scudo", "scudo_ferro"]:
		c.draw_set_transform(p + Vector2(0, 30), 0.0, Vector2(1.0, 0.25))
		c.draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.35))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		GearIcons.draw(c, item, Rect2(p - Vector2(48, 54), Vector2(96, 96)), mod)
		return
	if item == "cura" and view != null and view._ui.has("icon_pozione"):
		var t: Texture2D = view._ui["icon_pozione"]
		c.draw_texture_rect(t, Rect2(p - Vector2(45, 45), Vector2(90, 90)), false, mod)
		return
	match item:
		"cuoio", "maglia", "piastre":
			var col: Color = {"cuoio": Color("8a5a32"), "maglia": Color("8c8c90"), "piastre": Color("c8ccd2")}[item]
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-38, -40), p + Vector2(-14, -46), p + Vector2(0, -34),
				p + Vector2(14, -46), p + Vector2(38, -40), p + Vector2(32, 40), p + Vector2(-32, 40)]), col * mod)
			if item == "maglia":
				for yy in range(-30, 36, 10):
					c.draw_line(p + Vector2(-30, yy), p + Vector2(30, yy), Color(0, 0, 0, 0.25), 2.0)
		"cavallo":
			if view != null:
				view._horse_shape(c, p + Vector2(-6, 34), 1.2)
		"ferri":
			c.draw_arc(p, 30.0, PI * 0.85, PI * 2.15, 20, Color("9aa4b0") * mod, 12.0)
			for a: float in [PI, PI * 1.5, TAU]:
				c.draw_circle(p + Vector2.from_angle(a) * 30.0, 4.0, Color("dfe8f0"))
		"cura", "forza", "vigore":
			var col: Color = {"cura": Color("b3302c"), "forza": Color("d07a35"), "vigore": Color("3b6ea8")}[item]
			c.draw_circle(p + Vector2(0, 10), 30.0, col * mod)
			c.draw_rect(Rect2(p + Vector2(-9, -40), Vector2(18, 26)), Color("c9d2d6") * mod)
			c.draw_rect(Rect2(p + Vector2(-11, -48), Vector2(22, 9)), Color("6b4423"))
		"voce":
			c.draw_rect(Rect2(p + Vector2(-40, -26), Vector2(80, 52)), Color("e9dcb8") * mod)
			c.draw_line(p + Vector2(-2, -26), p + Vector2(-2, 26), Color("8a2a24"), 4.0)
			for yy in [-12, 0, 12]:
				c.draw_line(p + Vector2(-32, yy), p + Vector2(-10, yy), Color(Ink.INK, 0.5), 2.0)
		"dadi":
			_die(c, p + Vector2(-22, 0), 5, true)
			_die(c, p + Vector2(22, -8), 3, true)
		"stanza":   # the room key
			var brass := Color("c9a24a") * mod
			c.draw_arc(p + Vector2(-22, -10), 16.0, 0.0, TAU, 24, brass, 7.0)
			c.draw_line(p + Vector2(-6, -10), p + Vector2(38, -10), brass, 8.0)
			c.draw_line(p + Vector2(26, -10), p + Vector2(26, 6), brass, 7.0)
			c.draw_line(p + Vector2(36, -10), p + Vector2(36, 2), brass, 7.0)


## The hand on the table, right of the innkeeper: your three dice above, his below. Dice being
## thrown spin through random faces; the ones you keep are raised on a gold edge.
## A hand of dice: the table seen from above fills the screen (my gauntlets at the bottom, the
## innkeeper's hands at the top), the 3D dice roll on it (dadi_tavolo.gd); drawn over it: who is
## who, the dice I keep, the cursor, the throw button and, once all are still, the result.
func _draw_dice(c: Control, font: Font) -> void:
	var t := _table_view()
	c.draw_texture(t.get_texture(), Vector2.ZERO)
	var phase := str(_dice["phase"])
	var still := not t.busy()
	var choose := phase == "choose" and still
	var rad: float = t.radius()
	# the dice let go shine (in 3D, their runes lit from within), the kept ones stay as they are
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	if choose:
		t.light(0, (_dice["keep"] as Array).map(func(k) -> bool: return not bool(k)), 0.35 + 0.35 * pulse)
	else:
		t.light(0, [], 0.0)
	if phase == "bet":
		_draw_stakes(c, font)
	for row in 2:
		var mine := row == 0
		var faces: Array = _dice["mine"] if mine else _dice["his"]
		if faces.is_empty():
			continue
		var keep: Array = _dice.get("keep" if mine else "his_keep", [true, true, true])
		var who := tr("Tu") if mine else tr("L'oste")
		if phase == "done" and still:
			who += ": " + Lingua.say(_dice["my_hand" if mine else "his_hand"])
		var first: Vector2 = t.on_screen(row, 0)
		_text_outline(c, font, Vector2(first.x - rad - 330, first.y + 7), who, 20, Color("f3ead2"), 300, HORIZONTAL_ALIGNMENT_RIGHT)
		if not (mine and choose):
			continue
		for j in 3:
			var p: Vector2 = t.on_screen(row, j)
			if not keep[j]:   # a halo round it and a word under it
				for i in 3:
					c.draw_arc(p, rad + 2.0 + i * 6.0, 0.0, TAU, 48, Color(1.0, 0.82, 0.45, (0.75 - i * 0.22) * (0.55 + 0.45 * pulse)), 5.0)
				_text_outline(c, font, Vector2(p.x - 80, p.y + rad + 36), "Rilancia", 16, Color("f2d27a"), 160)
			if int(_dice["cur"]) == j:
				var bob := sin(_time * 6.0) * 3.0
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -rad - 24 + bob), p + Vector2(11, -rad - 24 + bob),
					p + Vector2(0, -rad - 10 + bob)]), GOLD)
	if choose:   # the throw and the rules, one under the other on the right, as words in the dark
		var free := (_dice["keep"] as Array).count(false)
		_choice(c, Vector2(1140, 340), tr("Lancia %d") % free if free > 0 else tr("Tieni tutti"),
			tr("posta %d") % int(_dice["bet"]), int(_dice["cur"]) == 3)
		_rules_button(c, font, Vector2(1140, 440), int(_dice["cur"]) == 4)
		_dice_title(c, "Scegli i dadi da rilanciare")
		_text_outline(c, font, Vector2(0, 700), "← → scegli    E / A rilancia o tieni, lancia, regole    Esc / B tieni tutti", 15, Color("f3ead2"), SCREEN.x)
	elif phase == "done" and still:
		var o := int(_dice["outcome"])
		var col := Color("f2d27a") if o > 0 else (Color("e06a50") if o < 0 else Color("f3ead2"))
		var word: String = [tr("Perdi %d") % int(_dice.get("bet", 0)), tr("Pari"), tr("Vinci %d") % int(_dice.get("bet", 0))][o + 1]
		_pool(c, Vector2(1140, 372), Vector2(130, 46))
		var tf := Ink.title_font(700)
		c.draw_string_outline(tf, Vector2(1140 - 150, 384), word, HORIZONTAL_ALIGNMENT_CENTER, 300, 32, 7, Color(0, 0, 0, 0.85))
		c.draw_string(tf, Vector2(1140 - 150, 384), word, HORIZONTAL_ALIGNMENT_CENTER, 300, 32, col)
		_dice_title(c, "")
		_text_outline(c, font, Vector2(0, 700), "E / A un'altra mano    Esc / B torna al banco", 15, Color("f3ead2"), SCREEN.x)
	_draw_bubble(c, font, true)
	c.draw_rect(Rect2(Vector2(4, 4), SCREEN - Vector2(8, 8)), GOLD.darkened(0.4), false, 6.0)
	c.draw_rect(Rect2(Vector2(12, 12), SCREEN - Vector2(24, 24)), Color("1c140e"), false, 3.0)
	var inv: Dictionary = world.me.get("inv", {})
	var gold: String = Lingua.t("Monete: %d") % int(inv.get("gold", 0))
	c.draw_string_outline(font, Vector2(0, 46), gold, HORIZONTAL_ALIGNMENT_RIGHT, SCREEN.x - 30, 20, 6, Color(0, 0, 0, 0.75))
	c.draw_string(font, Vector2(0, 46), gold, HORIZONTAL_ALIGNMENT_RIGHT, SCREEN.x - 30, 20, GOLD)
	if _rules:
		_draw_rules(c, font)


## Before a hand, on the bare table: the stakes in a row, each a painted pile of coins (bigger for
## more, assets/ui/dadi/monete_<i>.png) over its sum, on a soft dark pool; the one under the cursor
## lit in gold with the rule and the diamonds of the menus. The rules under them on the right.
func _draw_stakes(c: Control, font: Font) -> void:
	var bets: Array = WorldSim.DICE_BETS
	var gold := int(world.me.get("inv", {}).get("gold", 0))
	var cur := int(_dice["cur"])
	var w := 200.0
	var x0 := 700.0 - (bets.size() - 1) * w * 0.5   # clear of the title on the left
	var tf := Ink.title_font(700)
	for i in bets.size():
		var cx := x0 + i * w
		var on := cur == i
		var a := 1.0 if gold >= int(bets[i]) else 0.4
		var bob := sin(_time * 6.0) * 3.0 if on else 0.0
		_pool(c, Vector2(cx, 372), Vector2(92, 92))
		var tex: Texture2D = _coin_piles[i] if i < _coin_piles.size() else null
		var pile: float = [46.0, 104.0, 120.0][mini(i, 2)]   # the stack is drawn close up: smaller, so its coins match the others
		if tex != null:
			var sz := Vector2(pile, pile * tex.get_height() / tex.get_width())
			c.draw_texture_rect(tex, Rect2(Vector2(cx, 350 + bob) - Vector2(sz.x * 0.5, sz.y), sz), false, Color(1, 1, 1, a))
		var col := Color(GOLD if on else Color("f3ead2"), a)
		c.draw_string_outline(tf, Vector2(cx - 90, 398), str(bets[i]), HORIZONTAL_ALIGNMENT_CENTER, 180, 34, 7, Color(0, 0, 0, 0.85 * a))
		c.draw_string(tf, Vector2(cx - 90, 398), str(bets[i]), HORIZONTAL_ALIGNMENT_CENTER, 180, 34, col)
		_text_outline(c, font, Vector2(cx - 90, 424), "monete", 15, Color(Color("f3ead2"), 0.75 * a), 180)
		if on:
			_gold_rule(c, cx, 440.0, 54.0, true, 30.0)
	_rules_button(c, font, Vector2(1140, 372), cur == bets.size())
	_dice_title(c, "Quanto metti sul tavolo?")
	_text_outline(c, font, Vector2(0, 700), "← → scegli la posta    E / A gioca    Esc / B torna al banco", 15, Color("f3ead2"), SCREEN.x)


var _coin_piles: Array = []   # the stakes' coin piles, loaded the first time

func _load_coin_piles() -> void:
	if not _coin_piles.is_empty():
		return
	for i in 3:
		_coin_piles.append(_tex("res://assets/ui/dadi/monete_%d.png" % i))


## The game's name and what to do now, on the left between the two rows of dice (their names stand
## right over them, the innkeeper's bubble is top right).
func _dice_title(c: Control, sub: String) -> void:
	var tf := Ink.title_font(700)
	var font := ThemeDB.fallback_font
	var title := tr("Il Giudizio del Custode")
	var y := 362.0
	if not (_dice.get("mine", []) as Array).is_empty():   # halfway between the rows, wherever this table puts them
		y = (_table_view().on_screen(0, 0).y + _table_view().on_screen(1, 0).y) * 0.5 + 12.0
	_pool(c, Vector2(250, y + 8), Vector2(230, 70))
	c.draw_string_outline(tf, Vector2(40, y), title, HORIZONTAL_ALIGNMENT_CENTER, 420, 26, 7, Color(0, 0, 0, 0.85))
	c.draw_string(tf, Vector2(40, y), title, HORIZONTAL_ALIGNMENT_CENTER, 420, 26, Color("f3ead2"))
	_gold_rule(c, 250.0, y + 16, 150.0, false)
	if not sub.is_empty():
		c.draw_string_outline(font, Vector2(40, y + 44), tr(sub), HORIZONTAL_ALIGNMENT_CENTER, 420, 18, 6, Color(0, 0, 0, 0.85))
		c.draw_string(font, Vector2(40, y + 44), tr(sub), HORIZONTAL_ALIGNMENT_CENTER, 420, 18, Color(GOLD, 0.9))


## A soft dark pool behind words on the table (as behind the title screen's entries).
func _pool(c: Control, at: Vector2, half: Vector2) -> void:
	for i in 6:
		var k := 1.0 - i / 6.0
		var e := Vector2(half.x + 30.0 * k, half.y + 16.0 * k)
		c.draw_set_transform(at, 0.0, e / e.y)
		c.draw_circle(Vector2.ZERO, e.y, Color(0, 0, 0, 0.11))
	c.draw_set_transform(Vector2.ZERO)


## The menus' gold rule: fading out both ways from x; diamonds at its ends (`gap` beyond them) or
## one in the middle.
func _gold_rule(c: Control, x: float, y: float, half: float, ends: bool, gap := 0.0) -> void:
	for i in 12:
		var k := float(i) / 12.0
		c.draw_line(Vector2(x - half * (1.0 - k), y), Vector2(x + half * (1.0 - k), y), Color(GOLD, 0.09), 1.5)
	var pts: Array = [Vector2(x - half - gap, y - 22.0), Vector2(x + half + gap, y - 22.0)] if ends else [Vector2(x, y)]
	for d: Vector2 in pts:
		c.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(4, 0), d + Vector2(0, 5), d + Vector2(-4, 0)]), GOLD)


## A choice on the table: its word in the title font over a dark pool, a line under it; gold with
## the rule and diamonds while the cursor is on it.
func _choice(c: Control, at: Vector2, word: String, sub: String, on: bool) -> void:
	var tf := Ink.title_font(700)
	var font := ThemeDB.fallback_font
	_pool(c, at, Vector2(110, 40))
	var bob := sin(_time * 6.0) * 2.0 if on else 0.0
	c.draw_string_outline(tf, Vector2(at.x - 150, at.y + 6 + bob), word, HORIZONTAL_ALIGNMENT_CENTER, 300, 24, 7, Color(0, 0, 0, 0.85))
	c.draw_string(tf, Vector2(at.x - 150, at.y + 6 + bob), word, HORIZONTAL_ALIGNMENT_CENTER, 300, 24, GOLD if on else Color("f3ead2"))
	if not sub.is_empty():
		_text_outline(c, font, Vector2(at.x - 150, at.y + 30), sub, 15, Color(Color("f3ead2"), 0.75), 300)
	if on:
		var w := tf.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_gold_rule(c, at.x, at.y + (42.0 if not sub.is_empty() else 18.0), w * 0.5 + 14.0, true, 6.0)


## The rules, from the table: the Keeper's tile with a question mark and the word, like a choice.
func _rules_button(c: Control, _font: Font, at: Vector2, on: bool) -> void:
	_choice(c, at + Vector2(18, 0), tr("Regole"), "", on)
	var tile := Rect2(at + Vector2(-78, -22 + (sin(_time * 6.0) * 2.0 if on else 0.0)), Vector2(40, 40))
	_tile(c, WorldSim.KEEPER, tile, Color(1, 1, 1, 1.0 if on else 0.8))
	_text_outline(c, ThemeDB.fallback_font, tile.position + Vector2(0, tile.size.y * 0.72), "?", 20, GOLD, tile.size.x)


## The rules on a dark sheet with the menus' thin gold lines: the hands from the strongest down, each
## with an example, then what the Keeper and Death do and the order of the Seals for ties.
func _draw_rules(c: Control, font: Font) -> void:
	const E := 0
	const V := 1
	const M := 2
	const D := 3
	const K := 4
	const X := 5
	const TEXT := Color("e6d8bb")
	const HEAD := Color("f2d27a")
	var tf := Ink.title_font(700)
	c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, 0.6))
	var sheet := Rect2(90, 28, 1100, 664)
	c.draw_rect(sheet, Color(0.03, 0.025, 0.025, 0.94))
	c.draw_rect(sheet, Color(GOLD, 0.38), false, 1.0)
	c.draw_rect(sheet.grow(-7), Color(GOLD, 0.14), false, 1.0)
	c.draw_string(tf, Vector2(sheet.position.x, 76), Lingua.t("Il Giudizio del Custode"), HORIZONTAL_ALIGNMENT_CENTER, sheet.size.x, 30, Color("efe1c2"))
	_gold_rule(c, 640.0, 92.0, 200.0, false)
	c.draw_string(font, Vector2(sheet.position.x, 118), Lingua.t("Tre dadi a testa. Tieni quelli che vuoi e rilancia gli altri una volta sola. Vince la mano più forte; a parità riprendi la posta."),
		HORIZONTAL_ALIGNMENT_CENTER, sheet.size.x, 15, Color(TEXT, 0.8))
	var hands := [
		[[K, K, K], "Giudizio Supremo", "Tre Custodi: batte qualunque altra mano."],
		[[D, D, K], "Tris", "Tre Sigilli uguali. Uno o due Custodi possono completarlo."],
		[[M, M, X], "Coppia", "Due Sigilli uguali, oppure un Sigillo e un Custode. Con una sola Morte si vince ancora."],
		[[D, V, E], "Mano comune", "Niente coppie: conta il dado più forte, poi il secondo."],
		[[X, X, M], "Maledizione", "Due o tre Morti: perdi contro qualunque mano. Due Maledizioni fanno pari."],
	]
	for i in hands.size():
		var h: Array = hands[i]
		var y := 134.0 + i * 62.0
		c.draw_string(tf, Vector2(118, y + 34), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, 30, 18, Color(GOLD, 0.6))
		for j in 3:
			_tile(c, int(h[0][j]), Rect2(150 + j * 58, y, 52, 52))
		c.draw_string(tf, Vector2(345, y + 22), Lingua.t(str(h[1])), HORIZONTAL_ALIGNMENT_LEFT, 400, 19, HEAD if i < 4 else Color("e0806a"))
		c.draw_string(font, Vector2(345, y + 44), Lingua.t(str(h[2])), HORIZONTAL_ALIGNMENT_LEFT, 820, 15, TEXT)
	c.draw_line(Vector2(130, 456), Vector2(1150, 456), Color(GOLD, 0.25), 1.0)
	var notes := [
		[K, Vector2(130, 472), "Il Custode", ["Il jolly: vale come qualunque Sigillo", "per fare coppia o tris. Mai come Morte."]],
		[X, Vector2(650, 472), "La Morte", ["Una sola non ti fa perdere; due o tre", "sono la Maledizione. Se puoi, rilanciala."]],
	]
	for n: Array in notes:
		var at: Vector2 = n[1]
		_tile(c, int(n[0]), Rect2(at, Vector2(60, 60)))
		c.draw_string(tf, at + Vector2(78, 20), Lingua.t(str(n[2])), HORIZONTAL_ALIGNMENT_LEFT, 400, 18, HEAD)
		for l in 2:
			c.draw_string(font, at + Vector2(78, 42 + l * 19), Lingua.t(str(n[3][l])), HORIZONTAL_ALIGNMENT_LEFT, 420, 15, TEXT)
	c.draw_string(font, Vector2(130, 590), Lingua.t("A parità di combinazione vince il Sigillo più forte:"), HORIZONTAL_ALIGNMENT_LEFT, 420, 16, TEXT)
	var order := [D, M, V, E]
	for i in order.size():
		var x := 560.0 + i * 150.0
		_tile(c, order[i], Rect2(x, 562, 46, 46))
		c.draw_string(font, Vector2(x + 52, 592), Lingua.t(WorldSim.DICE_FACES[order[i]]), HORIZONTAL_ALIGNMENT_LEFT, 76, 14, TEXT)
		if i < order.size() - 1:
			c.draw_string(tf, Vector2(x + 124, 593), "›", HORIZONTAL_ALIGNMENT_LEFT, 20, 22, Color(GOLD, 0.7))
	c.draw_string(font, Vector2(sheet.position.x, 656), Lingua.t("L'oste gioca con le stesse regole e la stessa fortuna.        E / Esc chiudi"),
		HORIZONTAL_ALIGNMENT_CENTER, sheet.size.x, 15, Color(TEXT, 0.6))


func _tile(c: Control, v: int, r: Rect2, mod := Color.WHITE) -> void:
	var t: Texture2D = _faces_dice[v] if v < _faces_dice.size() else null
	if t != null:
		c.draw_texture_rect(t, r, false, mod)
	else:
		c.draw_rect(r, Color("e8dcc0"))
		c.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, r.size.y * 0.6), Lingua.t(WorldSim.DICE_FACES[v]).left(3),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Ink.INK)


func _die(c: Control, p: Vector2, v: int, mine: bool) -> void:
	var r := Rect2(p - Vector2(26, 26), Vector2(52, 52))
	c.draw_rect(r, Color("efe6d2") if mine else Color("d8c8a8"))
	c.draw_rect(r, Ink.INK, false, 2.0)
	var pips := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, -1], [-1, 1], [1, 1]],
		5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]], 6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]]}
	for q: Array in pips[clampi(v, 1, 6)]:
		c.draw_circle(p + Vector2(q[0], q[1]) * 13.0, 5.0, Ink.INK)


## What the innkeeper says when a hand is over: a line picked at random, never the same twice in a row.
## A Supreme Judgement or a Curse in the knight's hand gets its own words.
const DICE_VOICE := "res://assets/audio/citta/voci/%s/oste_dadi_%s_%d.ogg"
const DICE_VOICE_KIND := {"WIN": "vinci", "LOSE": "perdi", "DRAW": "pari", "MY_SUPREME": "supremo",
		"MY_CURSE": "maledizione"}
const DICE_SAY := {
	"WIN": [
		"Tieni, tieni. Ma non ci prendere gusto, cavaliere.",
		"Il Custode stasera guarda dalla tua parte. Domani chissà.",
		"Bah. I dadi sono di pietra, non hanno memoria. Io sì.",
		"Prendi le monete prima che cambi idea.",
		"Bella mano. Quasi sospetto che tu li abbia benedetti.",
		"Mia moglie non deve saperlo. Nemmeno una parola.",
		"Vinci tu. Ma la birra la paghi lo stesso.",
		"Hai la fortuna di chi non ha niente da perdere. Per ora.",
	],
	"LOSE": [
		"Le tue monete sono in buone mani, cavaliere: le mie.",
		"Il Custode non perdona, e nemmeno io.",
		"Non te la prendere. Anche i re perdono, a questo tavolo.",
		"Grazie per l'offerta alla locanda.",
		"La Morte gioca sempre con l'oste, lo sanno tutti.",
		"Un'altra? Il tavolo ha ancora fame.",
		"Con quella mano avresti perso anche contro un ubriaco.",
		"Ah, questo suono di monete. Il più dolce della serata.",
	],
	"DRAW": [
		"Pari. Il Custode non ha voglia di scegliere, stanotte.",
		"Nessuno vince, nessuno piange. Riprenditi la posta.",
		"Pari. Ancora una, e stavolta decide la pietra.",
		"Le stesse carte del destino, si direbbe. Di nuovo?",
	],
	"MY_SUPREME": [
		"Tre Custodi?! Fammi vedere quei dadi... no, sono i miei. Maledizione.",
		"Il Giudizio Supremo! Non lo vedevo da quando mio padre teneva il banco.",
	],
	"MY_CURSE": [
		"Due Morti sul tavolo. Brutto segno, cavaliere: stanotte dormi con la spada vicina.",
		"La Maledizione. Lascia stare i dadi e vai a pregare.",
	],
}


## The merchant's speech balloon: the painted parchment (assets/ui/fumetto.png, tools/gen_images.py
## "fumetto"), its tail towards the merchant on the left; the text goes on its body.
const BUBBLE_AT := Vector2(596, 36)
const BUBBLE_W := 650.0
const BUBBLE_UP_AT := Vector2(596, 22)           # at the dice table, under the innkeeper's hands
const BUBBLE_BODY := Rect2(10, 12, 1515, 388)   # the body (no tail) in the picture's 1535 x 512 pixels
const BUBBLE_PAD := Vector2(74, 44)              # text margin inside the body, picture pixels
var _bubble_tex: Texture2D = null


## `up`: at the dice table the innkeeper is above, so the bubble is drawn upside down, its tail
## pointing up at him (the text stays upright, in the body).
func _draw_bubble(c: Control, font: Font, up := false) -> void:
	if _bubble_tex == null and ResFile.exists("res://assets/ui/fumetto.png"):
		var img := ResFile.image("res://assets/ui/fumetto.png")
		var src_w := img.get_width()
		img.resize(int(BUBBLE_W * 1.5), int(img.get_height() * BUBBLE_W * 1.5 / src_w), Image.INTERPOLATE_LANCZOS)
		_bubble_tex = ImageTexture.create_from_image(img)
		_bubble_tex.set_meta("src_w", src_w)
	if _bubble_tex == null:   # no painting: the old plain box
		var br := Rect2(620, 60, 600, 120)
		c.draw_colored_polygon(PackedVector2Array([br.position + Vector2(40, br.size.y - 2), br.position + Vector2(90, br.size.y - 2),
			br.position + Vector2(-30, br.size.y + 50)]), Color("f3ead2"))
		c.draw_rect(br, Color("f3ead2"))
		c.draw_rect(br, Ink.INK, false, 3.0)
		c.draw_multiline_string(font, br.position + Vector2(18, 34), tr(_bubble), HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 36, 19, 4, Ink.INK)
		return
	var k := BUBBLE_W / float(_bubble_tex.get_meta("src_w"))
	var size := Vector2(BUBBLE_W, _bubble_tex.get_height() * BUBBLE_W / _bubble_tex.get_width())
	var at := BUBBLE_AT
	var body := BUBBLE_BODY
	if up:
		at = BUBBLE_UP_AT
		c.draw_set_transform(at + Vector2(0, size.y), 0.0, Vector2(1, -1))
		c.draw_texture_rect(_bubble_tex, Rect2(Vector2.ZERO, size), false)
		c.draw_set_transform(Vector2.ZERO)
		var src_h := size.y / k
		body = Rect2(body.position.x, src_h - body.end.y, body.size.x, body.size.y)
	else:
		c.draw_texture_rect(_bubble_tex, Rect2(at, size), false)
	var text := Rect2(at + (body.position + BUBBLE_PAD) * k, (body.size - BUBBLE_PAD * 2.0) * k)
	var fs := 20
	# Long lines (the innkeeper's lore) step down until they fit the parchment.
	while fs > 14 and font.get_multiline_string_size(tr(_bubble), HORIZONTAL_ALIGNMENT_LEFT, text.size.x, fs).y > text.size.y:
		fs -= 1
	var tall := font.get_multiline_string_size(tr(_bubble), HORIZONTAL_ALIGNMENT_LEFT, text.size.x, fs).y
	var top := text.position.y + maxf(0.0, (text.size.y - tall) * 0.5)   # a short line sits in the middle
	c.draw_multiline_string(font, Vector2(text.position.x, top + font.get_ascent(fs)), tr(_bubble), HORIZONTAL_ALIGNMENT_CENTER, text.size.x, fs, -1,
		Color("3a2a1c"))


func _text_outline(c: Control, font: Font, p: Vector2, t: String, size: int, col: Color, width: float,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	c.draw_string_outline(font, p, Lingua.t(t), align, width, size, 6, Color(0, 0, 0, 0.75))
	c.draw_string(font, p, Lingua.t(t), align, width, size, col)


func _greet_voice(path: String, after := GREET_AFTER) -> void:
	if _voice != null and is_instance_valid(_voice):
		_voice.queue_free()
	if not ResourceLoader.exists(path):
		return
	var shop := merchant
	get_tree().create_timer(after).timeout.connect(func() -> void:
		if is_inside_tree() and mode == "shop" and merchant == shop:
			_voice = UiSound.play(self, path, 0.0))
