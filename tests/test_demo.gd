extends SceneTree
## The demo's map rules (scripts/demo.gd), headless:  godot --headless --path . -s tests/test_demo.gd

const WorldSim = preload("res://scripts/world_sim.gd")
const Demo = preload("res://scripts/demo.gd")

var _fails := 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fails += 1


func _init() -> void:
	var sim := WorldSim.new(7)
	sim.demo = true
	var p := sim.add_player(1, "Prova")
	_check(int(p["home"]) == WorldSim.DEMO_HOME, "the player starts at the Ruins' castle")
	_check(WorldSim.zone_at(p["pos"]) == WorldSim.DEMO_ZONE, "...inside the open zone")

	# Walking west and south for a long time: he stops at the Ruins' border.
	p["move"] = Vector2(-1, 1).normalized()
	var border := false
	for i in 1500:
		for e: Dictionary in sim.step(0.05):
			border = border or e["type"] == "demo_border"
		if int(p["state"]) != WorldSim.PState.FREE:
			break
	var open := WorldSim.demo_rect()
	_check(open.grow(1.0).has_point(p["pos"]), "he cannot leave the Ruins (%s)" % [p["pos"]])
	_check(border, "the border is reported")
	p["move"] = Vector2.ZERO

	# Taverns talk only of the Ruins' Seal.
	var zones := {}
	for i in 6:
		sim._rumour(p)
		for z: String in p["rumours"]:
			zones[z] = true
	_check(zones.keys() == [WorldSim.DEMO_ZONE], "rumours only about the open zone (%s)" % [zones.keys()])

	# The waiting knight comes only with the Seal, once.
	_check(sim.demo_boss_check(Demo.BOSS_NAME, Demo.BOSS_POS).is_empty(), "no knight before the Seal")
	(p["inv"]["stones"] as Array).append(WorldSim.DEMO_ZONE)
	var b := sim.demo_boss_check(Demo.BOSS_NAME, Demo.BOSS_POS)
	_check(not b.is_empty() and bool(b["still"]) and (b["pos"] as Vector2).distance_to(Demo.BOSS_POS) < 600.0, "the knight waits in the corner")
	_check(WorldSim.zone_at(Demo.BOSS_POS) == WorldSim.DEMO_ZONE and open.has_point(Demo.BOSS_POS) \
		and not sim.is_safe(Demo.BOSS_POS), "his corner is in the open zone, reachable, not a safe place")
	_check(sim.demo_boss_check(Demo.BOSS_NAME, Demo.BOSS_POS).is_empty(), "he comes only once")
	_check(not sim.is_protected(b), "he can be challenged")

	# Saved and loaded: he is still there; once beaten, he does not come back.
	var w = WorldSim.from_save(sim.save_data())
	w.demo = true
	_check(not w.demo_boss().is_empty() and bool(w.demo_boss()["still"]), "a saved game keeps him")
	sim.demo_won = true
	sim.remove_player(int(b["id"]))
	var w2 = WorldSim.from_save(sim.save_data())
	w2.demo = true
	_check(bool(w2.demo_won) and w2.demo_boss_check(Demo.BOSS_NAME, Demo.BOSS_POS).is_empty(), "beaten, he never comes back")

	# The full game: nothing of this.
	var full := WorldSim.new(7)
	var q := full.add_player(1, "Prova")
	(q["inv"]["stones"] as Array).append(WorldSim.DEMO_ZONE)
	_check(full.demo_boss_check(Demo.BOSS_NAME, Demo.BOSS_POS).is_empty(), "no waiting knight in the full game")
	print("ALL TESTS PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
