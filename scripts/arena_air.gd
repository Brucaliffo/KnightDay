extends Node2D
## Air of the arena: mist on the floor, dust in the light, fireflies, falling leaves or snow,
## embers and bats, chosen by the zone the fight is in. Client-only decoration, drawn behind the
## knights (game.gd puts it between the painting and the fighters), so it never hides them.
## Same idea as the floating bits on the map (world_view.gd AIR_BITS), at arena scale.

## Where each kind of bit lives on the 1280x720 stage.
const SKY := Rect2(-120, 40, 1520, 340)        # the vault or the sky, above the fighters' heads
const AIR := Rect2(-120, 100, 1520, 520)       # the whole room
const FLOOR := Rect2(-160, 450, 1600, 200)     # the walkable floor, back to front
const LOW := Rect2(-60, 360, 1400, 260)        # just above the floor, where fireflies hover

## A layer: shape (texture), where it is born, how many, how long they live, colour, size in px
## [min, max], drift (px/s), fall (gravity, px/s²), spin (deg/s), curl (tangential pull, px/s²),
## add (glowing, additive), blink (flicker while alive).
const LAYERS := {
	"foresta": [
		{"shape": "mist", "area": FLOOR, "amount": 15, "life": 16.0, "color": Color(0.92, 0.86, 0.72, 0.38), "size": [240.0, 420.0], "drift": Vector2(9, 0)},
		{"shape": "glow", "area": AIR, "amount": 44, "life": 8.0, "color": Color(1.0, 0.86, 0.55, 1.00), "size": [6.0, 12.0], "drift": Vector2(5, -4), "curl": 6.0, "add": true},
		{"shape": "leaf", "area": SKY, "amount": 14, "life": 11.0, "color": Color(0.62, 0.38, 0.16, 1.00), "size": [11.0, 17.0], "drift": Vector2(16, 0), "fall": 9.0, "spin": 110.0},
		{"shape": "glow", "area": LOW, "amount": 16, "life": 6.0, "color": Color(0.95, 1.0, 0.5, 1.00), "size": [13.5, 22.5], "drift": Vector2(4, -2), "curl": 22.0, "add": true, "blink": true},
	],
	"palude": [
		{"shape": "mist", "area": FLOOR, "amount": 22, "life": 18.0, "color": Color(0.72, 0.84, 0.7, 0.46), "size": [280.0, 480.0], "drift": Vector2(7, 0)},
		{"shape": "dot", "area": AIR, "amount": 26, "life": 9.0, "color": Color(0.78, 0.92, 0.6, 0.75), "size": [4.5, 9.0], "drift": Vector2(3, -6), "curl": 5.0},
		{"shape": "glow", "area": LOW, "amount": 28, "life": 6.0, "color": Color(0.7, 1.0, 0.45, 1.00), "size": [13.5, 22.5], "drift": Vector2(3, -2), "curl": 26.0, "add": true, "blink": true},
	],
	"rovine": [
		{"shape": "mist", "area": FLOOR, "amount": 13, "life": 16.0, "color": Color(0.85, 0.75, 0.62, 0.28), "size": [240.0, 400.0], "drift": Vector2(6, 0)},
		{"shape": "glow", "area": AIR, "amount": 54, "life": 9.0, "color": Color(1.0, 0.82, 0.55, 0.94), "size": [5.2, 10.5], "drift": Vector2(4, -3), "curl": 5.0, "add": true},
		{"shape": "glow", "area": LOW, "amount": 20, "life": 4.0, "color": Color(1.0, 0.55, 0.2, 1.00), "size": [7.5, 13.5], "drift": Vector2(6, -38), "fall": -6.0, "curl": 14.0, "add": true, "blink": true},
	],
	"monti": [
		{"shape": "mist", "area": FLOOR, "amount": 18, "life": 16.0, "color": Color(0.82, 0.9, 1.0, 0.42), "size": [260.0, 440.0], "drift": Vector2(14, 0)},
		{"shape": "dot", "area": Rect2(-200, -60, 1600, 600), "amount": 80, "life": 9.0, "color": Color(0.96, 0.98, 1.0, 1.00), "size": [4.5, 10.5], "drift": Vector2(28, 0), "fall": 22.0, "spin": 0.0},
		{"shape": "glow", "area": AIR, "amount": 22, "life": 5.0, "color": Color(0.7, 0.88, 1.0, 1.00), "size": [7.5, 13.5], "drift": Vector2(2, -1), "add": true, "blink": true},
	],
}

## Fog in the forest lies on the ground: a bank behind the fighters' feet and a thinner one in
## front of them (game.gd adds the front one over the knights).
const GROUND_MIST_BACK := {"shape": "mist", "area": Rect2(-200, 440, 1700, 190), "amount": 34, "life": 18.0, "color": Color(0.88, 0.9, 0.88, 0.55), "size": [320.0, 620.0], "drift": Vector2(9, 0), "spread": 8.0}
const GROUND_MIST_FRONT := {"shape": "mist", "area": Rect2(-200, 610, 1700, 110), "amount": 18, "life": 18.0, "color": Color(0.88, 0.9, 0.88, 0.32), "size": [360.0, 660.0], "drift": Vector2(-7, 0), "spread": 8.0}
## Inside a lair nothing falls from the sky: only what hangs in the air.
const WEATHER_INDOOR := {"foresta": [GROUND_MIST_BACK]}
const WEATHER_FRONT := {"foresta": [GROUND_MIST_FRONT]}

## Foul weather (docs/design/clima.md) over a duel fought outdoors in its land: more of the same
## keys, plus "spread" (degrees) and "align" (turned along their flight, like rain).
const WEATHER := {
	"palude": [
		{"shape": "streak", "area": Rect2(-260, -120, 1800, 640), "amount": 300, "life": 0.9, "color": Color(0.8, 0.86, 0.95, 0.5), "size": [24.0, 38.0], "drift": Vector2(-90, 760), "fall": 900.0, "spread": 4.0, "align": true},
		{"shape": "mist", "area": FLOOR, "amount": 14, "life": 12.0, "color": Color(0.55, 0.6, 0.66, 0.4), "size": [300.0, 520.0], "drift": Vector2(-10, 0)},
	],
	"rovine": [
		{"shape": "dot", "area": Rect2(-700, 60, 1400, 620), "amount": 320, "life": 2.6, "color": Color(0.86, 0.7, 0.46, 0.75), "size": [3.0, 7.5], "drift": Vector2(640, 30), "spread": 8.0},
		{"shape": "mist", "area": Rect2(-500, 160, 1900, 520), "amount": 26, "life": 6.0, "color": Color(0.82, 0.64, 0.42, 0.42), "size": [320.0, 560.0], "drift": Vector2(260, 0), "spread": 6.0},
	],
	"foresta": [GROUND_MIST_BACK],
	"monti": [
		{"shape": "dot", "area": Rect2(-400, -80, 1800, 640), "amount": 300, "life": 6.0, "color": Color(0.97, 0.98, 1.0, 1.0), "size": [5.0, 12.0], "drift": Vector2(150, 40), "fall": 60.0, "spread": 20.0},
	],
}

## Leaves falling far away, from the crowns of the painting's far layer (arena_view.gd draws them in
## that layer, so the nearer trees pass in front): small, slow and veiled by the distance.
## By painted place; the lairs have none.
const FAR_LEAVES := {
	"foresta": [
		{"shape": "leaf", "area": Rect2(-120, 10, 1520, 300), "amount": 26, "life": 14.0, "color": Color(0.66, 0.42, 0.22, 0.8), "size": [5.0, 8.5], "drift": Vector2(9, 2), "fall": 4.0, "spin": 90.0, "curl": 3.0},
		{"shape": "leaf", "area": Rect2(-120, 40, 1520, 240), "amount": 10, "life": 12.0, "color": Color(0.5, 0.42, 0.4, 0.6), "size": [4.0, 6.0], "drift": Vector2(7, 1), "fall": 3.0, "spin": 70.0},
	],
}

## Air of one painting in particular, always there, whatever the weather: "air" with the rest of the
## air (behind the knights), "far" in the painting's far layer (behind the nearer trees).
##   rovine/1   Rovine 1 in five layers: lightning in the leaden sky, mist in the valley, a few
##               shafts of the setting sun, ivy leaves falling
##   foresta/2   Foresta 2 in five layers: it rains in the painting, a light drizzle and mist round
##               the feet, mist in the far wood and at the foot of the undergrowth, a few shafts of sun,
##               lightning far off, the drizzle heard
##   foresta   Foresta 1 in five layers: mist among the far trees, shafts of sun between the
##               middle ones, mist at the foot of the undergrowth (thicker where the stag walks), leaves
##   foresta/prova_a   the five-layer test: birds in the sky, mist in the valley, at the foot of the
##               far wood and in front of the middle trees, shafts of sun, leaves at every depth
const PAINTING := {
	"rovine/1": {
		"animali_nella_nebbia": false,   # the mice run in front of the mist (arena_view.gd)
		"orizzonte": 0.68,   # where its floor begins (share of the height): its animals stand there
		"lampi": {"every": [8.0, 18.0], "dove": Rect2(0.4, 0.04, 0.55, 0.3)},
		"nuvole": {"scroll": 14.0, "boil": 26.0, "boil_sky": 10.0},   # low clouds drifting on, the sky boiling (cielo.gdshader)
		"ombre": {"da": 495.0, "scuro": 0.3, "copre": 0.4, "vel": 26.0},   # cloud shadows on the floor (ombre_nuvole.gdshader)   # lightning in the leaden sky, with its thunder (arena_flash.gd)
		"far": [
			{"shape": "mist", "area": Rect2(-200, 200, 1700, 220), "amount": 16, "life": 22.0, "color": Color(0.72, 0.72, 0.86, 0.32), "size": [420.0, 820.0], "drift": Vector2(7, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-80, -160), "angle": 38.0, "count": 4, "length": 900.0, "width": [60.0, 150.0], "alpha": [0.07, 0.14], "spread": 120.0, "color": Color(1.0, 0.8, 0.5)},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 430, 1700, 60), "amount": 12, "life": 18.0, "color": Color(0.86, 0.8, 0.78, 0.24), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
			{"shape": "leaf", "area": Rect2(-120, 60, 900, 300), "amount": 8, "life": 12.0, "color": Color(0.78, 0.36, 0.16, 0.92), "size": [7.0, 11.0], "drift": Vector2(14, 2), "fall": 6.0, "spin": 100.0, "curl": 4.0},
		],
	},
	"monti/1": {
		"orizzonte": 0.63,   # where its floor begins (share of the height): its animals stand there
		"nuvole": {"boil_sky": 12.0},   # the storm clouds rolling (cielo.gdshader)
		"far": [
			{"shape": "mist", "area": Rect2(-200, 250, 1700, 200), "amount": 18, "life": 20.0, "color": Color(0.8, 0.84, 0.9, 0.34), "size": [420.0, 820.0], "drift": Vector2(14, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "mist", "area": Rect2(-200, 380, 1700, 80), "amount": 16, "life": 18.0, "color": Color(0.82, 0.86, 0.92, 0.36), "size": [360.0, 700.0], "drift": Vector2(18, 0), "spread": 5.0},
			{"shape": "dot", "area": Rect2(-300, 100, 1800, 360), "amount": 90, "life": 7.0, "color": Color(0.95, 0.97, 1.0, 0.7), "size": [2.5, 5.0], "drift": Vector2(70, 10), "fall": 26.0, "spread": 14.0},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 425, 1700, 40), "amount": 12, "life": 16.0, "color": Color(0.86, 0.9, 0.95, 0.3), "size": [300.0, 600.0], "drift": Vector2(20, 0), "spread": 5.0},
		],
	},
	"monti/2": {
		"orizzonte": 0.73,
		"flusso": {"strato": "far2", "vel": 8.0, "dir": Vector2(1.0, 0.06)},   # the sea of clouds streaming between the peaks
		"nuvole": {"boil_sky": 8.0},
		"ombre": {"da": 532.0, "scuro": 0.26, "copre": 0.38, "vel": 18.0},   # cloud shadows on the terrace
		"far": [
			{"shape": "mist", "area": Rect2(-200, 200, 1700, 160), "amount": 14, "life": 22.0, "color": Color(0.88, 0.8, 0.92, 0.26), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [   # the sea of clouds below the terrace, rolling slowly
			{"shape": "mist", "area": Rect2(-200, 300, 1700, 240), "amount": 26, "life": 24.0, "color": Color(0.92, 0.88, 0.96, 0.4), "size": [380.0, 760.0], "drift": Vector2(10, 0), "spread": 5.0},
			{"shape": "rays", "from": Vector2(40, -80), "angle": 30.0, "count": 5, "length": 900.0, "width": [60.0, 150.0], "alpha": [0.06, 0.13], "spread": 110.0, "color": Color(1.0, 0.76, 0.48)},
		],
	},
	"monti/3": {
		"orizzonte": 0.575,
		"nuvole": {"boil_sky": 8.0},
		"far": [
			{"shape": "mist", "area": Rect2(-200, 260, 1700, 150), "amount": 16, "life": 22.0, "color": Color(0.86, 0.8, 0.94, 0.3), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-60, 60), "angle": 14.0, "count": 4, "length": 1100.0, "width": [50.0, 130.0], "alpha": [0.05, 0.11], "spread": 90.0, "color": Color(1.0, 0.72, 0.55)},
			{"shape": "mist", "area": Rect2(-200, 340, 1700, 70), "amount": 14, "life": 20.0, "color": Color(0.84, 0.82, 0.94, 0.34), "size": [320.0, 640.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 395, 1700, 30), "amount": 10, "life": 18.0, "color": Color(0.9, 0.88, 0.96, 0.24), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
		],
	},
	"palude/1": {
		"orizzonte": 0.625,   # where its floor begins (share of the height): its animals stand there
		"nuvole": {"boil_sky": 9.0},   # the sunset clouds rolling slowly (cielo.gdshader)
		"acqua": {"strato": "far2", "onda": 3.0},   # the reflections wavering (acqua.gdshader)
		"far": [
			{"shape": "mist", "area": Rect2(-200, 230, 1700, 110), "amount": 16, "life": 22.0, "color": Color(0.82, 0.7, 0.86, 0.3), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-60, 40), "angle": 18.0, "count": 4, "length": 1000.0, "width": [50.0, 130.0], "alpha": [0.06, 0.12], "spread": 90.0, "color": Color(1.0, 0.7, 0.45)},
			{"shape": "mist", "area": Rect2(-200, 350, 1700, 90), "amount": 22, "life": 20.0, "color": Color(0.8, 0.72, 0.86, 0.3), "size": [360.0, 700.0], "drift": Vector2(-7, 0), "spread": 5.0},
		],
		"mid": [
			# a thick bank over the water, round the trees' roots, so they stand in it and do not float
			{"shape": "mist", "area": Rect2(-200, 345, 1700, 60), "amount": 30, "life": 20.0, "color": Color(0.8, 0.72, 0.86, 0.4), "size": [300.0, 620.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "mist", "area": Rect2(-200, 385, 1700, 60), "amount": 18, "life": 18.0, "color": Color(0.8, 0.72, 0.86, 0.3), "size": [300.0, 600.0], "drift": Vector2(-7, 0), "spread": 5.0},
			{"shape": "mist", "area": Rect2(-200, 425, 1700, 40), "amount": 12, "life": 18.0, "color": Color(0.86, 0.78, 0.86, 0.26), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
		],
	},
	"palude/2": {
		"orizzonte": 0.69,
		"lampi": {"every": [8.0, 18.0], "dove": Rect2(0.4, 0.03, 0.55, 0.28)},   # lightning in the storm over the lake
		"nuvole": {"boil_sky": 12.0},
		"acqua": {"strato": "far2", "onda": 3.5},
		"bandiere": {"vento": 1.3},   # the banner on the stilt hut in the storm wind
		"ombre": {"da": 505.0, "scuro": 0.26, "copre": 0.38, "vel": 24.0},   # cloud shadows on the deck
		"far": [
			{"shape": "mist", "area": Rect2(-200, 270, 1700, 100), "amount": 16, "life": 22.0, "color": Color(0.72, 0.72, 0.84, 0.32), "size": [420.0, 820.0], "drift": Vector2(8, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "mist", "area": Rect2(-200, 330, 1700, 130), "amount": 22, "life": 20.0, "color": Color(0.76, 0.78, 0.86, 0.28), "size": [360.0, 700.0], "drift": Vector2(-9, 0), "spread": 5.0},
		],
	},
	"palude/3": {
		"orizzonte": 0.633,
		"nuvole": {"boil_sky": 8.0},
		"acqua": {"strato": "far2", "onda": 2.5},
		"scena": [{"nome": "coccodrillo", "ogni": [30.0, 60.0], "prima": 4.0}],
		"far": [
			{"shape": "mist", "area": Rect2(-200, 220, 1700, 120), "amount": 16, "life": 22.0, "color": Color(0.66, 0.7, 0.9, 0.3), "size": [420.0, 820.0], "drift": Vector2(5, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(330, -40), "angle": 62.0, "count": 3, "length": 700.0, "width": [40.0, 110.0], "alpha": [0.04, 0.08], "spread": 50.0, "color": Color(0.8, 0.88, 1.0)},
			{"shape": "mist", "area": Rect2(-200, 360, 1700, 90), "amount": 20, "life": 20.0, "color": Color(0.66, 0.72, 0.9, 0.22), "size": [360.0, 700.0], "drift": Vector2(-6, 0), "spread": 5.0},
			# will-o'-the-wisps over the lake, blinking
			{"shape": "glow", "area": Rect2(-100, 370, 1500, 70), "amount": 9, "life": 7.0, "color": Color(0.55, 0.85, 1.0, 1.0), "size": [9.0, 15.0], "drift": Vector2(3, -1), "curl": 10.0, "add": true, "blink": true},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 430, 1700, 40), "amount": 12, "life": 18.0, "color": Color(0.7, 0.76, 0.9, 0.26), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
			# low mist round the islands' feet, so the roots sink into it
			{"shape": "mist", "area": Rect2(80, 372, 1150, 42), "amount": 14, "life": 18.0, "color": Color(0.7, 0.76, 0.9, 0.3), "size": [260.0, 520.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
	},
	# The twelve lairs in five layers (tana_<zone>/N): light through their mouths and cracks, mist
	# in their depths, embers over the braziers and torches, candle flames, glowing mushrooms.
	"tana_foresta/1": {
		"orizzonte": 0.63,
		"far": [
			{"shape": "mist", "area": Rect2(600, 230, 900, 160), "amount": 14, "life": 20.0, "color": Color(0.62, 0.68, 0.86, 0.3), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-120, -80), "angle": 34.0, "count": 5, "length": 900.0, "width": [50.0, 140.0], "alpha": [0.07, 0.15], "spread": 110.0, "color": Color(1.0, 0.84, 0.55)},
		],
		"mid": [
			{"shape": "glow", "area": Rect2(-60, 60, 600, 360), "amount": 26, "life": 7.0, "color": Color(1.0, 0.88, 0.6, 0.8), "size": [4.0, 8.0], "drift": Vector2(4, -2), "curl": 5.0, "add": true},
			{"shape": "leaf", "area": Rect2(-120, 0, 700, 200), "amount": 6, "life": 12.0, "color": Color(0.72, 0.42, 0.18, 0.9), "size": [7.0, 11.0], "drift": Vector2(10, 2), "fall": 6.0, "spin": 100.0, "curl": 4.0},
		],		# Dust in front of the rocks' feet, where they meet the floor, or they look stuck on.
		"floor": [
			{"shape": "mist", "area": Rect2(-200, 425, 1700, 45), "amount": 24, "life": 20.0, "color": Color(0.78, 0.62, 0.5, 0.32), "size": [280.0, 560.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
	},
	"tana_foresta/2": {
		"orizzonte": 0.59,
		"far": [
			{"shape": "mist", "area": Rect2(200, 220, 1000, 180), "amount": 14, "life": 20.0, "color": Color(0.66, 0.68, 0.88, 0.32), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-100, -120), "angle": 40.0, "count": 5, "length": 950.0, "width": [50.0, 140.0], "alpha": [0.07, 0.15], "spread": 110.0, "color": Color(1.0, 0.84, 0.55)},
		],
		"mid": [
			{"shape": "glow", "area": Rect2(-80, 330, 420, 90), "amount": 8, "life": 6.0, "color": Color(1.0, 0.7, 0.3, 1.0), "size": [10.0, 16.0], "drift": Vector2(2, -2), "curl": 10.0, "add": true, "blink": true},
			{"shape": "glow", "area": Rect2(960, 320, 420, 90), "amount": 8, "life": 6.0, "color": Color(1.0, 0.7, 0.3, 1.0), "size": [10.0, 16.0], "drift": Vector2(2, -2), "curl": 10.0, "add": true, "blink": true},
			# Mist thick on the water where the roots stand in it, or they float.
			{"shape": "mist", "area": Rect2(-200, 360, 1700, 50), "amount": 26, "life": 20.0, "color": Color(0.7, 0.72, 0.9, 0.33), "size": [300.0, 620.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "mist", "area": Rect2(-200, 395, 1700, 45), "amount": 16, "life": 18.0, "color": Color(0.7, 0.72, 0.9, 0.22), "size": [300.0, 600.0], "drift": Vector2(-7, 0), "spread": 5.0},
			{"shape": "glow", "area": Rect2(-60, 60, 600, 360), "amount": 22, "life": 7.0, "color": Color(1.0, 0.88, 0.6, 0.8), "size": [4.0, 8.0], "drift": Vector2(4, -2), "curl": 5.0, "add": true},
		],
		# Dust where the near roots go into the ground, so the two paintings meet softly.
		"floor": [
			{"shape": "mist", "area": Rect2(-200, 425, 560, 40), "amount": 14, "life": 18.0, "color": Color(0.62, 0.58, 0.62, 0.34), "size": [240.0, 460.0], "drift": Vector2(5, 0), "spread": 5.0},
			{"shape": "mist", "area": Rect2(940, 425, 540, 40), "amount": 14, "life": 18.0, "color": Color(0.62, 0.58, 0.62, 0.34), "size": [240.0, 460.0], "drift": Vector2(-5, 0), "spread": 5.0},
			# Over the low mounds at the back of the floor, where they hide the roots' feet.
			{"shape": "mist", "area": Rect2(200, 355, 900, 50), "amount": 22, "life": 20.0, "color": Color(0.66, 0.64, 0.7, 0.3), "size": [260.0, 520.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "mist", "area": Rect2(150, 395, 1000, 45), "amount": 18, "life": 18.0, "color": Color(0.64, 0.6, 0.62, 0.26), "size": [260.0, 520.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
	},
	"tana_foresta/3": {
		"orizzonte": 0.66,
		"volta": {"basso": 0.3, "pieno": 0.04, "forza": 0.6},
		"far": [
			{"shape": "mist", "area": Rect2(-200, 200, 1700, 240), "amount": 18, "life": 22.0, "color": Color(0.62, 0.74, 0.62, 0.34), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "mist", "area": Rect2(-200, 380, 1700, 90), "amount": 16, "life": 20.0, "color": Color(0.66, 0.76, 0.64, 0.32), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "leaf", "area": Rect2(-120, 20, 1520, 260), "amount": 10, "life": 12.0, "color": Color(0.66, 0.2, 0.12, 0.92), "size": [7.0, 11.0], "drift": Vector2(10, 2), "fall": 6.0, "spin": 100.0, "curl": 4.0},
		],
		# Mist in front of the thorns' roots where they go into the ground, or they look stuck on.
		"floor": [
			{"shape": "mist", "area": Rect2(-200, 425, 1700, 55), "amount": 26, "life": 20.0, "color": Color(0.66, 0.74, 0.64, 0.34), "size": [300.0, 620.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "mist", "area": Rect2(-200, 460, 1700, 40), "amount": 14, "life": 18.0, "color": Color(0.66, 0.74, 0.64, 0.24), "size": [280.0, 560.0], "drift": Vector2(-7, 0), "spread": 5.0},
		],
	},
	"tana_monti/1": {
		"orizzonte": 0.645,
		"far": [
			{"shape": "mist", "area": Rect2(400, 250, 1000, 180), "amount": 14, "life": 20.0, "color": Color(0.74, 0.86, 1.0, 0.3), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "glow", "area": Rect2(400, 120, 1000, 300), "amount": 18, "life": 4.0, "color": Color(0.7, 0.9, 1.0, 1.0), "size": [4.0, 9.0], "drift": Vector2(0, 0), "curl": 0.0, "add": true, "blink": true},
		],
		"far2": [
			{"shape": "mist", "area": Rect2(-200, 400, 1700, 70), "amount": 12, "life": 20.0, "color": Color(0.8, 0.88, 1.0, 0.3), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "dot", "area": Rect2(-100, 20, 1500, 120), "amount": 10, "life": 3.0, "color": Color(0.85, 0.95, 1.0, 0.8), "size": [3.0, 5.0], "drift": Vector2(0, 40), "fall": 300.0},
		],
	},
	"tana_monti/2": {
		"orizzonte": 0.635,
		# the torches: on the post at left (floor), on the far post at right (far2), deep in the tunnel (far)
		"fuoco": {"strato": ["floor", "far2", "far"], "forza": 0.8, "raggio": 440.0, "luce_forza": 0.26,
			"luce": [[Vector2(750, 345), "floor"], [Vector2(1845, 425), "far2", 0.75], [Vector2(1293, 515), "far", 0.3]]},
		"fumo": [{"strato": "floor", "file": "fumo_sx.png", "x": 740, "y": 88}],
		"far": [
			{"shape": "mist", "area": Rect2(300, 250, 800, 170), "amount": 14, "life": 20.0, "color": Color(0.62, 0.62, 0.84, 0.32), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-120, -120), "angle": 38.0, "count": 4, "length": 820.0, "width": [50.0, 140.0], "alpha": [0.06, 0.13], "spread": 100.0, "color": Color(1.0, 0.8, 0.5)},
			{"shape": "glow", "area": Rect2(1045, 235, 50, 30), "amount": 10, "life": 2.6, "color": Color(1.0, 0.55, 0.2, 1.0), "size": [4.0, 8.0], "drift": Vector2(4, -40), "curl": 12.0, "add": true, "fall": -6.0, "blink": true},
		],
		"mid": [
			# mist round the foot of the rails and of the middle posts
			{"shape": "mist", "area": Rect2(300, 392, 800, 40), "amount": 14, "life": 18.0, "color": Color(0.62, 0.6, 0.78, 0.26), "size": [240.0, 480.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "glow", "area": Rect2(-60, 60, 700, 360), "amount": 20, "life": 7.0, "color": Color(1.0, 0.86, 0.55, 0.8), "size": [4.0, 8.0], "drift": Vector2(4, -2), "curl": 5.0, "add": true},
		],
		"floor": [
			# low mist over the seam where the tunnel's floor turns into the room's, round the posts' feet
			{"shape": "mist", "area": Rect2(-200, 448, 1700, 40), "amount": 20, "life": 20.0, "color": Color(0.62, 0.6, 0.76, 0.26), "size": [280.0, 560.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "glow", "area": Rect2(105, 210, 50, 30), "amount": 10, "life": 2.6, "color": Color(1.0, 0.55, 0.2, 1.0), "size": [4.0, 8.0], "drift": Vector2(4, -40), "curl": 12.0, "add": true, "fall": -6.0, "blink": true},
		],
	},
	"tana_monti/3": {
		"orizzonte": 0.63,
		"flusso": {"strato": "far2", "vel": 7.0, "dir": Vector2(0.0, 1.0), "periodo": 1.4},   # the waterfall on the right
		"far": [
			{"shape": "mist", "area": Rect2(-200, 230, 1700, 200), "amount": 18, "life": 22.0, "color": Color(0.72, 0.76, 0.86, 0.34), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-120, -120), "angle": 34.0, "count": 4, "length": 900.0, "width": [50.0, 140.0], "alpha": [0.06, 0.12], "spread": 100.0, "color": Color(1.0, 0.82, 0.55)},
			{"shape": "mist", "area": Rect2(900, 240, 400, 220), "amount": 10, "life": 8.0, "color": Color(0.86, 0.9, 0.96, 0.3), "size": [160.0, 320.0], "drift": Vector2(0, 14), "spread": 5.0},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 400, 1700, 60), "amount": 12, "life": 20.0, "color": Color(0.76, 0.8, 0.9, 0.26), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"floor": [
			# low mist along the back edge of the floor, where the cave drops away
			{"shape": "mist", "area": Rect2(-200, 445, 1700, 40), "amount": 20, "life": 20.0, "color": Color(0.74, 0.78, 0.88, 0.26), "size": [280.0, 560.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
	},
	"tana_palude/1": {
		"orizzonte": 0.60,
		"alghe": {"strato": ["floor", "mid", "far2"], "forza": 7.0},   # the moss hanging from the roots
		"far": [
			{"shape": "mist", "area": Rect2(-100, 200, 1500, 220), "amount": 18, "life": 22.0, "color": Color(0.78, 0.74, 0.92, 0.34), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-120, -100), "angle": 36.0, "count": 4, "length": 850.0, "width": [50.0, 140.0], "alpha": [0.06, 0.13], "spread": 100.0, "color": Color(1.0, 0.82, 0.5)},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 395, 1700, 50), "amount": 14, "life": 20.0, "color": Color(0.8, 0.76, 0.88, 0.3), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "glow", "area": Rect2(-60, 80, 1500, 340), "amount": 14, "life": 6.0, "color": Color(0.85, 1.0, 0.5, 1.0), "size": [8.0, 13.0], "drift": Vector2(3, -2), "curl": 20.0, "add": true, "blink": true},
		],
	},
	"tana_palude/2": {
		"orizzonte": 0.60,
		"acqua": {"strato": "far2", "onda": 3.0},
		"far": [
			{"shape": "mist", "area": Rect2(100, 220, 1200, 200), "amount": 14, "life": 20.0, "color": Color(0.72, 0.7, 0.9, 0.32), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-120, -100), "angle": 36.0, "count": 4, "length": 850.0, "width": [50.0, 140.0], "alpha": [0.07, 0.14], "spread": 100.0, "color": Color(1.0, 0.82, 0.5)},
			{"shape": "mist", "area": Rect2(-200, 360, 1700, 80), "amount": 16, "life": 20.0, "color": Color(0.76, 0.74, 0.9, 0.26), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"floor": [
			# the glowing mushrooms left on the roof (the rocks at the sides, with theirs, are gone)
			{"shape": "glow", "area": Rect2(1120, 40, 280, 160), "amount": 6, "life": 5.0, "color": Color(0.6, 1.0, 0.7, 1.0), "size": [12.0, 20.0], "drift": Vector2(0, 0), "curl": 4.0, "add": true, "blink": true},
		],
	},
	"tana_palude/3": {
		"orizzonte": 0.69,
		# the lantern on the beam: a candle inside, its light wavering on the beams and the herbs
		"fuoco": {"strato": "mid", "forza": 0.3, "raggio": 380.0, "luce_forza": 0.3, "luce": [[Vector2(1575, 255), "mid"]]},
		"far": [
			{"shape": "mist", "area": Rect2(-200, 300, 1700, 160), "amount": 16, "life": 22.0, "color": Color(0.72, 0.72, 0.9, 0.3), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-140, -120), "angle": 34.0, "count": 5, "length": 950.0, "width": [50.0, 140.0], "alpha": [0.07, 0.15], "spread": 110.0, "color": Color(1.0, 0.82, 0.52)},
		],
		"mid": [
			{"shape": "glow", "area": Rect2(553, 170, 14, 10), "amount": 2, "life": 1.6, "color": Color(1.0, 0.75, 0.35, 0.9), "size": [14.0, 22.0], "drift": Vector2(0, 0), "curl": 0.0, "add": true, "blink": true},
			{"shape": "glow", "area": Rect2(-60, 60, 900, 400), "amount": 22, "life": 7.0, "color": Color(1.0, 0.88, 0.6, 0.8), "size": [4.0, 8.0], "drift": Vector2(4, -2), "curl": 5.0, "add": true},
		],
	},
	"tana_rovine/1": {
		"orizzonte": 0.63,
		"bandiere": {"vento": 0.5},
		"fuoco": {"strato": "mid", "forza": 1.0, "luce": [Vector2(138, 315), Vector2(1167, 315)], "raggio": 540.0, "luce_forza": 0.28},
		"far": [
			{"shape": "mist", "area": Rect2(200, 200, 1000, 200), "amount": 14, "life": 20.0, "color": Color(0.66, 0.66, 0.88, 0.32), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "glow", "area": Rect2(97, 303, 50, 30), "amount": 10, "life": 2.6, "color": Color(1.0, 0.55, 0.2, 1.0), "size": [4.0, 8.0], "drift": Vector2(4, -40), "curl": 12.0, "add": true, "fall": -6.0, "blink": true},
			{"shape": "glow", "area": Rect2(1132, 303, 50, 30), "amount": 10, "life": 2.6, "color": Color(1.0, 0.55, 0.2, 1.0), "size": [4.0, 8.0], "drift": Vector2(4, -40), "curl": 12.0, "add": true, "fall": -6.0, "blink": true},
			{"shape": "glow", "area": Rect2(-60, 100, 1500, 300), "amount": 16, "life": 7.0, "color": Color(1.0, 0.75, 0.45, 0.8), "size": [4.0, 8.0], "drift": Vector2(3, -3), "curl": 5.0, "add": true},
		],		# The usual low mist along the back of the floor, over the feet of the tombs and pillars.
		"floor": [
			{"shape": "mist", "area": Rect2(-200, 418, 1700, 40), "amount": 22, "life": 20.0, "color": Color(0.62, 0.6, 0.74, 0.3), "size": [280.0, 560.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
	},
	"tana_rovine/2": {
		"orizzonte": 0.62,
		"bandiere": {"vento": 0.5},
		"far": [
			{"shape": "mist", "area": Rect2(-200, 200, 1700, 200), "amount": 16, "life": 22.0, "color": Color(0.78, 0.74, 0.9, 0.3), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(140, -60), "angle": 34.0, "count": 6, "length": 950.0, "width": [60.0, 160.0], "alpha": [0.08, 0.17], "spread": 130.0, "color": Color(1.0, 0.88, 0.62)},
		],
		"mid": [
			{"shape": "glow", "area": Rect2(-60, 60, 1000, 380), "amount": 30, "life": 7.0, "color": Color(1.0, 0.9, 0.7, 0.8), "size": [4.0, 8.0], "drift": Vector2(4, -2), "curl": 5.0, "add": true},
		],
	},
	"tana_rovine/3": {
		"orizzonte": 0.665,
		"far": [
			{"shape": "mist", "area": Rect2(300, 250, 700, 200), "amount": 10, "life": 20.0, "color": Color(0.62, 0.66, 0.88, 0.16), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},   # thin: the far door shows through
		],
		"far2": [
			{"shape": "mist", "area": Rect2(-200, 410, 1700, 60), "amount": 12, "life": 20.0, "color": Color(0.66, 0.68, 0.86, 0.26), "size": [360.0, 700.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"floor": [
			# where the corridor's blue floor turns into the room's warm one: low mist over the seam
			{"shape": "mist", "area": Rect2(-200, 468, 1700, 40), "amount": 18, "life": 20.0, "color": Color(0.62, 0.6, 0.74, 0.22), "size": [280.0, 560.0], "drift": Vector2(6, 0), "spread": 5.0},
			{"shape": "glow", "area": Rect2(88, 405, 14, 10), "amount": 2, "life": 1.6, "color": Color(1.0, 0.75, 0.35, 0.9), "size": [14.0, 22.0], "drift": Vector2(0, 0), "curl": 0.0, "add": true, "blink": true},
			{"shape": "glow", "area": Rect2(1208, 397, 14, 10), "amount": 2, "life": 1.6, "color": Color(1.0, 0.75, 0.35, 0.9), "size": [14.0, 22.0], "drift": Vector2(0, 0), "curl": 0.0, "add": true, "blink": true},
		],
		"mid": [
			{"shape": "glow", "area": Rect2(-60, 80, 1500, 360), "amount": 14, "life": 7.0, "color": Color(1.0, 0.8, 0.5, 0.7), "size": [4.0, 7.0], "drift": Vector2(3, -3), "curl": 5.0, "add": true},
		],
	},
	"rovine/2": {
		"animali_nella_nebbia": false,   # the mice run in front of the mist (arena_view.gd)
		"orizzonte": 0.594,   # where its floor begins (share of the height): its animals stand there
		"nuvole": {"scroll": 8.0, "boil": 18.0, "boil_sky": 8.0},   # sunset clouds drifting slowly, no storm
		"ombre": {"da": 430.0, "scuro": 0.28, "copre": 0.38, "vel": 18.0},
		"bandiere": {"vento": 0.8},   # the banners on the gate in a breeze (bandiera.gdshader)
		"far": [
			{"shape": "mist", "area": Rect2(-200, 120, 1700, 160), "amount": 14, "life": 22.0, "color": Color(0.9, 0.7, 0.78, 0.26), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(150, -60), "angle": 28.0, "count": 5, "length": 900.0, "width": [60.0, 150.0], "alpha": [0.06, 0.13], "spread": 110.0, "color": Color(1.0, 0.76, 0.48)},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 385, 1700, 50), "amount": 12, "life": 18.0, "color": Color(0.95, 0.78, 0.66, 0.2), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
		],
	},
	"rovine/3": {
		"animali_nella_nebbia": false,   # the mice run in front of the mist (arena_view.gd)
		"orizzonte": 0.65,   # where its floor begins (share of the height): its animals stand there
		"lampi": {"every": [8.0, 18.0], "dove": Rect2(0.3, 0.04, 0.65, 0.3)},
		"nuvole": {"scroll": 16.0, "boil": 28.0, "boil_sky": 10.0},
		"ombre": {"da": 472.0, "scuro": 0.3, "copre": 0.4, "vel": 26.0},
		"bandiere": {"vento": 1.4},   # a storm wind   # lightning in the leaden sky over the avenue, with its thunder (arena_flash.gd)
		"far": [
			{"shape": "mist", "area": Rect2(-200, 260, 1700, 200), "amount": 18, "life": 22.0, "color": Color(0.7, 0.7, 0.86, 0.34), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-80, -160), "angle": 36.0, "count": 4, "length": 820.0, "width": [60.0, 150.0], "alpha": [0.06, 0.13], "spread": 120.0, "color": Color(1.0, 0.8, 0.5)},
			{"shape": "mist", "area": Rect2(-200, 400, 1700, 70), "amount": 14, "life": 20.0, "color": Color(0.74, 0.74, 0.86, 0.3), "size": [320.0, 640.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 440, 1700, 50), "amount": 12, "life": 18.0, "color": Color(0.82, 0.78, 0.82, 0.22), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
		],
	},
	"foresta/2": {
		"lampi": {"every": [8.0, 18.0]},   # lightning far behind the trees, with its thunder (arena_flash.gd)
		"suoni": [["res://assets/audio/prologo2/pioggia_fuori.ogg", -10.0]],   # the drizzle heard (arena_view.gd)
		"far": [
			{"shape": "mist", "area": Rect2(-200, 160, 1700, 280), "amount": 18, "life": 22.0, "color": Color(0.74, 0.8, 0.84, 0.34), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-40, -120), "angle": 48.0, "count": 4, "length": 820.0, "width": [50.0, 130.0], "alpha": [0.07, 0.15], "spread": 100.0, "color": Color(1.0, 0.85, 0.58)},
			{"shape": "mist", "area": Rect2(-200, 360, 1700, 110), "amount": 18, "life": 20.0, "color": Color(0.76, 0.82, 0.84, 0.36), "size": [360.0, 700.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "mist", "area": Rect2(-200, 410, 1700, 70), "amount": 14, "life": 18.0, "color": Color(0.8, 0.84, 0.86, 0.3), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
		],
		"air": [
			{"shape": "streak", "area": Rect2(-200, -100, 1700, 620), "amount": 140, "life": 1.1, "color": Color(0.8, 0.85, 0.9, 0.22), "size": [16.0, 26.0], "drift": Vector2(-40, 520), "fall": 420.0, "spread": 3.0, "align": true},
			{"shape": "mist", "area": Rect2(-200, 450, 1700, 180), "amount": 26, "life": 18.0, "color": Color(0.82, 0.85, 0.86, 0.36), "size": [320.0, 600.0], "drift": Vector2(8, 0), "spread": 8.0},
		],
	},
	"foresta": {
		"far": [
			{"shape": "mist", "area": Rect2(-200, 200, 1700, 220), "amount": 16, "life": 22.0, "color": Color(0.7, 0.78, 0.9, 0.32), "size": [420.0, 820.0], "drift": Vector2(6, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "rays", "from": Vector2(-60, -140), "angle": 40.0, "count": 5, "length": 900.0, "width": [50.0, 140.0], "alpha": [0.08, 0.17], "spread": 110.0, "color": Color(1.0, 0.82, 0.52)},
			{"shape": "mist", "area": Rect2(-200, 360, 1700, 110), "amount": 16, "life": 20.0, "color": Color(0.72, 0.8, 0.9, 0.34), "size": [360.0, 700.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "leaf", "area": Rect2(-120, 20, 1520, 260), "amount": 12, "life": 12.0, "color": Color(0.74, 0.44, 0.17, 0.92), "size": [8.0, 12.0], "drift": Vector2(12, 2), "fall": 6.0, "spin": 100.0, "curl": 4.0},
			{"shape": "mist", "area": Rect2(-200, 410, 1700, 80), "amount": 12, "life": 18.0, "color": Color(0.84, 0.86, 0.88, 0.26), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
			# low over the back of the clearing, where the stag walks: round its legs
			{"shape": "mist", "area": Rect2(-200, 425, 1700, 40), "amount": 18, "life": 16.0, "color": Color(0.86, 0.86, 0.86, 0.34), "size": [220.0, 460.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
	},
	"foresta/prova_a": {
		"sky": [
			{"shape": "bat", "area": Rect2(-420, 30, 160, 200), "amount": 3, "life": 16.0, "color": Color(0.2, 0.13, 0.13, 0.9), "size": [10.0, 14.0], "drift": Vector2(115, -4), "spread": 6.0},
		],
		"far": [
			{"shape": "mist", "area": Rect2(-200, 220, 1700, 170), "amount": 14, "life": 22.0, "color": Color(0.92, 0.8, 0.82, 0.34), "size": [420.0, 820.0], "drift": Vector2(7, 0), "spread": 5.0},
		],
		"far2": [
			{"shape": "mist", "area": Rect2(-200, 370, 1700, 100), "amount": 16, "life": 20.0, "color": Color(0.9, 0.8, 0.82, 0.36), "size": [360.0, 700.0], "drift": Vector2(-6, 0), "spread": 5.0},
		],
		"mid": [
			{"shape": "rays", "from": Vector2(-80, -160), "angle": 52.0, "count": 6, "length": 1050.0, "width": [60.0, 160.0], "alpha": [0.1, 0.2], "spread": 115.0, "color": Color(1.0, 0.8, 0.52)},
			{"shape": "leaf", "area": Rect2(-120, 30, 1520, 280), "amount": 12, "life": 12.0, "color": Color(0.74, 0.4, 0.17, 0.92), "size": [8.0, 12.0], "drift": Vector2(12, 2), "fall": 6.0, "spin": 100.0, "curl": 4.0},
			{"shape": "mist", "area": Rect2(-200, 420, 1700, 70), "amount": 12, "life": 18.0, "color": Color(0.92, 0.84, 0.82, 0.3), "size": [300.0, 600.0], "drift": Vector2(8, 0), "spread": 5.0},
			# round the fallen tree: a bank of fog it lies in
			{"shape": "mist", "area": Rect2(260, 340, 900, 120), "amount": 14, "life": 20.0, "color": Color(0.9, 0.84, 0.86, 0.24), "size": [260.0, 520.0], "drift": Vector2(5, 0), "spread": 6.0},
		],
		"air": [
			{"shape": "mist", "area": Rect2(-200, 440, 1700, 120), "amount": 14, "life": 18.0, "color": Color(0.9, 0.86, 0.84, 0.22), "size": [320.0, 600.0], "drift": Vector2(9, 0), "spread": 8.0},
		],
	},
}

const ArenaRays = preload("res://scripts/arena_rays.gd")

var zone: String = "foresta"


## What moves inside one layer of this painting ("sky", "far", "far2", "mid"...): the far leaves of
## its place in the far layer, and what PAINTING gives that layer. A "rays" entry is shafts of sun
## (arena_rays.gd), the rest are particles.
static func layer_air(location: String, kind: String) -> Array:
	var cfgs: Array = (PAINTING.get(location, {}) as Dictionary).get(kind, [])
	if kind == "far":
		cfgs = FAR_LEAVES.get(location.get_slice("/", 0), []) + cfgs
	var out := []
	for cfg: Dictionary in cfgs:
		if cfg["shape"] == "rays":
			var r := ArenaRays.new()
			r.setup(cfg)
			out.append(r)
		else:
			out.append(_make_layer(cfg))
	return out


## Painted place ("tana_palude/2", "rovine", "caverna"...) -> the zone whose air it gets.
static func zone_of(location: String) -> String:
	var loc := location.get_slice("/", 0).trim_prefix("tana_")
	match loc:
		"palude", "rovine", "foresta", "monti":
			return loc
		"caverna":
			return "rovine"
		"osservatorio":
			return "monti"
	return "foresta"


## foul: the land under foul weather now ("" if none). Its weather blows here too if this place
## is in that land: all of it under the open sky, inside a lair only what hangs in the air.
## front: this one goes over the knights (game.gd), with only the weather's front layers.
func setup(location: String, foul: String = "", front := false) -> void:
	zone = zone_of(location)
	var where := weather_here(location, foul)
	var sets: Array = [] if front else [LAYERS[zone], (PAINTING.get(location, {}) as Dictionary).get("air", [])]
	if where == "out":
		sets.append((WEATHER_FRONT if front else WEATHER).get(zone, []))
	elif where == "in":
		sets.append(WEATHER_FRONT.get(zone, []) if front else WEATHER_INDOOR.get(zone, []))
	for layers: Array in sets:
		for cfg: Dictionary in layers:
			add_child(_make_layer(cfg))


## Is this painted place under the foul weather of `foul`: "out" (its open sky), "in" (one of its
## lairs) or "" (another land, the Observatory, a clear sky).
static func weather_here(location: String, foul: String) -> String:
	if foul.is_empty():
		return ""
	var base := location.get_slice("/", 0)
	if base == foul:
		return "out"
	return "in" if base == "tana_" + foul else ""


static func _make_layer(cfg: Dictionary) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var area: Rect2 = cfg["area"]
	var shape := str(cfg["shape"])
	var tex := _texture(shape)
	var tex_w := float(tex.get_width()) / (2.0 if shape == "bat" else 1.0)
	p.position = area.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area.size * 0.5
	p.amount = int(cfg["amount"])
	p.lifetime = float(cfg["life"])
	p.preprocess = float(cfg["life"])   # already full when the fight opens
	p.randomness = 0.5
	p.texture = tex
	var drift: Vector2 = cfg["drift"]
	p.direction = drift.normalized() if drift.length() > 0.0 else Vector2.RIGHT
	p.spread = float(cfg.get("spread", 12.0 if shape == "bat" else 40.0))
	if bool(cfg.get("align", false)):
		p.particle_flag_align_y = true
	p.initial_velocity_min = drift.length() * 0.5
	p.initial_velocity_max = drift.length() * 1.3
	p.gravity = Vector2(0, float(cfg.get("fall", 0.0)))
	var curl := float(cfg.get("curl", 0.0))
	p.tangential_accel_min = -curl
	p.tangential_accel_max = curl
	var spin := float(cfg.get("spin", 0.0))
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	if spin > 0.0:
		p.angle_max = 360.0
	var sz: Array = cfg["size"]
	p.scale_amount_min = float(sz[0]) / tex_w
	p.scale_amount_max = float(sz[1]) / tex_w
	p.color_ramp = _ramp(cfg["color"], bool(cfg.get("blink", false)))
	var mat := CanvasItemMaterial.new()
	if bool(cfg.get("add", false)):
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if shape == "bat":
		# Two frames, wings up and down, flapping several times a second.
		mat.particles_animation = true
		mat.particles_anim_h_frames = 2
		mat.particles_anim_v_frames = 1
		mat.particles_anim_loop = true
		p.anim_speed_min = float(cfg["life"]) * 5.0
		p.anim_speed_max = float(cfg["life"]) * 7.0
		p.anim_offset_max = 1.0
	p.material = mat
	return p


## Fades in and out over a particle's life; a blinking one flickers on and off in between.
static func _ramp(col: Color, blink: bool) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 0.0))
	if blink:
		for pt: Array in [[0.12, 1.0], [0.28, 0.15], [0.42, 1.0], [0.6, 0.3], [0.74, 1.0], [0.88, 0.1]]:
			g.add_point(float(pt[0]), Color(col, col.a * float(pt[1])))
	else:
		g.add_point(0.18, col)
		g.add_point(0.8, col)
	return g


static var _textures: Dictionary = {}


## Small pictures drawn in code: a soft dot, a glowing dot, a leaf, a wide soft puff of mist,
## and a bat in two frames (wings up | wings down).
static func _texture(shape: String) -> Texture2D:
	if _textures.has(shape):
		return _textures[shape]
	var img: Image
	match shape:
		"mist":
			img = Image.create(64, 24, false, Image.FORMAT_RGBA8)
			for y in 24:
				for x in 64:
					var d := Vector2((x - 31.5) / 31.5, (y - 11.5) / 11.5).length()
					img.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0.0, 1.0 - d), 1.6)))
		"bat":
			img = Image.create(64, 16, false, Image.FORMAT_RGBA8)
			for frame in 2:
				var ox := frame * 32
				for y in 16:
					for x in 32:
						var px := float(x) - 15.5
						var py := float(y) - 8.0
						var a := 0.0
						if Vector2(px / 3.0, (py - 1.0) / 3.5).length() < 1.0:
							a = 1.0   # body
						var ax := absf(px)
						if ax > 2.0 and ax < 15.0:
							# Wing: a curved edge from the body out to the tip, scalloped below.
							var t := (ax - 2.0) / 13.0
							var top := (-6.0 * t + 1.0) if frame == 0 else (4.0 * t - 1.0)
							var thick := 4.0 * (1.0 - t) + 1.0 - 1.2 * absf(sin(t * PI * 3.0))
							if py >= top and py <= top + thick:
								a = 1.0
						img.set_pixel(ox + x, y, Color(1, 1, 1, a))
		_:
			img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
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
						_:
							a = 1.0 - smoothstep(0.5, 1.0, d.length() / 7.5)
					img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_textures[shape] = tex
	return tex
