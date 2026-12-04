extends Node2D
const ResFile = preload("res://scripts/res_file.gd")
## A fighter's sounds, built from CC0 libraries (docs/suoni_candidati.md): each monster's and the knight's.
## assets/characters/monsters/<id>/suoni/<name>.ogg; "name_1", "name_2"... are variants.
## Names: colpo and colpo_forte (the swing), carica_forte (holding a heavy blow), passo, verso (idle),
## and, heard from the arena's events: colpito, a_terra (beaten, he drops to his knees), parata, impatto and impatto_forte (my blade lands on a
## monster), morte (bled out), esecuzione and esecuzione_colpo (a monster's finisher: roar, then blow),
## agonia, gorgoglio and stritolato (the knight in a monster's finisher: game.gd EXEC_VOICE),
## carica (a monster's voice as its wind-up starts), schivata (a dodge), guardia_rotta (his guard smashed).
## The knight's own: colpo_<weapon> and impatto_<weapon> stand in for colpo and impatto when his
## weapon has them (axe, mace, two-handed sword), parata_scudo for parata when he holds a shield.
## Every monster has the whole set (tools/suoni_scontri.py, from Sonniss). A missing sound is silence.

const FighterSim = preload("res://scripts/fighter_sim.gd")
const Monsters = preload("res://scripts/monsters.gd")

const GROWL_EVERY := Vector2(4.0, 8.0)   # seconds between two idle growls
const PITCH_SPREAD := 0.06               # so that repeats do not sound stamped
const HEARD_TO := 3000.0                 # px
const SWING_LEAD := 0.12                 # s: the whoosh starts this long before the blade lands

## Loaded sounds, by folder: name -> Array of streams
static var _banks: Dictionary = {}
var _bank: Dictionary = {}
var _body: AudioStreamPlayer2D           # one thing at a time: a new one cuts the last
var _feet: AudioStreamPlayer2D
var _hit: AudioStreamPlayer2D            # what lands: hits, parries, executions
var _swish: AudioStreamPlayer2D          # the swing, so it does not cut the voice
var _swung := false                     # this wind-up already whooshed
var finisher_only := false              # a monster, for now: only its finisher on the knight
var weapon := ""                        # the knight's weapon (WorldSim.WEAPONS): its own swing and blow
var shield := false                     # the knight parries on wood and iron, not on his blade
var slow := 1.0                         # the fighter's attack slowness (FighterSim.timing)
var _state: int = FighterSim.State.IDLE
var _growl_in: float = 1.5


static func load_bank(dir_path: String) -> Dictionary:
	if _banks.has(dir_path):
		return _banks[dir_path]
	var bank := {}
	_banks[dir_path] = bank
	if not DirAccess.dir_exists_absolute(dir_path):
		return bank
	for file in ResFile.list(dir_path):
		if file.get_extension() != "ogg":
			continue
		var stream := ResFile.ogg(dir_path + file)
		if stream == null:
			continue
		var name := file.get_basename()
		var tail := name.get_slice("_", name.get_slice_count("_") - 1)
		if tail.is_valid_int():
			name = name.trim_suffix("_" + tail)
		if not bank.has(name):
			bank[name] = []
		(bank[name] as Array).append(stream)
	return bank


func setup(kind: String) -> void:
	_bank = load_bank(Monsters.ART_DIR + kind + "/suoni/")


## Any folder of sounds with the same names (the knight's: assets/characters/knight_sprites/suoni/).
func setup_dir(dir_path: String) -> void:
	_bank = load_bank(dir_path)


func _ready() -> void:
	_body = AudioStreamPlayer2D.new()
	_feet = AudioStreamPlayer2D.new()
	_hit = AudioStreamPlayer2D.new()
	_swish = AudioStreamPlayer2D.new()
	for p: AudioStreamPlayer2D in [_body, _feet, _hit, _swish]:
		p.max_distance = HEARD_TO
		p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
		p.position.y = -120.0
		add_child(p)


## Called every frame. `restarted`: the same state began again (a second hit in a row).
## Only the swing and the charge follow the fighter's state: the swing starts SWING_LEAD before the
## blade reaches its hit frame, so the whoosh peaks with it. Everything that lands (hits, parries,
## executions, death) comes from the arena's events (game.gd) through hear(), at the moment the
## sparks and the blood appear.
func follow(state: int, attack: String, t: float, restarted: bool, standing: bool, delta: float) -> void:
	if finisher_only:
		return
	var was := _state
	_state = state
	if state != was or restarted:
		_entered(state, was, attack)
	if state == FighterSim.State.WINDUP and not _swung:
		var windup := float(FighterSim.timing(attack, slow)["windup"])
		if t >= windup - SWING_LEAD:
			_swing(attack)
	if state != FighterSim.State.IDLE or not standing:
		return
	_growl_in -= delta
	if _growl_in <= 0.0 and not _body.playing:
		_growl_in = randf_range(GROWL_EVERY.x, GROWL_EVERY.y)
		play("verso")


func _entered(state: int, _was: int, attack: String) -> void:
	match state:
		FighterSim.State.WINDUP:
			_swung = false
			play("carica")
		FighterSim.State.CHARGE:
			play("carica_forte")
		FighterSim.State.DODGE:
			play("schivata", _feet)   # the knight's roll (a monster without one: silence)
		FighterSim.State.ACTIVE:
			if not _swung:   # a wind-up shorter than the lead
				_swing(attack)


func _swing(attack: String) -> void:
	_swung = true
	if attack == "spallata":
		return   # a shoulder, not a blade: the hit says it
	play("colpo_forte" if Monsters.CLIP_FOR.get(attack, "") == "attacco_forte" else "colpo", _swish)


## A sound that lands (from an arena event): on its own player, so it does not cut the swing.
func hear(sound: String) -> void:
	play(sound, _hit)


func has(sound: String) -> bool:
	return _bank.has(sound)


func step() -> void:
	play("passo", _feet)


func play(sound: String, player: AudioStreamPlayer2D = null) -> void:
	sound = _own(sound)
	if not _bank.has(sound) or not is_inside_tree():
		return
	var p := player if player != null else _body
	p.stream = (_bank[sound] as Array).pick_random()
	p.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD) if sound != "esecuzione" else 1.0
	p.play()


## The knight's version of a sound, when his weapon or his shield has one.
func _own(sound: String) -> String:
	if sound == "parata" and shield and _bank.has("parata_scudo"):
		return "parata_scudo"
	if sound in ["colpo", "impatto"] and not weapon.is_empty() and _bank.has(sound + "_" + weapon):
		return sound + "_" + weapon
	return sound
