extends Node2D
const Ink = preload("res://scripts/ink.gd")
const ResFile = preload("res://scripts/res_file.gd")
## Knight drawn with frame-by-frame sprites (made from video clips by tools/video_to_sprites.py).
## Same interface as knight_view.gd, so game.gd can use either one.
##
## Animations live in assets/characters/knight_sprites/<name>/ (000.png..., anim.json).
## Names the view looks for: guardia, camminata, fendente, rovescio, affondo, pesante,
## spallata, parata, colpito, schivata, ferito (kneeling, loops from "loop_from"), esecuzione.
## Any that is missing falls back to the closest one available, so the game works while the
## set is being produced. Attack timing follows the server: the wind-up plays the frames before
## the "hit" frame, the active window shows the hit frame, recovery plays the rest.
## Gore (beheading, falls) is done here and in effects.gd, not in the clips.

const Lingua = preload("res://scripts/lingua.gd")
const FighterSim = preload("res://scripts/fighter_sim.gd")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const FlyingHead = preload("res://scripts/flying_head.gd")
const Monsters = preload("res://scripts/monsters.gd")
const MonsterVoice = preload("res://scripts/monster_voice.gd")
const BurningBody = preload("res://scripts/burning_body.gd")

const PALETTE := [Color("3b6ea8"), Color("b8443f"), Color("4f8a4b"), Color("7b5ea7"), Color("3d3a36"), Color("efebe2")]   # 4 = monsters (placeholder), 5 = the Castellano's white knight
const WHITE_KNIGHT := 5
const SPRITE_DIR := "res://assets/characters/knight_sprites/"   # the knight with the two-handed sword
const WorldSim = preload("res://scripts/world_sim.gd")
var weapon_name: String = ""     # set_weapon: which one-handed set (game.gd names the mace's bash)
const KNIGHT_ROOT := "res://assets/characters/knight_"
## A one-handed weapon with its shield: its own clips, the two-handed set fills the ones not made yet.
const WEAPON_DIRS := {"spada": "res://assets/characters/knight_spada/",
	"ascia": "res://assets/characters/knight_ascia/", "mazza": "res://assets/characters/knight_mazza/"}
## Those sets' armour drawn as the two-handed set's (knight_tint.gdshader set_grade): measured on
## their guard and walk, mid-tones ~30% brighter and colour stronger than knight_sprites (here both measured back within ~3%).
const SET_GRADE := Vector3(0.96, 1.15, 0.75)
const KNIGHT_PX := 240.0
const CHEST_X := {"knight_sprites": -0.10, "knight_spada": 0.27, "knight_ascia": 0.27, "knight_mazza": 0.27}
const PLACEHOLDER_DARK := 0.32     # brightness of the knight standing in for a monster without art
const CONTACT_PX := 17.0           # the shadow starts this far up behind the feet: seen at 3/4 the
                                    # far foot stands higher, and must not float over its shadow
const RIM_PX := 8.0                 # width of the scene's rim light, in stored-frame pixels
const GROUND_BAND := 0.18          # finisher films: how high above the feet their ground lies (share of the figure)
const STORED_PX := 300.0           # knight height in the stored frames (video_to_sprites.HEIGHT_PX)
const TINT_SHADER := preload("res://scripts/knight_tint.gdshader")
## How much the characters are painted over in the arena (knight_tint.gdshader "paint").
const PAINT := 1.0
const SceneLight = preload("res://scripts/scene_light.gd")
const HEAD_FRACTION := 0.22        # fallback: top part of a kneeling figure that is the helm and plume
const EXEC_FALL_DELAY := 0.45      # a beheaded body stays kneeling a moment before toppling
const BLOCK_RAISE_TIME := 0.12      # sword up into the guard
const BLEED_SKIP := 1.0 / 12.0      # bled out: seconds of the clip's opening sway skipped (he already knelt 3 s)
const BLEED_SPEED := 1.5            # bled out: the collapse plays faster than the clip
# The knight's clips for towns and the map (world_view.gd, village.gd, theatre.gd load them
# themselves): a fight never shows them, so they are not decoded for it.
const MAP_CLIPS := ["camminata_citta", "fermo_citta", "camminata_fronte", "camminata_schiena", "sguaina"]
const LAZY_CLIPS := ["esecuzione", "esecuzione_1mano", "esecuzione_b", "esecuzione_b_1mano",
	"esecuzione_c", "esecuzione_c_1mano", "distanza"]  # a monster's clips decoded only when about to show
	# (prefetch_finish); "distanza": its blow from afar (monsters.gd "ranged"), decoded as its fight starts
## A knight finishing a knight: one film with both of them, the executor's set has one per kind of victim
## (FILM + "1mano": a one-handed set, FILM + "robusto": the two-handed sword); decoded only when about to show.
const FILM := "esecuzione_cavaliere_"
## Burning in the dragon's fire, his own film (Kling, docs/prompt/mostri/drago/clip.prompt.md): from his
## knees to lying face down, in flames. The two-handed set has its own; the one-handed sets share
## knight_spada's, unarmed (set_weapon); a set with neither is put together from its clips (burn).
## Decoded only when he kneels before the dragon (prefetch_burn).
const BURN_CLIP := "bruciato"
## Held by the horned one's roots (FighterSim.ROOTED): they come up and bind him, then he strains in
## them (loop_from). Decoded as a fight with a monster that roots starts (prefetch_roots).
const ROOT_CLIP := "radici"
## Haunted by the fallen knight's spectres (FighterSim.HAUNTED): he flails at them, the spectres in the
## film with him (art_src/knight/robusto/spettri.mp4), looping. The two-handed set only: the others
## flail with their own cuts, the spectres drawn round them (scripts/arena_spirits.gd). Decoded as a
## fight with a monster that has a ranged blow starts (prefetch_roots).
const HAUNT_CLIP := "spettri"
const HAUNT_FROM := 9   # its first and last frames he stands in guard: he flails from here to there,
                        # (each set's anim.json "flail_from", "flail_to"), twice over the spectres' hold
const HAUNT_ROUNDS := 2
const UPLOADS_PER_FRAME := 6       # finisher textures made per frame while the knight kneels
const CROP_PAD := 8                 # transparent margin kept round a cropped frame (filtering, mipmaps, rim)
const KNEEL_INTRO_TIME := 0.7      # the drop to the knees is played this fast, then the sway loops

var display_name: String = ""
var is_local: bool = false
var facing: int = 1
var state: int = FighterSim.State.IDLE
var anim_t: float = 0.0
var hp: float = FighterSim.MAX_HP
var color_index: int = -1
var attack: String = ""

## Loaded animation sets, by folder: name -> {"meta", "frames": Array[Texture2D], "rects": Array[Rect2i],
## "crops": Array[Vector2i]}. A frame's texture is only the part with the figure in it (plus a
## transparent margin, CROP_PAD): "crops" is where that part sits in the stored frame. Rects, anchors
## and every film position stay in stored-frame pixels.
static var _sets: Dictionary = {}
static var _jobs: Dictionary = {}   # sets being decoded (preload_monster): folder -> job
var _set_dir: String = SPRITE_DIR   # the set this view draws
var _film_on := false               # a knight: his "esecuzione" is his film with the knight he finishes (use_film_for)
var _own_finish: Dictionary = {}    # and his own blow, for anyone else
var _exec_back := 0.0               # a knight: how long he steps to his film's distance first (the server's)
var thrown := false                  # a knight: blown back by the dragon's wings (his clip "sbalzato")
const HAUNT_SWING := 0.5              # haunted: one flailing swing at the spectres this long
const SLIP_FROM := 12                 # slipped in the mud: "sbalzato" from where he comes down
var _anims: Dictionary = {}        # the set this view draws (the knight's, or a monster's)
var monster: String = ""           # monster type, "" for a knight
var _height_px: float = KNIGHT_PX
var _stored_px: float = STORED_PX  # figure height in this set's frames (anim.json "px", big monsters 480)
var _light: float = 1.0            # brightness boost for dark monster art
var _lift: float = 1.0             # shadow lift (gamma) for dark monster art
## Two of the same monster in one arena are not clones (set_monster's variant): the second and third
## get a shift of hue, a little more or less light and a slightly different size. [hue (radians),
## gain, size]; the first is as painted.
const VARIANTS := [[0.0, 1.0, 1.0], [0.38, 0.86, 1.07], [-0.32, 1.1, 0.94]]
var _variant: Array = VARIANTS[0]
var _finish_n := 0                # which finisher the server picked (FighterSim.finish)
var _one_hand := false             # the knight it finishes holds a one-handed set (use_finish_for)
var _rage := 0.0                   # 0..1, the red glow of a raging monster (_show_rage)
var _aura: Node2D
var shaking := false               # the Witness's lightning is on him (game.gd, ArenaZap.shaking)
var _charred := 0.0                 # ...how far it has charred him (0..1)
const CHARRED := Color(0.55, 0.45, 0.38)   # charred through: his colours this dark
const CHAR_SMOKE := Color(0.62, 0.62, 0.6)   # ...grey smoke rising off him
const CHAR_IN := 1.1                # charring this much a second under the lightning
const CHAR_OUT := 0.25              # ...and coming back this much a second after
var _wisps: Array = []              # the Witness's rage: spectral smoke off it, {p, v, r, life, age} global
const WISP := Color(0.03, 0.02, 0.05)
var _stone := 0.0                   # 0..1, how far up the guardian's stone has climbed him (PETRIFIED)
var _gone := 0.0                    # the Witness gone into smoke (0 seen, 1 gone)
const POOL_FADE_FROM := 0.55         # the slime melting: it fades out over the last of its melt-down
var _rise_t := 0.0                  # ...and coming up out of a puddle: time left (rise_from_pool)
const STEP_BACK := 0.18             # ...and back out of it this fast
var _root_free := -1.0             # seconds since the roots let him go (they sink back), -1 when none
var _ghost := Vector2.ONE          # see-through ghost: opacity at the top and at the bottom
var _scene_light: Dictionary = SceneLight.NEUTRAL   # the arena's light (set_light)
var _shadow: Sprite2D               # the silhouette cast on the ground
var _slow: float = 1.0             # monster attack tempo (scripts/monsters.gd "slow")
var _shift: float = 0.0            # monster sprite drawn back by this, body on the position

var _flip: Node2D
var _sprite: Sprite2D
var _overlay: Node2D
var _flash: float = 0.0
var _time: float = 0.0
## Charging a heavy blow (_show_charge): an ember aura on its edges and behind it, embers drawn in
## towards the chest, a flash as the blow comes ready; then a puff of dust as the blow comes down.
var _charge := 0.0                  # the glow shown, 0..1
var _charge_kick := 0.0             # the flash as the heavy blow comes ready
var _charge_ready := false
var _tremble := 0.0                 # sideways, near CHARGE_MAX
var _ready_ring := -1.0             # seconds since that flash: a ring of light opens out (-1: none)
var _embers: Array = []             # {from (offset from the chest), life, age, spin}, global px
var _dust: Array = []               # {p, v, r, life, age}, global
var _fx_back: Node2D                # behind the figure, added light: the aura's haze
var _fx_front: Node2D               # in front: the embers, the ring
var _dust_node: Node2D              # in front: the dust
const EMBER := Color(1.0, 0.55, 0.18)
var _walk_phase: float = 0.0       # ground walked, in stored-frame pixels (negative: backwards)
var _last_pos: Vector2 = Vector2.INF
var _speed: float = 0.0
var _anim: Dictionary = {}
var _idx: int = 0
var _headless: bool = false
var _frozen: bool = false          # holding the frame shown at the moment of the beheading
var _down_t: float = 0.0           # time on the knees; keeps running into the execution
var _finish_t := -1.0              # a monster's finisher clip, which outlasts the execution
var eaten := false                 # in the monster's finisher film instead (devour.gd)
var _burn_t := -1.0                # burning in the dragon's finisher (burn), seconds so far
var fire_victim: Node2D = null     # a fire breather: the knight its finisher burns (its jet aims at him)
var _burning: Node2D = null        # burning_body.gd while he burns
var _burn_film := false            # burning in his own clip (BURN_CLIP), not put together
var _crush_t := -1.0               # flattened under the dragon's foot (crush), seconds so far
var _corpse: Sprite2D = null       # what is left of him then
var _voice: MonsterVoice = null    # a monster's or the knight's sounds (none without a screen: server, tests)
var _celebrating := false          # round won: play "vittoria" while standing still
var _celebrate_t: float = 0.0


static func available() -> bool:
	return not _load_set(SPRITE_DIR, {}).is_empty()


## Draw the knight with this weapon (world_sim.gd WEAPONS). Call before adding to the tree.
func set_weapon(weapon: String) -> void:
	weapon_name = weapon
	# The film follows the server's timing, which a heavier weapon stretches (WorldSim.WEAPONS "slow").
	_slow = float(WorldSim.WEAPONS.get(weapon, {}).get("slow", 1.0))
	var dir: String = WEAPON_DIRS.get(weapon, "")
	if dir.is_empty() or not ResFile.exists(dir + "guardia/anim.json"):
		return
	_set_dir = dir
	_anims = _load_set(SPRITE_DIR, {}).duplicate()
	var own := _load_set(dir, {})
	_anims.merge(own, true)
	for k: String in _anims.keys():   # the two-handed sword's films are not this set's
		if k.begins_with(FILM) and not own.has(k):
			_anims.erase(k)
	# The two-handed sword's headless collapse must not stand in for a set that falls on its own:
	# without one the beheaded body stays on its knees.
	if own.has("crollo") and not own.has("crollo_decapitato"):
		_anims.erase("crollo_decapitato")
	# Burning (BURN_CLIP): the one-handed sets share one film, unarmed (knight_spada's), never the
	# two-handed sword's.
	# So are the roots (ROOT_CLIP): with his shield, as in knight_spada's.
	for clip: String in [BURN_CLIP, ROOT_CLIP, HAUNT_CLIP]:
		if own.has(clip):
			continue
		_anims.erase(clip)
		var shared: String = WEAPON_DIRS["spada"] + clip + "/"
		if ResFile.exists(shared + "anim.json"):
			_anims[clip] = {"meta": JSON.parse_string(FileAccess.get_file_as_string(shared + "anim.json")),
				"frames": [] as Array[Texture2D], "rects": [] as Array[Rect2i], "crops": [] as Array[Vector2i],
				"lazy": clip, "dir": WEAPON_DIRS["spada"], "grade": true}


## Draw a monster (scripts/monsters.gd) instead of a knight. Call before adding to the tree.
func set_monster(kind: String, variant := 0) -> void:
	monster = kind
	_variant = VARIANTS[posmod(variant, VARIANTS.size())]
	_set_dir = Monsters.ART_DIR + kind + "/"
	_forget_unused(_set_dir)
	_height_px = float(Monsters.info(kind).get("height", KNIGHT_PX))
	_anims = _load_set(_set_dir, Monsters.CLIP_FOR, _height_px)
	var exec_clip := str(Monsters.info(kind).get("exec_clip", ""))
	if not exec_clip.is_empty() and _anims.has(exec_clip):
		_anims = _anims.duplicate()   # the set is shared with every view of this monster
		_anims["esecuzione"] = _anims[exec_clip]
	if Monsters.info(kind).has("gust") and _anims.has("ali"):
		_anims = _anims.duplicate()
		_anims["spallata"] = _anims["ali"]   # its shove is a beat of its wings
	_light = float(Monsters.info(kind).get("light", 1.0))
	_lift = float(Monsters.info(kind).get("lift", 1.0))
	var g: Array = Monsters.info(kind).get("ghost", [1.0, 1.0])
	_ghost = Vector2(g[0], g[1])
	_slow = float(Monsters.info(kind).get("slow", 1.0))
	_shift = float(Monsters.info(kind).get("shift", 0.0))
	if _anims.has("guardia"):
		_stored_px = float(_anims["guardia"]["meta"].get("px", STORED_PX))
	if DisplayServer.get_name() != "headless":
		_voice = MonsterVoice.new()
		_voice.setup(kind)
		_voice.finisher_only = not _voice.has("colpito")   # without a full bank: heard only on its finisher
		_voice.slow = _slow
		add_child(_voice)


## The slime comes up out of a puddle (the "pool_rise" event): its heap of mud gathers up first.
func rise_from_pool() -> void:
	_rise_t = FighterSim.POOL_RISE


func has_sound(name: String) -> bool:
	return _voice != null and _voice.has(name)


## A sound that lands, from an arena event (game.gd): see monster_voice.gd for the names.
func sound(name: String) -> void:
	if _voice != null:
		_voice.hear(name)


## Loads every animation folder under `base_dir` once. `aliases` maps a knight animation
## name to the clip that stands in for it when the set has no clip of that name.
static func _load_set(base_dir: String, aliases: Dictionary, draw_px := KNIGHT_PX) -> Dictionary:
	if _sets.has(base_dir):
		return _sets[base_dir]
	if not _jobs.has(base_dir):
		_start_load(base_dir, draw_px)
	var t0 := Time.get_ticks_msec()
	var anims := _finish_job(base_dir)
	_sets[base_dir] = anims
	if base_dir in WEAPON_DIRS.values():
		for a: Dictionary in anims.values():
			a["grade"] = true
	for k: String in aliases:
		if not anims.has(k) and anims.has(aliases[k]):
			anims[k] = anims[aliases[k]]
	if DisplayServer.get_name() != "headless":
		print("[fotogrammi] %s pronti in %d ms" % [base_dir.trim_suffix("/").get_file(), Time.get_ticks_msec() - t0])
	return anims


## Waits for a decoding job and makes its textures (main thread): clip name -> its entry. A clip
## left for later (LAZY_CLIPS) comes back with its meta only and "lazy": its folder.
static func _finish_job(key: String) -> Dictionary:
	var job: Dictionary = _jobs[key]
	_jobs.erase(key)
	if int(job["task"]) >= 0:
		WorkerThreadPool.wait_for_group_task_completion(int(job["task"]))   # at once if preloaded
	var out := {}
	var used: Array[Rect2i] = job["used"]
	var at: Array[Vector2i] = job["at"]
	var images: Array[Image] = job["images"]
	for c: Array in job["clips"]:
		var frames: Array[Texture2D] = []
		var rects: Array[Rect2i] = []
		var crops: Array[Vector2i] = []
		var entry := {"meta": c[1], "frames": frames, "rects": rects, "crops": crops}
		if int(c[2]) < 0:
			entry["lazy"] = c[3]
		else:
			for i in int(c[1]["frames"]):
				var k := int(c[2]) + i
				rects.append(used[k])
				crops.append(at[k])
				var made: Array = job.get("tex", [])   # some already sent ahead (prefetch_finish)
				frames.append(made[k] if k < made.size() else ImageTexture.create_from_image(images[k]))
		out[c[0]] = entry
	return out


## Starts decoding a set's PNGs on every core (a big monster: ~1.5 s on one, the fight froze on
## it); _finish_job waits for it and makes the textures. `draw_px`: how tall the figure is drawn
## (at the 1280x720 view), to know whether it ever needs mipmaps. `only`: a single clip folder
## (a lazy clip being fetched). A monster's finisher is left out (LAZY_CLIPS): it is the biggest
## clip and most fights never show it.
static func _start_load(base_dir: String, draw_px: float, urgent := true, only := "") -> void:
	var key := base_dir + only
	var job := {"task": -1, "clips": [], "images": [] as Array[Image], "used": [] as Array[Rect2i],
			"at": [] as Array[Vector2i]}
	_jobs[key] = job
	var dir := DirAccess.open(base_dir)
	if dir == null:
		return
	var clips: Array = job["clips"]   # [name, meta, first index in paths (-1: lazy), folder]
	var paths := PackedStringArray()
	var stored := STORED_PX
	for name: String in ([only] if not only.is_empty() else Array(dir.get_directories())):
		if name.begins_with("_"):
			continue   # scratch / test exports
		if only.is_empty() and name in MAP_CLIPS:
			continue
		var base := base_dir + name + "/"
		if not ResFile.exists(base + "anim.json"):
			continue
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + "anim.json"))
		if name == "guardia":
			stored = float(meta.get("px", STORED_PX))
		if only.is_empty() and (name.begins_with(FILM) or name == BURN_CLIP or name == ROOT_CLIP or name == HAUNT_CLIP or not base_dir.begins_with(KNIGHT_ROOT) and name in LAZY_CLIPS):
			clips.append([name, meta, -1, name])
			continue
		clips.append([name, meta, paths.size(), name])
		for i in int(meta["frames"]):
			paths.append(base + "%03d.png" % i)
	# Mipmaps (a third more memory) are only read when a figure is drawn at less than half its
	# stored size (knight_tint.gdshader, picture()); at the smallest, far back, none is.
	var mips := draw_px / stored * ArenaSim.depth_scale(0.0) < 0.5
	var images: Array[Image] = job["images"]
	images.resize(paths.size())
	var used: Array[Rect2i] = job["used"]
	used.resize(paths.size())
	var at: Array[Vector2i] = job["at"]
	at.resize(paths.size())
	# The empty part of a frame is cut away (40% of the memory, nothing of the picture lost).
	var decode := func(i: int) -> void:
		var img := ResFile.image(paths[i])
		var r := img.get_used_rect()
		used[i] = r
		var p0 := Vector2i(maxi(0, (r.position.x - CROP_PAD) / CROP_PAD * CROP_PAD),
				maxi(0, (r.position.y - CROP_PAD) / CROP_PAD * CROP_PAD))   # on the mipmap grid
		var p1 := Vector2i(mini(img.get_width(), r.end.x + CROP_PAD), mini(img.get_height(), r.end.y + CROP_PAD))
		if r.size.x > 0 and r.size.y > 0:
			img = img.get_region(Rect2i(p0, p1 - p0))
			at[i] = p0
		if mips:
			img.generate_mipmaps()
		images[i] = img
	if paths.size() > 0:
		job["task"] = WorkerThreadPool.add_group_task(decode, paths.size(), -1, urgent, "frames " + key)


## Waits for every set of frames still being decoded in the background (main.gd, as the game closes).
static func drain() -> void:
	for d: String in _jobs.keys():
		var t := int(_jobs[d].get("task", -1))
		if t >= 0:
			WorkerThreadPool.wait_for_group_task_completion(t)
	_jobs.clear()


## Near a lair: start decoding its monster in the background, so the fight starts without a stall.
static func preload_monster(kind: String) -> void:
	var d := Monsters.ART_DIR + kind + "/"
	if not Monsters.has_art(kind) or _sets.has(d) or _jobs.has(d):
		return
	for other: String in _jobs.keys():   # walked past another lair: drop what it decoded
		if other.begins_with(KNIGHT_ROOT):
			continue   # a knight's set (preload_knight), or a finisher: not another lair's
		var t := int(_jobs[other]["task"])
		if t >= 0 and not WorkerThreadPool.is_group_task_completed(t):
			return   # one at a time
		if t >= 0:
			WorkerThreadPool.wait_for_group_task_completion(t)
		_jobs.erase(other)
	print("[fotogrammi] precarico ", kind)
	_start_load(d, float(Monsters.info(kind).get("height", KNIGHT_PX)), false)


## Walking on the map: the knight's own sets (the base one and his weapon's) are decoded in the
## background, one at a time, so his first fight opens without the ~150 ms stall each cost.
static func preload_knight(weapon: String) -> void:
	for d: String in [SPRITE_DIR, String(WEAPON_DIRS.get(weapon, ""))]:
		if d.is_empty() or _sets.has(d) or not ResFile.exists(d + "guardia/anim.json"):
			continue
		if not _jobs.has(d):
			_start_load(d, KNIGHT_PX, false)
			return   # one at a time: the next once this one is in
		var t := int(_jobs[d]["task"])
		if t >= 0 and not WorkerThreadPool.is_group_task_completed(t):
			return


## A knight is down: this monster may finish him soon, its finisher starts decoding now.
## Called every frame while he kneels: once decoded, a few textures a frame go to the card, so
## the finisher does not stall when it starts (144 big frames at once: ~150 ms).
func prefetch_finish() -> void:
	_prefetch(_anims.get("esecuzione", {}))
	# The second finisher may turn into its near version when it starts: that one too.
	if _finish_n == 1 and _anims.has("esecuzione_c"):
		_prefetch(_anims[_finish_name(2, _one_hand)])
	# Picked by how far the knight kneels (monsters.gd "exec_zones"): any of them may come, all
	# made ahead (made on the spot, the first frame of the finisher stuttered).
	if not monster.is_empty() and Monsters.info(monster).has("exec_zones"):
		for k in ["esecuzione_b", "esecuzione_c"]:
			if _anims.has(k):
				_prefetch(_anims[k])


## A fight with a monster that roots (monsters.gd "ranged"): his film of being bound decodes now,
## it may come at any moment. Called every frame of such a fight; nothing once it is decoded.
func prefetch_roots() -> void:
	if not monster.is_empty():
		return
	for clip: String in [ROOT_CLIP, HAUNT_CLIP]:
		if _anims.has(clip):
			_prefetch(_anims[clip])


## How long the spectres hold a knight (monsters.gd "ranged" "hold" of the one that sends them): his
## film is played HAUNT_ROUNDS times over it, slowed or sped to fit.
static func _haunt_hold() -> float:
	for id: String in Monsters.TYPES:
		var r: Dictionary = Monsters.TYPES[id].get("ranged", {})
		if str(r.get("kind", "")) == "spettri":
			return maxf(float(r.get("hold", 3.5)), 0.5)
	return 3.5


## His own film of the spectres round him (HAUNT_CLIP): the drawn ones keep off him.
func films_haunt() -> bool:
	return monster.is_empty() and _anims.has(HAUNT_CLIP)


func _prefetch(a: Dictionary) -> void:
	if not a.has("lazy") or not (a["frames"] as Array).is_empty():
		return
	var dir := str(a.get("dir", _set_dir))   # a clip borrowed from another set: its folder
	var key := dir + str(a["lazy"])
	if not _jobs.has(key):
		_start_load(dir, _height_px, false, str(a["lazy"]))
		return
	var job: Dictionary = _jobs[key]
	var t := int(job["task"])
	if t < 0 or not WorkerThreadPool.is_group_task_completed(t):
		return
	var images: Array[Image] = job["images"]
	var made: Array = job.get_or_add("tex", [])
	for i in UPLOADS_PER_FRAME:
		if made.size() >= images.size():
			break
		made.append(ImageTexture.create_from_image(images[made.size()]))


## A lazy clip's frames, made now if they are not yet (waits for its decoding).
func _ensure_frames(a: Dictionary) -> void:
	if not a.has("lazy") or not (a["frames"] as Array).is_empty():
		return
	var dir := str(a.get("dir", _set_dir))
	var key := dir + str(a["lazy"])
	if not _jobs.has(key):
		_start_load(dir, _height_px, true, str(a["lazy"]))
	var got: Dictionary = _finish_job(key)
	var e: Dictionary = got.get(str(a["lazy"]), {})
	if e.is_empty():
		return
	(a["frames"] as Array).append_array(e["frames"])   # in place: aliases share this entry
	(a["rects"] as Array).append_array(e["rects"])
	(a["crops"] as Array).append_array(e["crops"])
	print("[fotogrammi] %s caricata (%s)" % [str(a["lazy"]), monster if not monster.is_empty() else _set_dir.trim_suffix("/").get_file()])


## The finishers (a knight's films with a knight, a monster's finishing clips) are let go once the
## fight or the round is over: 100-200 MB each on the card, kept for the whole game otherwise (a
## knight who met every weapon: over a gigabyte). They decode again, in the background, the next
## time someone kneels (prefetch_finish), as they did the first time. `anyway`: the fight is gone,
## even if a finisher was still playing.
static func release_finishers(anyway := false) -> void:
	var views: Array[Node] = (Engine.get_main_loop() as SceneTree).get_nodes_in_group(&"sprite_views")
	if not anyway:
		for v: Node in views:
			if int(v.get("state")) == FighterSim.State.EXECUTING:
				return   # one is playing now
	for v: Node in views:
		v.set("_finish_t", -1.0)   # a pose held at a film's end goes with it (a new round starts)
	var freed := 0
	for anims: Dictionary in _sets.values():
		for e: Dictionary in anims.values():
			if e.has("lazy") and not (e["frames"] as Array).is_empty():
				freed += (e["frames"] as Array).size()
				(e["frames"] as Array).clear()   # in place: aliases and views share the entry
				(e["rects"] as Array).clear()
				(e["crops"] as Array).clear()
	# Decoded ahead for a knight who kneeled and was not finished: those go too.
	for key: String in _jobs.keys():
		if _sets.has(key) or key.get_file().is_empty():
			continue   # a whole set being decoded, not a finisher
		var t := int(_jobs[key]["task"])
		if t >= 0 and not WorkerThreadPool.is_group_task_completed(t):
			continue
		if t >= 0:
			WorkerThreadPool.wait_for_group_task_completion(t)
		freed += (_jobs[key]["images"] as Array).size()
		_jobs.erase(key)
	if freed > 0 and DisplayServer.get_name() != "headless":
		print("[fotogrammi] finish liberate: %d fotogrammi" % freed)


## Lets go of the monster sets no view is drawing (they stay in memory for the whole game
## otherwise: 2-4 GB with every monster met). Called as a new set comes in.
static func _forget_unused(keep: String) -> void:
	var drawn := {}
	for v: Node in Engine.get_main_loop().get_nodes_in_group(&"sprite_views"):
		drawn[v.get("_set_dir")] = true
	for d: String in _sets.keys():
		if not d.begins_with(KNIGHT_ROOT) and d != keep and not drawn.has(d):
			_sets.erase(d)


func _ready() -> void:
	add_to_group(&"sprite_views")
	if _anims.is_empty():
		_anims = _load_set(SPRITE_DIR, {})
	if monster.is_empty() and DisplayServer.get_name() != "headless":
		_voice = MonsterVoice.new()   # the knight: blade, armour and voice
		_voice.setup_dir(SPRITE_DIR + "suoni/")
		_voice.weapon = weapon_name
		_voice.shield = weapon_name != "spadone"   # the one weapon without a shield
		add_child(_voice)
	_flip = Node2D.new()
	add_child(_flip)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat := ShaderMaterial.new()
	mat.shader = TINT_SHADER
	if not monster.is_empty():
		mat.set_shader_parameter("cloth_amount", 0.0)
	_sprite.material = mat
	mat.set_shader_parameter("gain", _light * float(_variant[1]))
	mat.set_shader_parameter("hue", float(_variant[0]))
	mat.set_shader_parameter("lift", _lift)
	mat.set_shader_parameter("ghost", _ghost)
	# Painted over like the arena backgrounds (knight_tint.gdshader "paint"); UI_PAINT=0 shows the
	# frames as stored, to compare.
	mat.set_shader_parameter("paint", float(OS.get_environment("UI_PAINT")) if OS.has_environment("UI_PAINT") else PAINT)
	_sprite.light_mask = 1 | 2   # also lit by the scene's torches and key light (fire_light.gd)
	_shadow = SceneLight.make_shadow(_scene_light)
	_flip.add_child(_shadow)
	set_light(_scene_light)
	_flip.add_child(_sprite)
	if not monster.is_empty() and Monsters.info(monster).has("fire"):
		var fire: Node2D = (load("res://scripts/arena_fire.gd") as GDScript).new()
		fire.view = self
		_flip.add_child(fire)
	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_aura = Node2D.new()   # behind the figure: the Witness's spectral smoke
	_aura.draw.connect(_draw_wisps)
	add_child(_aura)
	move_child(_aura, 0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx_back = Node2D.new()
	_fx_back.material = add
	_fx_back.draw.connect(_draw_charge_back)
	add_child(_fx_back)
	move_child(_fx_back, 0)
	_fx_front = Node2D.new()   # plain paint: added light washes out on a bright painting
	_fx_front.draw.connect(_draw_charge_front)
	add_child(_fx_front)
	_dust_node = Node2D.new()
	_dust_node.draw.connect(_draw_dust)
	add_child(_dust_node)


## The arena's light (SceneLight.analyse of its painting).
func set_light(light: Dictionary) -> void:
	_scene_light = light
	if _shadow != null:
		# A ghost casts a faint shadow, as see-through as its shroud.
		var see := 0.5 * (_ghost.x + _ghost.y)
		(_shadow.material as ShaderMaterial).set_shader_parameter("strength", float(light["shadow"]) * see * see)


func flash() -> void:
	_flash = 0.14


## Round won: show the victory pose whenever he stands still (until the next round).
func celebrate(on: bool) -> void:
	_celebrating = on
	_celebrate_t = 0.0


func is_downed() -> bool:
	return state == FighterSim.State.DOWNED or state == FighterSim.State.EXECUTED


func apply(f: Dictionary, delta: float) -> void:
	var new_state: int = f["state"]
	var st: float = f["state_t"]
	var new_attack: String = f.get("attack", "")
	var restarted := new_state == state and st < anim_t - 0.15   # e.g. hit again while reeling
	if new_state != state or new_attack != attack or absf(st - anim_t) > 0.15:
		anim_t = st
	else:
		anim_t += delta
	if shaking and new_state == FighterSim.State.HIT:
		anim_t = minf(anim_t, FighterSim.ZAP_HOLD)   # the lightning holds him in one pose
	var was_down := is_downed()
	if state == FighterSim.State.ROOTED and new_state != FighterSim.State.ROOTED:
		_root_free = 0.0
	elif new_state == FighterSim.State.ROOTED or _root_free >= ROOT_FREE:
		_root_free = -1.0
	elif _root_free >= 0.0:
		_root_free += delta
	var old_state := state
	var old_attack := attack
	state = new_state
	attack = new_attack
	facing = f["facing"]
	hp = f["hp"]
	_time += delta
	_finish_n = int(f.get("finish", 0))
	_exec_back = float(f.get("exec_back", 0.0))
	thrown = bool(f.get("thrown", false))
	_pick_finish()
	_show_rage(f, delta)
	_show_charge(old_state, old_attack, delta)
	if is_downed():
		_down_t = _down_t + delta if was_down else 0.0
	if eaten and state != FighterSim.State.DEAD and not is_downed():
		eaten = false   # new round (still DOWNED: the seizure reaches this view a frame late)
	visible = not eaten
	if state != FighterSim.State.DEAD and _headless:
		_reset_body()   # new round
	if int(f["color"]) != color_index:
		color_index = int(f["color"])
		var c: Color = PALETTE[color_index % PALETTE.size()]
		(_sprite.material as ShaderMaterial).set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		(_sprite.material as ShaderMaterial).set_shader_parameter("white", 1.0 if color_index == WHITE_KNIGHT else 0.0)
		if monster.is_empty():
			# A monster without art is a dark knight (colour 4).
			(_sprite.material as ShaderMaterial).set_shader_parameter("gain", PLACEHOLDER_DARK if color_index == 4 else 1.0)

	var nz: float = f["z"]
	var pos := Vector2(float(f["x"]), ArenaSim.floor_y(nz))
	if _last_pos == Vector2.INF:
		_last_pos = pos
	var step := pos - _last_pos
	_last_pos = pos
	if delta > 0.0:
		_speed = lerpf(_speed, step.length() / delta, 1.0 - exp(-12.0 * delta))
	# Distance on the floor (depth is drawn flattened), backwards only when really backing off.
	var ground := Vector2(step.x, step.y * 1.4)
	var way := -1.0 if step.x * facing < -absf(ground.y) * 0.5 else 1.0
	_walk_phase += way * ground.length() / (_height_px / _stored_px * ArenaSim.depth_scale(nz))
	position = pos
	var k := _height_px / _stored_px * ArenaSim.depth_scale(nz) * float(_variant[2])
	scale = Vector2(k, k)
	_flip.scale = Vector2(facing, 1)

	_flash = maxf(0.0, _flash - delta)
	(_sprite.material as ShaderMaterial).set_shader_parameter("flash", 1.0 if _flash > 0.0 else 0.0)
	var dodging := state == FighterSim.State.DODGE and anim_t < FighterSim.DODGE_IFRAMES
	modulate.a = 0.7 if dodging else 1.0
	# The Witness's step: it fades into smoke, and back out of it on the shadow (scripts/arena_step.gd).
	if attack == "passo" and (state == FighterSim.State.WINDUP or state == FighterSim.State.ACTIVE):
		_gone = 1.0 if state == FighterSim.State.ACTIVE else clampf(anim_t / FighterSim.STEP_VANISH, 0.0, 1.0)
	elif attack == "pozza" and (state == FighterSim.State.WINDUP or state == FighterSim.State.ACTIVE):
		# The slime melts down into its mud (its collapse, "pozza"), sinking as it goes, and is gone.
		_gone = 1.0 if state == FighterSim.State.ACTIVE else clampf((anim_t - FighterSim.POOL_SINK * POOL_FADE_FROM) \
			/ (FighterSim.POOL_SINK * (1.0 - POOL_FADE_FROM)), 0.0, 1.0)
	else:
		_gone = maxf(0.0, _gone - delta / STEP_BACK)
	modulate.a *= 1.0 - _gone
	_rise_t = maxf(0.0, _rise_t - delta) if state == FighterSim.State.WINDUP else 0.0
	# The Witness's lightning on him (game.gd from ArenaZap): he shakes where he stands.
	_flip.position = Vector2(randf_range(-3.0, 3.0), randf_range(-1.5, 1.5)) if shaking else Vector2(_tremble, 0.0)
	# ...and it chars him: he darkens while it is on him, and slowly comes back after, smoking.
	_charred = clampf(_charred + (CHAR_IN if shaking else -CHAR_OUT) * delta, 0.0, 1.0)
	_sprite.modulate = Color.WHITE.lerp(CHARRED, _charred)
	if _charred > 0.1 and monster.is_empty() and randf() < delta * 30.0 * _charred:
		var h := _stored_px * absf(scale.y)
		_wisps.append({"p": global_position + Vector2(randf_range(-0.12, 0.12) * h, -h * randf_range(0.2, 0.9)),
			"v": Vector2(randf_range(-12.0, 12.0), -randf_range(50.0, 90.0)) * h / 300.0,
			"r": randf_range(0.05, 0.09) * h, "life": randf_range(0.9, 1.5), "age": 0.0})
	if monster.is_empty():
		for w: Dictionary in _wisps:
			w["age"] = float(w["age"]) + delta
			w["p"] = (w["p"] as Vector2) + (w["v"] as Vector2) * delta
		_wisps = _wisps.filter(func(w: Dictionary) -> bool: return float(w["age"]) < float(w["life"]))
	if _crush_t >= 0.0 and state != FighterSim.State.DEAD:   # a new round
		_crush_t = -1.0
		_sprite.visible = true
		_shadow.visible = true
		if is_instance_valid(_corpse):
			_corpse.queue_free()
		_corpse = null
	if _crush_t >= 0.0:
		_crush_t += delta
	if _burn_t >= 0.0:
		if state != FighterSim.State.DEAD:   # a new round
			_burn_t = -1.0
			modulate = Color.WHITE
			if is_instance_valid(_burning):
				_burning.queue_free()
			_burning = null
		elif _burn_film:
			_burn_t += delta
			# His film burns him; once he lies still, scorched, the smouldering goes on (small
			# flames and smoke, burning_body.gd from where it lies).
			var after := _burn_t - _burn_film_time()
			if after >= 0.0 and _burning == null:
				_burning = BurningBody.new()
				_burning.tall = _stored_px
				_burning.set("_t", BurningBody.DOWN + BurningBody.FALL)
				_flip.add_child(_burning)
			modulate = Color.WHITE.lerp(SCORCHED, clampf(after / 0.6, 0.0, 1.0) * 0.6)
		else:
			_burn_t += delta
			# Scorched, not charred: the fire darkens him as he flails, the flames light him.
			var c := Color.WHITE.lerp(SCORCHED, clampf(_burn_t / BurningBody.DOWN, 0.0, 1.0))
			var glow := 0.12 * (1.0 - clampf((_burn_t - BurningBody.DOWN) / BurningBody.SMOULDER, 0.0, 0.8))
			modulate = Color(c.r + glow * (1.0 + 0.5 * sin(_burn_t * 17.0)), c.g + glow * 0.4, c.b, 1.0)
	if nz < ArenaSim.Z_MIN:
		# Walking in from the back: comes out of the dark of the trees.
		modulate.a *= clampf((nz - FighterSim.ENTRY_START_Z) / 90.0, 0.0, 1.0)

	if _celebrating and state == FighterSim.State.IDLE and _speed <= 25.0:
		_celebrate_t += delta
	if (not monster.is_empty() or _film_on) and _anims.has("esecuzione"):
		_advance_finish(delta)
	var last_anim := _anim
	var last_idx := _idx
	_show_frame()
	if _voice != null:
		_voice.follow(state, attack, anim_t, restarted, _speed <= 25.0, delta)
		# A footfall: the walk just passed a frame where a foot lands.
		if _speed > 25.0 and is_same(_anim, _anims.get("camminata")):
			var meta: Dictionary = _anim["meta"]
			var n: int = meta["frames"]
			var from := last_idx if is_same(last_anim, _anim) else _idx
			for s: float in meta.get("steps", []):
				var ahead := posmod(int(s) - from, n)
				var moved := posmod(_idx - from, n)
				if ahead > 0 and ahead <= moved and moved < n / 2:
					_voice.step()
					break
	# Its blow from afar ("distanza", left for later like a finisher) decodes in the background as
	# the fight starts: it may come at any moment.
	if not monster.is_empty() and _anims.has("distanza") and Monsters.info(monster).has("ranged"):
		_prefetch(_anims["distanza"])
	_overlay.queue_redraw()
	_aura.queue_redraw()
	_fx_back.queue_redraw()
	_fx_front.queue_redraw()
	_dust_node.queue_redraw()


func _anim_named(names: Array) -> Dictionary:
	for n: String in names:
		if _anims.has(n):
			return _anims[n]
	return _anims.values()[0]


## Frame index inside an attack animation from the server's attack phase.
func _attack_frame(a: Dictionary) -> int:
	var meta: Dictionary = a["meta"]
	var n: int = meta["frames"]
	var hit: int = clampi(int(meta["hit"]), 1, n - 1)
	var data: Dictionary = FighterSim.timing(attack, _slow)
	var gust: Array = Monsters.info(monster).get("gust", []) if not monster.is_empty() else []
	if attack == "spallata" and gust.size() >= 4:   # its wings: the clip "ali" at the server's times
		data = {"windup": gust[1], "active": gust[2], "recover": gust[3]}
	var ranged: Dictionary = Monsters.info(monster).get("ranged", {}) if not monster.is_empty() else {}
	if attack == str(ranged.get("kind", "")):   # its blow from afar: the clip is cut for its own times
		data = ranged
	match state:
		FighterSim.State.WINDUP:
			var from := 0
			if attack == "pesante" and meta.has("hold"):   # the crouch was played while charging:
				from = mini(int(meta["hold"]), hit - 1)      # the release is the leap and the blow
			return from + int(clampf(anim_t / float(data["windup"]), 0.0, 0.999) * float(hit - from))
		FighterSim.State.CHARGE:
			# Gathering for the heavy blow: down into the crouch, then held there ("hold" frame).
			var hold: int = int(meta.get("hold", hit - 1))
			return int(clampf(anim_t / FighterSim.CHARGE_MIN, 0.0, 1.0) * float(hold))
		FighterSim.State.ACTIVE:
			return hit
		FighterSim.State.RECOVER:
			var rest := n - 1 - hit
			return hit + 1 + int(clampf(anim_t / float(data["recover"]), 0.0, 0.999) * rest) if rest > 0 else hit
	return 0


## The drop to the knees (frames before loop_from) squeezed into KNEEL_INTRO_TIME, then the sway.
func _kneel_frame(a: Dictionary, t: float) -> int:
	var meta: Dictionary = a["meta"]
	var lf = meta.get("loop_from")
	if lf == null:
		return _once_then_loop(a, t)
	if t < KNEEL_INTRO_TIME:
		return int(t / KNEEL_INTRO_TIME * float(lf))
	return _once_then_loop(a, float(lf) / float(meta["fps"]) + (t - KNEEL_INTRO_TIME))


## Play once at the clip's fps; then, if the clip has "loop_from", bounce back and forth
## between that frame and the end (the kneeling sway).
func _once_then_loop(a: Dictionary, t: float) -> int:
	var meta: Dictionary = a["meta"]
	var n: int = meta["frames"]
	var i := int(t * float(meta["fps"]))
	if i < n:
		return i
	if meta.get("loop_from") == null:
		return n - 1
	var lf: int = clampi(int(meta["loop_from"]), 0, n - 1)
	var span := maxi(1, n - 1 - lf)
	var k := posmod(i - (n - 1), span * 2)
	return (n - 1) - k if k <= span else lf + (k - span)


func _show_frame() -> void:
	var bob := 0.0
	var tilt := 0.0
	var turned := false   # haunted: swinging at a spectre behind him
	if _frozen and state == FighterSim.State.DEAD and anim_t >= EXEC_FALL_DELAY \
			and _anims.has("crollo_decapitato"):
		# Beheaded: after a beat on his knees the headless body collapses (head already erased
		# from these frames, so the shader cut is switched off).
		_frozen = false
		(_sprite.material as ShaderMaterial).set_shader_parameter("cut_mode", 0)
	if _frozen:
		pass   # keep the frame that was shown when the head came off
	else:
		match state:
			FighterSim.State.WINDUP, FighterSim.State.ACTIVE when attack == "pozza":
				# The slime going through its puddles: its collapse into a heap of mud over POOL_SINK.
				_anim = _anim_named(["pozza", "guardia"])
				var n := int(_anim["meta"]["frames"])
				_idx = mini(int(anim_t / FighterSim.POOL_SINK * float(n)), n - 1) if state == FighterSim.State.WINDUP else n - 1
			FighterSim.State.WINDUP when _rise_t > 0.0 and _anims.has("pozza"):
				# Out of the puddle (rise_from_pool): its heap of mud gathers back up into it, its
				# collapse played backwards, then its blow goes on from where it is drawn to.
				_anim = _anims["pozza"]
				var n := int(_anim["meta"]["frames"])
				_idx = clampi(int(_rise_t / FighterSim.POOL_RISE * float(n)), 0, n - 1)
			FighterSim.State.WINDUP, FighterSim.State.ACTIVE, FighterSim.State.RECOVER, FighterSim.State.CHARGE:
				var name := "pesante" if state == FighterSim.State.CHARGE else attack
				_anim = _anim_named([name, "fendente"])
				_idx = _attack_frame(_anim)
				if state == FighterSim.State.CHARGE:
					tilt = sin(anim_t * 40.0) * 0.01
			FighterSim.State.EXECUTING:
				if monster.is_empty() and anim_t < exec_back():
					# To his film's distance first: walking (backwards if he backs away).
					_anim = _anim_named(["camminata", "guardia"])
					_idx = _walk_frame(_anim) if _anims.has("camminata") else 0
				elif monster.is_empty():
					_anim = _anim_named(["esecuzione", "fendente"])
					var t_film := anim_t - exec_back()
					_idx = mini(int(t_film * float(_anim["meta"]["fps"])), int(_anim["meta"]["frames"]) - 1)
				elif anim_t < exec_back():
					# A finisher from afar: first it glides back to the film's distance.
					_anim = _anim_named(["difesa", "guardia"])
					var n := int(_anim["meta"]["frames"])
					_idx = mini(int(anim_t / exec_back() * float(n)), n - 1)
				else:
					# A monster finishes the knight with its strong blow, timed so the blow
					# lands when the execution does (FighterSim.EXEC_HIT).
					_anim = _anim_named(["esecuzione", "attacco_forte", "fendente"])
					_idx = _finish_frame(_anim, anim_t - exec_back())
			FighterSim.State.DOWNED, FighterSim.State.EXECUTED:
				_anim = _anim_named(["ferito", "guardia"])
				_idx = _kneel_frame(_anim, _down_t) if _anims.has("ferito") else 0
			FighterSim.State.BLOCK:
				# Raise the sword fast (the guard must read at once), then hold it, swaying
				# slightly between loop_from and the end of the clip.
				_anim = _anim_named(["parata", "guardia"])
				var lf = _anim["meta"].get("loop_from")
				if lf == null:
					_idx = int(_anim["meta"]["frames"]) - 1
				elif anim_t < BLOCK_RAISE_TIME:
					_idx = int(anim_t / BLOCK_RAISE_TIME * float(lf))
				else:
					_idx = _once_then_loop(_anim, float(lf) / float(_anim["meta"]["fps"]) + anim_t - BLOCK_RAISE_TIME)
			FighterSim.State.STAGGER when thrown and _anims.has("sbalzato"):
				# Blown back by the dragon's wings: flies, lands on his back, gets up (one clip over
				# THROWN_TIME). The sim carries him back; the clip's own travel is taken out on export.
				_anim = _anims["sbalzato"]
				var n := int(_anim["meta"]["frames"])
				_idx = mini(int(anim_t / FighterSim.THROWN_TIME * float(n)), n - 1)
			FighterSim.State.HIT, FighterSim.State.STAGGER:
				# Recoil and recover within the reaction time (a stagger plays it slower).
				_anim = _anim_named(["colpito", "guardia"])
				var dur := FighterSim.STAGGER_TIME if state == FighterSim.State.STAGGER else FighterSim.HIT_TIME
				_idx = mini(int(anim_t / dur * float(_anim["meta"]["frames"])), int(_anim["meta"]["frames"]) - 1)
				if not _anims.has("colpito"):
					tilt = -0.12 * (1.0 - clampf(anim_t / FighterSim.HIT_TIME, 0.0, 1.0))
				if state == FighterSim.State.STAGGER and anim_t > dur:
					# A broken guard (FighterSim.GUARD_BROKEN_TIME) outlasts the recoil: reel on the spot.
					tilt = sin((anim_t - dur) * 9.0) * 0.06
			FighterSim.State.DODGE:
				# A monster whose stand-in clip is a long leap ("dodge_clip": false) hops in guard
				# instead: 2 s of leap squeezed into the dodge looked like vanishing and coming back.
				var own := _anims.has("schivata") and (monster.is_empty() or bool(Monsters.info(monster).get("dodge_clip", true)))
				_anim = _anim_named(["schivata" if own else "guardia", "guardia"])
				_idx = mini(int(anim_t / FighterSim.DODGE_TIME * float(_anim["meta"]["frames"])), int(_anim["meta"]["frames"]) - 1)
				if not own:
					bob = -sin(clampf(anim_t / FighterSim.DODGE_TIME, 0.0, 1.0) * PI) * 40.0
			FighterSim.State.DEAD when _burn_t >= 0.0:
				tilt = _burn_frame()
			FighterSim.State.DEAD when _crush_t >= 0.0:
				_anim = _anim_named(["crollo", "ferito", "guardia"])   # down at once, as he lies after a fall
				_idx = int(_anim["meta"]["frames"]) - 1
			FighterSim.State.DEAD:
				# Collapse from the knees to the ground, then lie still. Beheaded bodies use the
				# headless copy of the clip and start after EXEC_FALL_DELAY.
				var names := ["crollo_decapitato", "crollo"] if _headless else ["crollo"]
				var t := anim_t - (EXEC_FALL_DELAY if _headless else 0.0)
				if _anims.has(names[0]):
					_anim = _anims[names[0]]
					# A knight already knelt for seconds: skip the sway and fall faster. A monster
					# dies on the spot and plays its whole death clip.
					var whole := _headless or not monster.is_empty()
					var fps: float = float(_anim["meta"]["fps"]) * (1.0 if whole else BLEED_SPEED)
					var first := 0 if whole else roundi(BLEED_SKIP * float(_anim["meta"]["fps"]))
					_idx = mini(first + int(maxf(t, 0.0) * fps), int(_anim["meta"]["frames"]) - 1)
				else:
					_anim = _anim_named(["ferito", "guardia"])
					var lf = _anim["meta"].get("loop_from")
					_idx = int(lf) if lf != null else int(_anim["meta"]["frames"]) - 1
			FighterSim.State.SLIPPED when _anims.has("sbalzato"):
				# Slipped in the slime's mud: down on his back and up again (the wings' clip from
				# where he comes down, over SLIP_TIME).
				_anim = _anims["sbalzato"]
				var n := int(_anim["meta"]["frames"])
				var from := mini(SLIP_FROM, n - 1)
				_idx = mini(from + int(anim_t / FighterSim.SLIP_TIME * float(n - from)), n - 1)
			FighterSim.State.SLIPPED:
				_anim = _anim_named(["colpito", "guardia"])
				_idx = int(int(_anim["meta"]["frames"]) * 0.35)
				tilt = -0.5 * sin(clampf(anim_t / FighterSim.SLIP_TIME, 0.0, 1.0) * PI)
			FighterSim.State.PETRIFIED:
				# A statue in the pose he was caught in (the frame shown before); once the stone is up
				# he shakes in it, trying to break free.
				if anim_t >= FighterSim.PETRIFY_RISE:
					tilt = sin(_time * 38.0) * 0.006 + sin(_time * 13.0) * 0.004
			FighterSim.State.HAUNTED when films_haunt():
				_anim = _anims[HAUNT_CLIP]
				# Every other round mirrored: he turns on the ones behind him.
				var n := int(_anim["meta"]["frames"])
				var from := mini(int(_anim["meta"].get("flail_from", HAUNT_FROM)), n - 1)
				var to := clampi(int(_anim["meta"].get("flail_to", n - 1)), from, n - 1)
				_idx = from + posmod(int(anim_t / _haunt_hold() * HAUNT_ROUNDS * float(to - from + 1)), to - from + 1)
			FighterSim.State.HAUNTED:
				# The fallen knight's spectres circle him: he flails at them, a cut, a backhand,
				# turning round to the one behind (HAUNT_SWING a swing), shaking.
				var i := int(anim_t / HAUNT_SWING)
				_anim = _anim_named(["fendente" if i % 2 == 0 else "rovescio", "colpito", "guardia"])
				var n := int(_anim["meta"]["frames"])
				_idx = mini(int(fmod(anim_t, HAUNT_SWING) / HAUNT_SWING * float(n)), n - 1)
				turned = i % 3 == 1
				tilt = sin(_time * 19.0) * 0.03
			FighterSim.State.ROOTED when _anims.has(ROOT_CLIP):
				# Bound once, then straining in the roots (its loop_from).
				_anim = _anims[ROOT_CLIP]
				_idx = _once_then_loop(_anim, anim_t)
			FighterSim.State.ROOTED:
				# No film (a monster rooted): the guard pose, breathing slower, straining against the
				# roots drawn round him (_draw_roots).
				_anim = _anim_named(["guardia"])
				var n: int = _anim["meta"]["frames"]
				_idx = posmod(int(_time * float(_anim["meta"]["fps"]) * 0.5), n) if _anims.has("guardia") else 0
				var pull := clampf((anim_t - ROOT_GROW) / 0.3, 0.0, 1.0)
				tilt = (sin(_time * 6.5) * 0.022 + sin(_time * 17.0) * 0.008) * pull
			_:
				if _finish_t >= 0.0:
					_anim = _anims["esecuzione"]
					_idx = _finish_frame(_anim, _finish_t)
				elif _celebrating and state == FighterSim.State.IDLE and _speed <= 25.0 and _anims.has("vittoria"):
					_anim = _anims["vittoria"]
					_idx = _once_then_loop(_anim, _celebrate_t)
				elif _speed > 25.0 and _anims.has("camminata"):
					_anim = _anims["camminata"]
					_idx = _walk_frame(_anim)
				else:
					_anim = _anim_named(["guardia"])
					var n: int = _anim["meta"]["frames"]
					_idx = posmod(int(_time * float(_anim["meta"]["fps"])), n) if _anims.has("guardia") else 0
					if _speed > 25.0:
						bob = -absf(sin(_walk_phase * 0.06)) * 8.0
	# Dead bodies stay kneeling: a rigid rotation of one drawing looks like a falling statue.
	# A real collapse needs its own clip ("crollo").
	_ensure_frames(_anim)
	var frames: Array = _anim["frames"]
	_idx = clampi(_idx, 0, frames.size() - 1)
	_sprite.texture = frames[_idx]
	_sprite.offset = -_anchor() + Vector2(_crop_at())
	(_sprite.material as ShaderMaterial).set_shader_parameter("crop", crop_of(_anim, _idx))
	# A knight's finisher film: where the victim begins in this frame (tools/vittima_esecuzioni.py), so
	# the Castellano's white knight is white on his own side only (devour.gd sets white_victim).
	var split: Array = _anim["meta"].get("victim_x", [])
	(_sprite.material as ShaderMaterial).set_shader_parameter("victim_split",
		Vector2(float(split[mini(_idx, split.size() - 1)]), 1.0) if not split.is_empty() else Vector2.ZERO)
	# A finisher film lays earth and blood round the feet: that ground is not lit as a body.
	var on_ground: bool = _anim["meta"].has("prey") or str(_anim["meta"].get("name", "")).begins_with("esecuzione")
	(_sprite.material as ShaderMaterial).set_shader_parameter("ground",
		Vector2(_anchor().y, _stored_px * GROUND_BAND) if on_ground else Vector2.ZERO)
	(_sprite.material as ShaderMaterial).set_shader_parameter("set_grade", SET_GRADE if _anim.get("grade", false) else Vector3.ONE)
	# The guardian's stone climbs him from his feet (PETRIFY_RISE), and goes at once when he is free
	# (game.gd breaks it into chips).
	_stone = clampf(anim_t / FighterSim.PETRIFY_RISE, 0.0, 1.0) if state == FighterSim.State.PETRIFIED else 0.0
	(_sprite.material as ShaderMaterial).set_shader_parameter("stone",
		Vector2(_anchor().y - _stored_px * 1.15 * _stone, _stored_px * 0.06) if _stone > 0.0 else Vector2.ZERO)
	_sprite.position = Vector2(-_shift, bob) * (_stored_px / STORED_PX)   # shift is in 300 px units
	_flip.rotation = tilt * facing if state == FighterSim.State.DEAD else tilt
	_flip.scale.x = -facing if turned else facing
	SceneLight.apply(_sprite.material as ShaderMaterial, _scene_light, facing, RIM_PX)
	var floor_col: Color = _scene_light.get("floor", Color(0, 0, 0))
	(_sprite.material as ShaderMaterial).set_shader_parameter("earth_col", Vector3(floor_col.r, floor_col.g, floor_col.b))
	SceneLight.lay_shadow(_shadow, _sprite, _scene_light, _flip.scale)
	(_shadow.material as ShaderMaterial).set_shader_parameter("crop", crop_of(_anim, _idx))
	_shadow.position.y = -CONTACT_PX   # on the ground, not bobbing with the walk


## Walk frame for the ground covered: one loop of the clip per "stride" (stored pixels), so the
## foot on the ground stays where it is. "cycle": the frames that make up the loop, if not all.
func _walk_frame(a: Dictionary) -> int:
	var meta: Dictionary = a["meta"]
	var cycle: Array = meta.get("cycle", [])
	var n: int = cycle.size() if not cycle.is_empty() else int(meta["frames"])
	var stride := float(meta.get("stride", 9.0 * n))
	var i := mini(int(fposmod(_walk_phase, stride) / stride * n), n - 1)
	return int(cycle[i]) if not cycle.is_empty() else i


## Where the current frame's texture sits in the stored frame.
func _crop_at() -> Vector2i:
	return _anim["crops"][_idx]


## The shaders' "crop" for frame `i` of a clip: its place in the stored frame and the frame's size.
static func crop_of(a: Dictionary, i: int) -> Vector4:
	var p: Vector2i = a["crops"][i]
	return Vector4(p.x, p.y, float(a["meta"]["size"][0]), float(a["meta"]["size"][1]))


## The stored frame's top-left corner in the body sprite's own coordinates (films are placed by it).
func film_offset() -> Vector2:
	return -_anchor()


## Where its eyes are on screen (global), if the clip shown says ("eyes" in its anim.json, one point
## per frame, written by tools/occhi_mostro.py): the stone guardian's gaze leaves them as it leans
## in (scripts/arena_gaze.gd). Vector2.INF when the clip does not say.
func eyes_point() -> Vector2:
	if _anim.is_empty():
		return Vector2.INF
	var eyes: Array = _anim["meta"].get("eyes", [])
	if _idx < 0 or _idx >= eyes.size():
		return Vector2.INF
	var p := Vector2(float(eyes[_idx][0]), float(eyes[_idx][1]))
	return _sprite.get_global_transform() * (p - _anchor())


## Where its name is written over its head (_draw_overlay), on the screen (canvas, where the HUD
## draws): the HUD puts its health bar just under it. Each kind of monster its own height.
func name_canvas() -> Vector2:
	return get_parent().get_global_transform_with_canvas() * (position + Vector2(0, -_stored_px * scale.y - 22.0))


## His chest on screen (global), as drawn this frame: the stone guardian's beam strikes him there
## (scripts/arena_gaze.gd). Each set stands differently over its feet (the anchor): measured on its
## guard at 0.62 of his height, three quarters of the way from his back to his front (CHEST_X, a
## share of his height ahead of the anchor; the one-handed sets carry the body ahead of the feet).
func chest_point() -> Vector2:
	var ahead := float(CHEST_X.get(_set_dir.trim_suffix("/").get_file(), 0.0))
	return _sprite.get_global_transform() * Vector2(_stored_px * ahead, -_stored_px * 0.62)


## Its free hand on screen (global), if the clip shown says ("hand" in its anim.json, written by
## tools/mano_mostro.py; null in a frame where it is not out front): the Witness's lightning leaves it.
## Vector2.INF otherwise.
func hand_point() -> Vector2:
	if _anim.is_empty():
		return Vector2.INF
	var hands: Array = _anim["meta"].get("hand", [])
	if _idx < 0 or _idx >= hands.size() or hands[_idx] == null:
		return Vector2.INF
	var p := Vector2(float(hands[_idx][0]), float(hands[_idx][1]))
	return _sprite.get_global_transform() * (p - _anchor())


func _anchor() -> Vector2:
	return Vector2(float(_anim["meta"]["anchor"][0]), float(_anim["meta"]["anchor"][1]))


## A monster's finisher: up to the "hit" frame in EXEC_HIT, then on at the clip's own speed.
func _finish_frame(a: Dictionary, t: float) -> int:
	var n: int = a["meta"]["frames"]
	if devours():
		return mini(int(t * float(a["meta"]["fps"])), n - 1)   # a film: its own speed
	var hit: int = clampi(int(a["meta"].get("hit", n / 2)), 1, n - 1)
	var f := t / FighterSim.EXEC_HIT * float(hit) if t < FighterSim.EXEC_HIT \
		else float(hit) + (t - FighterSim.EXEC_HIT) * float(a["meta"]["fps"])
	return mini(int(f), n - 1)


## The finisher clip may be longer than the execution: it plays on while the monster stands still.
func _advance_finish(delta: float) -> void:
	if state == FighterSim.State.EXECUTING:
		_finish_t = anim_t - exec_back() if anim_t >= exec_back() else -1.0
		return
	if _finish_t < 0.0:
		return
	_finish_t += delta
	var meta: Dictionary = _anims["esecuzione"]["meta"]
	var length := float(int(meta["frames"])) / float(meta["fps"]) if devours() \
		else FighterSim.EXEC_HIT + float(int(meta["frames"]) - int(meta["hit"])) / float(meta["fps"])
	# A film ends on a pose of its own, the sword on the ground: held until the monster moves.
	if state != FighterSim.State.IDLE or _speed > 25.0 or (_finish_t >= length and not devours()):
		_finish_t = -1.0


## The knight it may finish: his weapon picks the film (see _finish_name).
func use_finish_for(weapon: String) -> void:
	_one_hand = WEAPON_DIRS.has(weapon)
	_pick_finish()


## The finisher film for this fight and this knight. Which finisher the server picked
## (FighterSim.finish, monsters.gd "exec_b"/"exec_c": "esecuzione", "esecuzione_b", "esecuzione_c",
## its sound the film's "soundtrack" if it has one) and, for a knight of the one-handed sets
## (sword, axe or mace and shield) on his knees with empty hands, its "_1mano" version: the others
## have the two-handed sword in them. "esecuzione_0" keeps the first.
func _finish_name(n: int, one_hand: bool) -> String:
	var base: String = ["esecuzione_0", "esecuzione_b", "esecuzione_c"][clampi(n, 0, 2)]
	if not _anims.has(base):
		base = "esecuzione_0"
	var hand := "esecuzione_1mano" if base == "esecuzione_0" else base + "_1mano"
	return hand if one_hand and _anims.has(hand) else base


## Swaps which film is "esecuzione" for this view (not once it has started).
func _pick_finish() -> void:
	if monster.is_empty() or _finish_t >= 0.0:
		return
	if not _anims.has("esecuzione_0"):
		if not (_anims.has("esecuzione_1mano") or _anims.has("esecuzione_b")):
			return   # a single film
		_anims = _anims.duplicate()   # the set is shared with every view of this monster
		_anims["esecuzione_0"] = _anims["esecuzione"]
	_anims["esecuzione"] = _anims[_finish_name(_finish_n, _one_hand)]


## A knight finishing a knight: his film for that victim is his "esecuzione" (none: his own blow).
## Not once it has started.
func use_film_for(victim: Node2D) -> void:
	if not monster.is_empty() or _finish_t >= 0.0:
		return
	if _own_finish.is_empty():
		if not _anims.has("esecuzione"):
			return
		_anims = _anims.duplicate()   # the set is shared with every knight drawn with it
		_own_finish = _anims["esecuzione"]
	var name := ""
	if victim != null and victim.get_script() == get_script() and String(victim.get("monster")).is_empty():
		var one_hand := WEAPON_DIRS.has(String(victim.get("weapon_name")))
		name = FILM + ("1mano" if one_hand else "robusto")
		if not _anims.has(name):
			name = FILM + "robusto"   # (the mace has no film with the one-handed knight yet)
		if not _anims.has(name):
			name = ""
	_film_on = not name.is_empty()
	_anims["esecuzione"] = _anims[name] if _film_on else _own_finish


## The dragon's finisher ("finish": "burn"): the knight on his knees catches fire, jumps up flailing,
## falls on his face and lies there smouldering, small flames still on him and smoke rising
## (burning_body.gd, which keeps the same clock).
const SCORCHED := Color(0.5, 0.36, 0.3)
const FLAIL_SPEED := 2.2           # the hit recoil, played back and forth this much faster: flailing
func burn() -> void:
	_burn_t = 0.0
	if is_instance_valid(_burning):
		_burning.queue_free()
	_burning = null
	_burn_film = _has_burn_film()
	if _burn_film:
		_ensure_frames(_anims[BURN_CLIP])
		return   # the flames are in it; the smouldering after it (_process)
	_burning = BurningBody.new()
	_burning.tall = _stored_px
	_flip.add_child(_burning)


## His film of burning (BURN_CLIP): the two-handed set's, or the one the one-handed sets share (set_weapon).
func _has_burn_film() -> bool:
	return monster.is_empty() and _anims.has(BURN_CLIP)


func _burn_film_time() -> float:
	var meta: Dictionary = _anims[BURN_CLIP]["meta"]
	return float(int(meta["frames"])) / float(meta["fps"])


## Kneeling before a monster that burns: his burning film starts decoding now.
func prefetch_burn() -> void:
	_corpse_texture(_shield_set())   # or crushed: the dragon picks by distance
	if _has_burn_film():
		_prefetch(_anims[BURN_CLIP])


## His clips while he burns (sprite_knight_view.gd burn): up from his knees (his kneeling clip
## backwards), the recoil back and forth, down to his knees again, then the collapse. Returns a tilt.
func _burn_frame() -> float:
	var t := _burn_t
	if _burn_film:
		_anim = _anims[BURN_CLIP]
		_idx = mini(int(t * float(_anim["meta"]["fps"])), int(_anim["meta"]["frames"]) - 1)
		return 0.0
	if t < BurningBody.RISE or (t >= BurningBody.RISE + BurningBody.FLAIL and t < BurningBody.DOWN) or not _anims.has("colpito"):
		_anim = _anim_named(["ferito", "guardia"])
		var lf = _anim["meta"].get("loop_from")
		var knelt := int(lf) if lf != null else int(_anim["meta"]["frames"]) - 1
		var u := t / BurningBody.RISE if t < BurningBody.RISE else 1.0 - (t - BurningBody.RISE - BurningBody.FLAIL) / BurningBody.KNEEL
		_idx = roundi(lerpf(float(knelt), 0.0, clampf(u, 0.0, 1.0)))
		return sin(t * 30.0) * 0.04
	if t < BurningBody.DOWN:
		_anim = _anims["colpito"]
		var n := int(_anim["meta"]["frames"])
		var f := int((t - BurningBody.RISE) * float(_anim["meta"]["fps"]) * FLAIL_SPEED) % maxi(1, 2 * n - 2)
		_idx = f if f < n else 2 * n - 2 - f
		return sin(t * 19.0) * 0.08 + sin(t * 7.0) * 0.05
	if not _anims.has("crollo"):
		_anim = _anim_named(["ferito", "guardia"])
		_idx = int(_anim["meta"]["frames"]) - 1
		return 0.0
	_anim = _anims["crollo"]
	var fps: float = float(_anim["meta"]["fps"])
	var frames := int(_anim["meta"]["frames"])
	var first := roundi(BLEED_SKIP * fps)
	var speed := float(frames - first) / fps / BurningBody.FALL * 0.6   # the fall itself is the first part of the clip
	_idx = mini(first + int((t - BurningBody.DOWN) * fps * maxf(speed, 1.0)), frames - 1)
	# Still writhing a little while the flames are high.
	return sin(t * 11.0) * 0.015 * clampf(1.0 - (t - BurningBody.DOWN - BurningBody.FALL) / 2.0, 0.0, 1.0)


## The dragon's other finishers ("finish_c": "crush", "finish_b": "eat"): flattened under its foot,
## he stays there squashed in his blood (the troll's finisher's last frame, the same knight, cut out:
## assets/characters/monsters/drago/_schiacciato); or gone into its jaws (the game adds the blood).
## Two of them: the two-handed knight's (troll/esecuzione) and the one with a shield's
## (troll/esecuzione_1mano), each the same knight as the one crushed.
const CORPSES := {false: ["res://assets/characters/monsters/drago/_schiacciato/corpo.png", Vector2(250.0, 104.0)],
	true: ["res://assets/characters/monsters/drago/_schiacciato/corpo_1mano.png", Vector2(237.0, 86.0)]}   # [file, its middle on the ground (its pixels): where he knelt]
## The troll's finisher's blood as it lands (its "blood": [frame after the blow, x, y, amount],
## here in the corpse's pixels), the same for both: it bursts out of him three times.
const CORPSE_BLOOD := {false: [[0, 243.0, 48.0, 220], [2, 288.0, 2.0, 160], [6, 265.0, -65.0, 120]],
	true: [[0, 255.0, 26.0, 220], [2, 300.0, -20.0, 160], [6, 277.0, -87.0, 120]]}
const CORPSE_SCALE := 0.885                # its pixels in his: the troll's film (340 high in 480 px) over his (240 in 300)
static var _corpse_tex := {}


## Read once, ahead (prefetch_burn): read from disk as the paw came down, that frame stuttered.
static func _corpse_texture(one_hand: bool) -> Texture2D:
	if not _corpse_tex.has(one_hand):
		var img := ResFile.image(str(CORPSES[one_hand][0]))
		_corpse_tex[one_hand] = ImageTexture.create_from_image(img) if img != null else null
	return _corpse_tex[one_hand]


## Where and when the blood bursts out of the crushed knight (CORPSE_BLOOD): [seconds, global, amount].
func crush_blood() -> Array:
	var out := []
	if _corpse == null:
		return out
	for b: Array in CORPSE_BLOOD[_shield_set()]:
		out.append([float(b[0]) / 24.0, _corpse.to_global(Vector2(b[1], b[2]) + _corpse.offset), int(b[3])])
	return out


## A knight with a shield (sword, axe or mace), not the two-handed sword.
func _shield_set() -> bool:
	return _set_dir != SPRITE_DIR


func crush() -> void:
	_crush_t = 0.0
	var tex := _corpse_texture(_shield_set())
	if tex == null:
		return
	_corpse = Sprite2D.new()
	_corpse.texture = tex
	_corpse.centered = false
	_corpse.offset = -(CORPSES[_shield_set()][1] as Vector2)
	# In the troll's film he faced the troll on his left and fell away from it: here forward is +x.
	_corpse.scale = Vector2(-CORPSE_SCALE, CORPSE_SCALE)
	_corpse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Painted, lit and coloured as he was (his own material, knight_tint.gdshader): not a crisp cut-out
	# on the painting. Only what his frames set one by one is put back to rest.
	var mat := (_sprite.material as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("crop", Vector4.ZERO)
	mat.set_shader_parameter("flash", 0.0)
	mat.set_shader_parameter("cut_mode", 0)
	mat.set_shader_parameter("rage", 0.0)
	mat.set_shader_parameter("ghost", Vector2.ONE)
	mat.set_shader_parameter("set_grade", Vector3.ONE)   # the troll's film, not his set's frames
	mat.set_shader_parameter("flip_x", -1.0)             # mirrored (its scale)
	# His cloth is painted blue in the troll's films: his colour, as devour.gd puts it there (the
	# one-handed film's tabard full and brighter, the other's plume washed out).
	var c := tint_color()
	var cloth := Color(c.r * 1.3, c.g * 1.3, c.b * 1.3) if _shield_set() else c.lerp(Color.WHITE, 0.4)
	mat.set_shader_parameter("plume", Vector4(cloth.r, cloth.g, cloth.b, 1.0))
	_corpse.material = mat
	_corpse.light_mask = _sprite.light_mask
	_flip.add_child(_corpse)
	# It stays where he knelt: left on the ground beside him (sorted with the others), not carried
	# along when his body is pushed after the blow.
	var at := _corpse.global_transform
	_flip.remove_child(_corpse)
	get_parent().add_child(_corpse)
	_corpse.global_transform = at
	_sprite.visible = false
	_shadow.visible = false


func swallowed() -> void:
	eaten = true
	visible = false


## What this monster's finisher now does to the knight: monsters.gd "finish", or for its second and
## third finisher "finish_b" and "finish_c" (FighterSim.finish).
func finish_kind() -> String:
	if monster.is_empty():
		return ""
	var info := Monsters.info(monster)
	var first := str(info.get("finish", ""))
	if _finish_n == 1:
		return str(info.get("finish_b", first))
	if _finish_n == 2:
		return str(info.get("finish_c", first))
	return first


## A monster whose finisher burns the knight (monsters.gd "finish": "burn").
func burns() -> bool:
	return finish_kind() == "burn"


## A fire-breathing monster (monsters.gd "fire", arena_fire.gd): where its flames pour out now, in
## its drawing's space, at what angle and size; {} while its mouth pours none (clip "fire" frames).
func fire_now() -> Dictionary:
	var f := mouth_now()
	if f.is_empty():
		return {}
	var r: Array = (_anim["meta"] as Dictionary)["fire"]
	if _idx < int(r[0]) or _idx > int(r[1]):
		return {}
	return f


## Where the mouth is in this frame of a clip that has "mouth" points, fire or not (so a dying jet
## still follows the head as it closes the jaws), or {}.
func mouth_now() -> Dictionary:
	if _anim.is_empty() or _sprite == null:
		return {}
	var meta: Dictionary = _anim["meta"]
	if not meta.has("fire") or not meta.has("mouth"):
		return {}
	var m: Array = meta["mouth"][clampi(_idx, 0, (meta["mouth"] as Array).size() - 1)]
	return {"at": _sprite.position + Vector2(float(m[0]), float(m[1])),
		"angle": deg_to_rad(float(meta.get("fire_angle", 30.0))), "size": float(meta.get("fire_size", 1.0))}


## A monster that eats the knight it finishes (devour.gd), or a knight's film: both are in it.
func devours() -> bool:
	if _film_on:
		return true
	return not monster.is_empty() and _anims.has("esecuzione") and Monsters.info(monster).get("finish", "") == "devour"


## Its film is still running (not just holding its last frame).
func devouring() -> bool:
	if not devours() or _finish_t < 0.0:
		return false
	var meta: Dictionary = _anims["esecuzione"]["meta"]
	return _finish_t < float(int(meta["frames"])) / float(meta["fps"])


## How far into its finisher a monster is, -1 when it is not in one.
## How long this monster backs away before its finisher (the Testimone's from afar: monsters.gd
## "exec_b", FighterSim.exec_back), 0 for any other.
func exec_back() -> float:
	if monster.is_empty():
		return _exec_back if _film_on else 0.0
	if _finish_n != 1:
		return 0.0
	var b: Array = Monsters.info(monster).get("exec_b", [])
	return float(b[3]) if b.size() > 3 else 0.0


func finish_time() -> float:
	return _finish_t


## Its finisher is still on screen (the execution, then its clip to the end: the dragon chewing).
func finishing() -> bool:
	if state == FighterSim.State.EXECUTING:
		return true
	if _finish_t < 0.0:
		return false
	return devouring() if devours() else true


func tint_color() -> Color:
	return PALETTE[maxi(color_index, 0) % PALETTE.size()]


func body_sprite() -> Sprite2D:
	return _sprite


## A clip by name, or the guard if the set has none.
func clip(anim_name: String) -> Dictionary:
	return _anim_named([anim_name, "guardia"])


## Cuts the head off the current frame and returns it as a flying sprite (global coords).
## The body keeps the same frame, headless, until it topples.
func decapitate(effects: Node) -> Node2D:
	_frozen = true
	_headless = true
	var rect: Rect2i = _anim["rects"][_idx]
	var box := _head_box()
	var tex := Vector2(float(_anim["meta"]["size"][0]), float(_anim["meta"]["size"][1]))
	var uv := Vector4(box.position.x / tex.x, box.position.y / tex.y, box.end.x / tex.x, box.end.y / tex.y)
	var mat := _sprite.material as ShaderMaterial
	mat.set_shader_parameter("cut_rect", uv)
	mat.set_shader_parameter("cut_mode", 1)

	# The head sprite shows the region above the neck (the plume can trail behind the box);
	# the shader keeps only the head pixels. It spins around the helm, not the region.
	var region := Rect2(rect.position.x, box.position.y, box.end.x - rect.position.x, box.size.y)
	var head := FlyingHead.new()
	head.texture = _sprite.texture
	head.region_enabled = true
	head.region_rect = Rect2(region.position - Vector2(_crop_at()), region.size)
	head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.material = mat.duplicate()
	(head.material as ShaderMaterial).set_shader_parameter("cut_mode", 2)
	head.offset = region.get_center() - box.get_center()
	head.position = _sprite.to_global(box.get_center() - _anchor())
	head.scale = Vector2(scale.x * facing, scale.y)
	head.velocity = Vector2(-facing * randf_range(140, 260), -randf_range(520, 680))   # flies away from the blade
	head.spin = -facing * randf_range(7.0, 11.0)
	head.ground_y = position.y + randf_range(-6, 10)
	head.effects = effects
	return head


## Head box (texture px) on the current frame. Seen from the side, the visor is the part
## of the helm that sticks out furthest forward; the neck sits a fixed helm-height below
## its tip. The box spans one helm-width back from the visor, so the cape and pauldron that
## rise behind the head stay on the body. Plume pixels above the neck go with the head.
func _head_box() -> Rect2:
	var rect: Rect2i = _anim["rects"][_idx]
	var h := float(rect.size.y)
	var fallback := Rect2(rect.position.x, rect.position.y, rect.size.x, h * HEAD_FRACTION)
	var img: Image = (_sprite.texture as Texture2D).get_image()
	if img == null:
		return fallback
	if img.is_compressed():
		img.decompress()
	var visor_y := -1
	var visor_x := -1
	for y in range(rect.position.y + int(h * 0.05), rect.position.y + int(h * 0.3)):
		var r := _main_run_right(img, y, rect, _crop_at())
		if r > visor_x:
			visor_x = r
			visor_y = y
	if visor_y < 0:
		return fallback
	var neck := float(visor_y) + h * 0.15
	var x0 := float(visor_x) - h * 0.19
	return Rect2(x0, rect.position.y, float(visor_x + 5) - x0, neck - rect.position.y)


## Right edge of the widest opaque run on a row (-1 if the row is empty).
func _main_run_right(img: Image, y: int, rect: Rect2i, at: Vector2i) -> int:
	var best_len := 0
	var best_right := -1
	var start := -1
	for x in range(rect.position.x, rect.end.x + 1):
		var solid := x < rect.end.x and img.get_pixel(x - at.x, y - at.y).a > 0.5
		if solid and start < 0:
			start = x
		elif not solid and start >= 0:
			if x - start > best_len:
				best_len = x - start
				best_right = x - 1
			start = -1
	return best_right


## Where the neck is now (global), for the blood fountain.
func neck_global() -> Vector2:
	var box := _head_box()
	return _sprite.to_global(Vector2(box.get_center().x, box.end.y) - _anchor())


## Where the mouth is (global), for the breath that smokes in the cold (WeatherFX): `at` is its
## place in the frame, share of the width from the back and of the height from the top.
func mouth_global(at: Vector2) -> Vector2:
	var rect: Rect2i = _anim["rects"][_idx]
	return _sprite.to_global(Vector2(rect.position.x + rect.size.x * at.x, rect.position.y + rect.size.y * at.y) - _anchor())


## Where the chest is (global), for drips while kneeling.
func chest_global() -> Vector2:
	var rect: Rect2i = _anim["rects"][_idx]
	return _sprite.to_global(Vector2(rect.position.x + rect.size.x * 0.6, rect.position.y + rect.size.y * 0.5) - _anchor())


func _reset_body() -> void:
	_headless = false
	_frozen = false
	(_sprite.material as ShaderMaterial).set_shader_parameter("cut_mode", 0)


## A monster with "rage" (monsters.gd, game.gd _rage) under half its life: a red glow pulses on its
## edges, so the player sees it is now faster and strikes more often. Fades in over half a second.
func _show_rage(f: Dictionary, delta: float) -> void:
	if monster.is_empty() or not Monsters.info(monster).has("rage"):
		return
	var on := hp > 0.0 and hp < float(f.get("max_hp", FighterSim.MAX_HP)) * 0.5
	_rage = move_toward(_rage, 1.0 if on else 0.0, delta * 2.0)
	var pulse := 0.7 + 0.3 * sin(_time * 5.0)
	if str(Monsters.info(monster).get("rage_look", "")) == "spettrale":
		_spectral_smoke(delta)
		return
	(_sprite.material as ShaderMaterial).set_shader_parameter("rage", _rage * pulse)


## Charging a heavy blow (FighterSim CHARGE): the ember aura grows until the blow is ready
## (CHARGE_MIN), flashes then, and pulses on; near CHARGE_MAX, when it goes off by itself, it
## trembles. As the heavy blow comes down (ACTIVE), dust blows out from the feet.
func _show_charge(old_state: int, old_attack: String, delta: float) -> void:
	var h := _stored_px * absf(scale.y)
	var chest := global_position + Vector2(0, -h * 0.55)
	var charging := state == FighterSim.State.CHARGE and _gone < 0.5
	var k := clampf(anim_t / FighterSim.CHARGE_MIN, 0.0, 1.0) if charging else 0.0
	var ready := charging and anim_t >= FighterSim.CHARGE_MIN
	if ready and not _charge_ready:
		_charge_kick = 1.0
		_ready_ring = 0.0
	_charge_ready = ready
	_charge = move_toward(_charge, k, delta * (5.0 if charging else 3.0))
	_charge_kick = maxf(0.0, _charge_kick - delta * 3.5)
	if _ready_ring >= 0.0:
		_ready_ring += delta
		if _ready_ring > 0.4:
			_ready_ring = -1.0
	var late := smoothstep(0.7, 1.0, anim_t / FighterSim.CHARGE_MAX) if charging else 0.0
	var beat := 0.8 + 0.2 * sin(_time * (7.0 + 14.0 * late))
	(_sprite.material as ShaderMaterial).set_shader_parameter("charge", _charge * beat + _charge_kick * 0.7)
	_tremble = randf_range(-1.0, 1.0) * late * 4.0   # about to go off: it trembles
	# Embers drawn in from round it, more as the charge grows.
	if charging:
		var rate := delta * (16.0 + 50.0 * k)
		for i in int(rate) + (1 if randf() < fmod(rate, 1.0) else 0):
			var a := randf() * TAU
			_embers.append({"from": Vector2(cos(a), sin(a) * 1.2) * h * randf_range(0.4, 0.62),
				"life": randf_range(0.35, 0.6), "age": 0.0, "spin": randf_range(-1.2, 1.2), "r": randf_range(1.8, 3.4)})
	for e: Dictionary in _embers:
		e["age"] = float(e["age"]) + delta
		e["at"] = chest
	_embers = _embers.filter(func(e: Dictionary) -> bool: return float(e["age"]) < float(e["life"]))
	# The heavy blow coming down: dust blows out along the floor from the feet.
	if state == FighterSim.State.ACTIVE and attack == "pesante" \
			and not (old_state == FighterSim.State.ACTIVE and old_attack == "pesante"):
		var feet := global_position
		for i in 22:
			var side := -1.0 if i % 2 == 0 else 1.0
			var sp := randf_range(0.25, 0.9) * h
			_dust.append({"p": feet + Vector2(side * randf_range(0.0, 0.1) * h, randf_range(-0.03, 0.02) * h),
				"v": Vector2(side * sp, -randf_range(0.02, 0.18) * h), "r": randf_range(0.04, 0.08) * h,
				"life": randf_range(0.55, 0.95), "age": 0.0})
	for d: Dictionary in _dust:
		d["age"] = float(d["age"]) + delta
		d["v"] = (d["v"] as Vector2) * exp(-3.5 * delta)   # the air stops it
		d["p"] = (d["p"] as Vector2) + (d["v"] as Vector2) * delta
		d["r"] = float(d["r"]) * (1.0 + 1.1 * delta)
	_dust = _dust.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))


## Behind it, while charging: a warm haze round the body (one soft radial gradient, no rings).
static var _haze: GradientTexture2D = null


func _draw_charge_back() -> void:
	var glow := _charge + _charge_kick * 0.6
	if glow <= 0.01:
		return
	if _haze == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.35))
		_haze = GradientTexture2D.new()
		_haze.gradient = g
		_haze.fill = GradientTexture2D.FILL_RADIAL
		_haze.fill_from = Vector2(0.5, 0.5)
		_haze.fill_to = Vector2(1.0, 0.5)
		_haze.width = 128
		_haze.height = 128
	var h := _stored_px * absf(scale.y)
	_fx_back.draw_set_transform_matrix(_fx_back.get_global_transform().affine_inverse())
	var c := global_position + Vector2(0, -h * 0.42)
	var size := Vector2(h * 0.75, h * 1.0) * (0.85 + 0.2 * glow)
	var beat := 0.85 + 0.15 * sin(_time * 7.0)
	_fx_back.draw_texture_rect(_haze, Rect2(c - size * 0.5, size), false, Color(EMBER, 0.3 * glow * beat))


## In front, while charging: the embers drawn in to the chest, and the ring as the blow comes ready.
func _draw_charge_front() -> void:
	if _embers.is_empty() and _ready_ring < 0.0:
		return
	_fx_front.draw_set_transform_matrix(_fx_front.get_global_transform().affine_inverse())
	for e: Dictionary in _embers:
		var u := float(e["age"]) / float(e["life"])
		var pull := u * u   # slow at first, then sucked in
		var off: Vector2 = (e["from"] as Vector2).rotated(float(e["spin"]) * u) * (1.0 - pull)
		var at: Vector2 = (e.get("at", global_position) as Vector2) + off
		var a := sin(u * PI)
		_fx_front.draw_circle(at, float(e["r"]) * 2.2, Color(EMBER, 0.25 * a))
		_fx_front.draw_circle(at, float(e["r"]), Color(1.0, 0.62, 0.22, 0.95 * a))
		_fx_front.draw_circle(at, float(e["r"]) * 0.45, Color(1.0, 0.9, 0.6, a))
	if _ready_ring >= 0.0:
		var h := _stored_px * absf(scale.y)
		var u := _ready_ring / 0.4
		var c := global_position + Vector2(0, -h * 0.5)
		var r := h * (0.14 + 0.26 * sqrt(u))
		_fx_front.draw_arc(c, r, 0.0, TAU, 48, Color(EMBER, 0.25 * (1.0 - u)), 14.0 * (1.0 - u) + 2.0, true)
		_fx_front.draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 0.7, 0.3, 0.75 * (1.0 - u)), 4.0 * (1.0 - u) + 1.0, true)


## The dust of a heavy blow: soft puffs the colour of the arena's floor.
func _draw_dust() -> void:
	if _dust.is_empty():
		return
	_dust_node.draw_set_transform_matrix(_dust_node.get_global_transform().affine_inverse())
	var floor_col: Color = _scene_light.get("floor", Color(0.45, 0.4, 0.34))
	var col := floor_col.lightened(0.3)
	for d: Dictionary in _dust:
		var u := float(d["age"]) / float(d["life"])
		var a := (1.0 - u) * smoothstep(0.0, 0.12, u) * 0.3
		var p: Vector2 = d["p"]
		var r := float(d["r"])
		for i in 3:
			_dust_node.draw_circle(p, r * (1.0 - 0.25 * float(i)), Color(col, a * (0.5 + 0.25 * float(i))))


## The Witness raging (monsters.gd "rage_look" "spettrale"): instead of the red glow, pale spectral
## smoke rises off its whole figure and trails back (drawn in _draw_overlay, in screen space).
func _spectral_smoke(delta: float) -> void:
	var h := _stored_px * absf(scale.y)
	var feet := global_position
	var n := 0
	if _rage > 0.0 and _gone < 0.9 and state != FighterSim.State.DEAD:
		n = int(delta * 40.0 * _rage) + (1 if randf() < fmod(delta * 40.0 * _rage, 1.0) else 0)
	for i in n:
		var up := randf_range(0.0, 0.9)
		var wide := h * 0.17 * (1.0 - up * 0.5)
		_wisps.append({"p": feet + Vector2(randf_range(-wide, wide) - facing * h * 0.05, -h * up),
			"v": Vector2(-facing * randf_range(15.0, 45.0), -randf_range(25.0, 60.0)) * h / 370.0,
			"r": randf_range(0.07, 0.13) * h, "life": randf_range(1.0, 1.8), "age": 0.0})
	for w: Dictionary in _wisps:
		w["age"] = float(w["age"]) + delta
		w["p"] = (w["p"] as Vector2) + (w["v"] as Vector2) * delta
	_wisps = _wisps.filter(func(w: Dictionary) -> bool: return float(w["age"]) < float(w["life"]))


## The smoke: the Witness's black, behind it (on _aura); a charred knight's grey, in front of him
## (on _overlay).
func _draw_wisps() -> void:
	if monster.is_empty() or _wisps.is_empty():
		return
	_puffs_on(_aura, WISP, 0.07)


func _puffs_on(node: Node2D, col: Color, alpha: float) -> void:
	node.draw_set_transform_matrix(node.get_global_transform().affine_inverse())
	for w: Dictionary in _wisps:
		var u := float(w["age"]) / float(w["life"])
		var a := sin(u * PI) * alpha * (1.0 - _gone)
		var r := float(w["r"]) * (0.6 + 1.0 * u)
		# Many faint rings, denser inward: a puff with no edge.
		for i in 6:
			node.draw_circle(w["p"], r * (1.0 - i * 0.14), Color(col, a))


const ROOT_DARK := Color("140c05")
const ROOT_MID := Color("2c1b0c")
const ROOT_LIGHT := Color("4a3017")
const ROOT_GROW := 0.55   # seconds for the roots to shoot up and coil round him
const ROOT_TIGHT := 0.8   # by then they have cinched tight on him
const ROOT_FREE := 0.5    # seconds for them to loosen, snap and sink back once he is free
## [phase, turns, top (share of his height), radius (share), thickness (share), delay (s)] of each root.
const ROOTS := [[0.3, 1.3, 0.70, 0.075, 0.050, 0.00], [2.4, 1.0, 0.55, 0.085, 0.056, 0.05],
	[4.2, 1.5, 0.48, 0.070, 0.042, 0.12], [1.2, 0.8, 0.32, 0.090, 0.048, 0.02],
	[5.3, 1.2, 0.72, 0.065, 0.036, 0.18], [3.3, 1.6, 0.78, 0.080, 0.032, 0.26]]


## Where his legs stand from his anchor, as a share of his height (measured on the guard's first
## frame: the one-handed sets are anchored on the back foot, the two-handed one on the front foot).
func _legs_share() -> float:
	return 0.125 if WEAPON_DIRS.values().has(_set_dir) else -0.127


func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)


## Held by the horned one's roots (FighterSim.ROOTED): roots burst out of the ground and wind up round
## him, tip first, loose at first then cinching tight; while they hold they squeeze in slow pulses.
## Let go (free >= 0, seconds since), they loosen, snap and sink back into the earth.
## Drawn, not filmed (as the coils of its finisher): each root a helix round him, thick at the
## ground, the turns behind him darker and thinner.
func _draw_roots(t: float, free: float, splinters_only := false) -> void:
	var h := _stored_px * scale.y           # his height on screen
	var cx := facing * h * _legs_share()     # his legs, from his position
	if splinters_only:
		_draw_root_splinters(h, cx, free)
		return
	var out := _ease_out(free / ROOT_FREE) if free >= 0.0 else 0.0   # 0 holding .. 1 gone
	var tight := _ease_out(t / ROOT_TIGHT)
	var squeeze := 0.5 + 0.5 * sin(_time * 4.0)                      # slow pulses as they grip
	var loose := 1.0 + 0.55 * (1.0 - tight) - 0.06 * squeeze * tight * (1.0 - out) + 1.1 * out
	var strain := sin(_time * 23.0) * 1.2 * tight * (1.0 - out)
	# Earth thrown up round his feet: bursts up at once, sinks back when he is free.
	var burst := _ease_out(t / 0.15) * (1.0 - out)
	if burst > 0.01:
		var mound := PackedVector2Array()
		for i in 14:
			var a := TAU * float(i) / 14.0
			var r := (1.0 + 0.18 * sin(float(i) * 2.7)) * (0.6 + 0.4 * burst)
			mound.append(Vector2(cx + cos(a) * h * 0.17 * r, -2.0 + sin(a) * h * 0.035 * r - (h * 0.02 * burst if sin(a) < 0.0 else 0.0)))
		_overlay.draw_colored_polygon(mound, ROOT_DARK)
	for root: Array in ROOTS:
		var length := _ease_out((t - float(root[5])) / (ROOT_GROW - float(root[5])))   # tip first
		length *= 1.0 - out
		if length <= 0.01:
			continue
		var top := float(root[2]) * h * (1.0 - 0.5 * out)
		var rad := float(root[3]) * h * loose
		var thick := float(root[4]) * h
		var steps := 22
		var last := int(ceil(length * float(steps)))
		var prev := Vector2.ZERO
		for i in last + 1:
			var k := minf(float(i) / float(steps), length)
			var ang := float(root[0]) + k * float(root[1]) * TAU
			var wob := 1.0 + 0.3 * sin(k * 9.0 + float(root[0]) * 3.0)   # gnarled, not a spring
			# The growing tip whips round wider before it settles on him.
			var whip := 1.0 + 0.5 * clampf(1.0 - (length - k) * 6.0, 0.0, 1.0) * (1.0 - tight)
			var pt := Vector2(cx + cos(ang) * rad * wob * whip * (0.85 + 0.35 * k) + strain * k,
				-top * k * (1.0 + 0.12 * sin(k * 6.0 + float(root[0]))) + sin(ang) * rad * 0.25)
			var front := sin(ang) > 0.0   # the half of the turn in front of him
			# Behind him it shows only past his sides: there his body hides it.
			if i > 0 and (front or absf(cos(ang)) > 0.75):
				var taper := clampf((length - k) * 8.0, 0.25, 1.0)   # pointed at the tip
				var width := lerpf(thick, thick * 0.25, k) * (1.0 if front else 0.7) * taper
				_overlay.draw_line(prev, pt, ROOT_DARK, width + 2.0)
				_overlay.draw_line(prev, pt, ROOT_MID if front else ROOT_DARK, width)
				if front:
					_overlay.draw_line(prev + Vector2(0, -width * 0.25), pt + Vector2(0, -width * 0.25), ROOT_LIGHT, width * 0.3)
			prev = pt
	# Rootlets sticking out of the earth round him.
	var stub := _ease_out((t - 0.1) / 0.3) * (1.0 - out)
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x0 := cx + side * h * (0.12 + 0.05 * float(i / 2))
		var tip := Vector2(x0 + side * h * 0.05, -h * (0.07 + 0.03 * float(i % 3)) * stub)
		_overlay.draw_line(Vector2(x0, -1.0), Vector2(x0 + side * h * 0.01, tip.y * 0.6), ROOT_DARK, h * 0.014)
		_overlay.draw_line(Vector2(x0 + side * h * 0.01, tip.y * 0.6), tip, ROOT_DARK, h * 0.007)
	if free >= 0.0:
		_draw_root_splinters(h, cx, free)


## Snapped (free: seconds since he got loose): splinters of root thrown off him, falling, and the
## earth they came out of sinking back. Over his next pose, so also after the film of the roots.
func _draw_root_splinters(h: float, cx: float, free: float) -> void:
	var sink := 1.0 - _ease_out(free / ROOT_FREE)
	if sink > 0.01:
		var mound := PackedVector2Array()
		for i in 14:
			var a := TAU * float(i) / 14.0
			var r := (1.0 + 0.18 * sin(float(i) * 2.7)) * (0.6 + 0.4 * sink)
			mound.append(Vector2(cx + cos(a) * h * 0.17 * r, -2.0 + sin(a) * h * 0.035 * r))
		_overlay.draw_colored_polygon(mound, Color(ROOT_DARK, sink))
	for i in 14:
		var a := float(i) * 2.39
		var x := cx + cos(a) * h * 0.08 + cos(a) * h * 0.5 * free
		var y0 := -h * (0.08 + 0.09 * float(i % 6))   # off his legs up to his chest, where they bound him
		var y := y0 - h * 0.6 * free + h * 2.4 * free * free
		if y > 0.0:
			continue
		var spin := a + free * (8.0 + float(i))
		var piece := h * (0.02 + 0.008 * float(i % 3))
		var d := Vector2(cos(spin), sin(spin)) * piece
		_overlay.draw_line(Vector2(x, y) - d, Vector2(x, y) + d, ROOT_DARK, h * 0.02)
		_overlay.draw_line(Vector2(x, y) - d, Vector2(x, y) + d, ROOT_MID, h * 0.012)


func _draw_overlay() -> void:
	if monster.is_empty() and not _wisps.is_empty():
		_puffs_on(_overlay, CHAR_SMOKE, 0.06)
	_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / scale)
	var top := -_stored_px * scale.y - 22.0
	if state == FighterSim.State.DEAD:
		return
	var filmed := _anims.has(ROOT_CLIP)   # the film binds him; drawn roots only without one
	if state == FighterSim.State.ROOTED and not filmed:
		_draw_roots(anim_t, -1.0)
	elif _root_free >= 0.0:
		_draw_roots(ROOT_TIGHT, _root_free, filmed)
	var label := Lingua.fighter(display_name) + (tr(" (tu)") if is_local else "")
	if state == FighterSim.State.DOWNED:
		# Time left before he collapses on his own.
		var left := clampf(1.0 - anim_t / FighterSim.DOWN_TIME, 0.0, 1.0)
		_overlay.draw_rect(Rect2(-40, top + 12, 80, 6), Color(0, 0, 0, 0.6))
		_overlay.draw_rect(Rect2(-40, top + 12, 80 * left, 6), Color(0.75, 0.1, 0.08))
	if Engine.get_meta("riprese", false) or not monster.is_empty() or display_name.is_empty():   # filming the trailer: no names over the fighters; a monster or an enemy knight has only its health bar there (hud.gd)
		return
	Ink.label(_overlay, Vector2(0, top), label, 19.0, Color("f0e2b8"))   # the same names as on the map
	if is_local:
		var col: Color = PALETTE[maxi(color_index, 0) % PALETTE.size()]
		_overlay.draw_colored_polygon(PackedVector2Array([Vector2(-6, top + 6), Vector2(6, top + 6), Vector2(0, top + 13)]), col)
