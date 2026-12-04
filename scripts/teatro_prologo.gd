extends "res://scripts/theatre.gd"
## A first trial of the theatre (env TEATRO=1) made only of pictures the game already has: the
## knight on the cliff looking at the far tower (the menu's picture), the four roads written on the
## map towards the Osservatorio, and the knight walking into a ruined hall where the light goes out
## and the Custode speaks (docs/KnightDay_Lore.md, section 12). About 47 seconds.


func _run() -> void:
	music("res://assets/audio/menu.ogg", -10.0)
	await _rupe()
	await _mappa()
	await _sala()


## The cliff: a slow push towards the tower while mist drifts by in front.
func _rupe() -> void:
	clear()
	var bg := picture("res://assets/ui/menu/sfondo.png", 3000.0, 1.08)
	glow(bg, Vector2(-1500, -560), 1100.0, Color(1.0, 0.55, 0.25, 0.22), 0.1, 0.5)
	glow(bg, Vector2(144, -504), 150.0, Color(1.0, 0.8, 0.4, 0.8), 0.35, 2.2)
	glow(bg, Vector2(144, -520), 40.0, Color(1.0, 0.95, 0.7, 0.9), 0.2, 4.0)
	var air := layer(2000.0)
	motes(air, Rect2(-1500, 200, 1900, 300), 45, Color(1.0, 0.55, 0.2, 0.9), 55.0, 9.0, 6.0)
	var far_mist := layer(1600.0)
	mist(far_mist, Vector2(200, 330), Vector2(3600, 520), Color(0.72, 0.7, 0.8, 0.4), 30.0, 3)
	var near_mist := layer(1200.0)
	mist(near_mist, Vector2(-500, 260), Vector2(2600, 560), Color(0.08, 0.08, 0.1, 0.75), -20.0, 7)
	set_post("grade_amount", 0.0)
	set_post("exposure", 1.0)
	set_post("flash", 0.0)
	set_post("fade", 1.0)
	post("fade", 0.0, 2.5)
	move(Vector3(120, -300, 900), 12.5)
	await wait(1.4)
	say("Al centro di Valdombra sorge l'Osservatorio.", 4.2)
	await wait(4.8)
	say("Da secoli, qualcosa lassù ci guarda.", 4.2)
	await wait(5.0)
	post("fade", 1.0, 1.3)
	await wait(1.4)


## The map: four roads written one after the other, all ending at the tower.
func _mappa() -> void:
	clear()
	var map := picture("res://assets/map/pergamena.png", 2000.0, 1.05)
	var c := Vector2(405, 270)
	var roads := [
		[Vector2(85, 55), Vector2(112, 100), Vector2(170, 140), Vector2(250, 175), Vector2(310, 205), Vector2(370, 235)],
		[Vector2(735, 55), Vector2(700, 95), Vector2(640, 140), Vector2(560, 175), Vector2(490, 205), Vector2(440, 235)],
		[Vector2(85, 460), Vector2(130, 400), Vector2(200, 335), Vector2(280, 295), Vector2(340, 275), Vector2(380, 262)],
		[Vector2(735, 460), Vector2(680, 410), Vector2(600, 350), Vector2(520, 300), Vector2(460, 275), Vector2(430, 262)],
	]
	var tower := glow(map, Vector2(405, 215) - c, 130.0, Color(1.0, 0.78, 0.35, 0.0), 0.3, 2.0)
	post("fade", 0.0, 1.5)
	move(Vector3(0, -120, 520), 12.0)
	await wait(0.8)
	say("Quattro casati. Quattro Sigilli.", 4.0)
	await wait(0.6)
	for r in roads:
		var pts := PackedVector2Array()
		for p in r:
			pts.append(Vector2(p) - c)
		var castle := glow(map, pts[0], 46.0, Color(1.0, 0.6, 0.3, 0.0), 0.4, 3.0)
		create_tween().tween_property(castle, "modulate:a", 0.8, 0.6)
		ink_route(map, pts, 3.2, Color(0.42, 0.05, 0.03, 0.92), 3.4, Color(1.0, 0.6, 0.25, 0.9))
		await wait(0.7)
	await wait(2.6)
	create_tween().tween_property(tower, "modulate:a", 1.0, 2.0)
	say("Una sola strada porta all'altare.", 4.0)
	await wait(4.4)
	post("flash", 1.0, 0.35)
	await wait(0.4)


## The hall: the knight walks in, the light goes out, and a voice speaks from nowhere.
func _sala() -> void:
	clear()
	cam = Vector3(-250, 0, 0)
	var bg := picture("res://assets/backgrounds/tana_rovine/2/full.png", 2500.0, 1.1)
	var beams: Array[Sprite2D] = []
	for b in [[-260.0, 150.0], [-140.0, 90.0], [-30.0, 210.0]]:
		beams.append(shaft(bg, Vector2(b[0], -640), -0.66, 1150.0, b[1], Color(1.0, 0.85, 0.6, 0.2)))
	motes(bg, Rect2(-200, -500, 700, 800), 70, Color(1.0, 0.92, 0.75, 0.55), 8.0, 6.0, 9.0)
	var cold := glow(bg, Vector2(187, -93), 520.0, Color(0.45, 0.95, 0.75, 0.0), 0.25, 0.8)
	var knight := figure(bg, ["camminata_citta", "fermo_citta"], Vector2(-1500, 400), 420.0)
	knight.modulate = Color(0.8, 0.76, 0.72)
	var sh := shadow(knight, Vector2.ZERO, 170.0)
	sh.show_behind_parent = true
	var near_air := layer(1700.0)
	motes(near_air, Rect2(-700, -350, 1400, 700), 22, Color(1.0, 0.85, 0.6, 0.3), 6.0, 16.0, 10.0)
	var p1 := layer(1500.0, 1.0, Vector2(-700, 0))
	pillar(p1, Vector2.ZERO, 1500.0, 210.0)
	var p2 := layer(1500.0, 1.0, Vector2(560, -40))
	pillar(p2, Vector2.ZERO, 1500.0, 230.0)
	set_post("exposure", 1.0)
	post("flash", 0.0, 1.4)
	move(Vector3(200, -60, 1200), 21.0)
	var speed := walk_speed(knight, "camminata_citta")
	var walk := 1250.0 / speed
	create_tween().tween_property(knight, "position:x", -250.0, walk).set_delay(0.5)
	await wait(0.5 + walk)
	play_figure(knight, "fermo_citta")
	await wait(1.6)
	# The golden light goes out for an instant...
	for b in beams:
		create_tween().tween_property(b, "modulate:a", 0.0, 1.2)
	post("exposure", 0.22, 0.7)
	await wait(1.4)
	# ...and comes back cold: the same hall, another colour.
	set_post("grade", Vector3(0.55, 0.9, 0.8))
	set_post("grade_amount", 1.0)
	post("exposure", 0.9, 2.2)
	create_tween().tween_property(cold, "modulate:a", 0.35, 2.5)
	create_tween().tween_property(knight, "modulate", Color(0.6, 0.66, 0.66), 2.0)
	await wait(1.6)
	say("«Sei arrivato.»", 3.0, true)
	await wait(3.4)
	say("«È curioso.»", 2.8, true)
	await wait(3.2)
	say("«Ti hanno ferito. Ti hanno ucciso. Eppure sei tornato.»", 4.6, true)
	await wait(4.8)
	music_out(2.0)
	post("fade", 1.0, 2.0)
	await wait(2.4)
