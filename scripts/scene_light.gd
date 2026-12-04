extends RefCounted
const ResFile = preload("res://scripts/res_file.gd")
## The light of a painted scene, read from the painting itself, so the characters standing in it
## look lit by the same light instead of pasted on top:
##   ambient  colour multiplied onto them (a dark green swamp darkens and greens them),
##   rim      colour and strength (alpha) of the thin light on their edge facing the light,
##   dir      screen direction towards the light (from where the characters stand),
##   shadow   how dark the shadow they cast is (0..1).
## Plus the cast shadow itself: the character's own silhouette, flattened on the ground and
## stretched away from the light.

const SHADOW_SHADER_CODE := """
shader_type canvas_item;
uniform float strength = 0.45;
uniform float soft = 4.0;   // blur, in texture pixels
uniform vec4 crop = vec4(0.0);   // a cropped frame: its place in the whole frame, the frame's size (knight_tint)
varying float opacity;      // modulate's alpha (COLOR in fragment() holds the texture's too)
void vertex() { opacity = COLOR.a; }
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * soft;
	float a = texture(TEXTURE, UV).a * 0.4;
	a += (texture(TEXTURE, UV + vec2(px.x, 0)).a + texture(TEXTURE, UV - vec2(px.x, 0)).a
		+ texture(TEXTURE, UV + vec2(0, px.y)).a + texture(TEXTURE, UV - vec2(0, px.y)).a) * 0.15;
	float v = crop.w > 0.0 ? (UV.y / TEXTURE_PIXEL_SIZE.y + crop.y) / crop.w : UV.y;
	// Fainter far from the feet (the head end of the shadow), darkest where they touch the ground.
	float fade = mix(0.35, 1.0, smoothstep(0.0, 1.0, v)) + 0.9 * smoothstep(0.8, 0.97, v);
	COLOR = vec4(0.02, 0.015, 0.03, a * strength * fade * opacity);
}
"""

## Neutral light: what a scene with no painting gets.
const NEUTRAL := {"ambient": Color(1, 1, 1), "rim": Color(1, 0.9, 0.7, 0.0), "dir": Vector2(-0.4, -0.9), "shadow": 0.35, "bump": 0.0}
## How much relief the characters get when a scene has real lights.
const BUMP := 1.0
## How long the cast shadow is (per unit of height), and how flat (the ground at 3/4).
const SHADOW_LEN := 0.55
const SHADOW_FLAT := 0.32
## Painted fires (find_fires): at most this much green per red (a flame is orange, sunlit moss and
## leaves are yellower), only above this share of the canvas (the floor has no fires), and how
## bright their light is on the characters.
const FIRE_GREEN := 0.72
const FIRE_FLOOR := 0.58
const FIRE_ENERGY := 1.3

static var _shadow_shader: Shader = null
static var _cache: Dictionary = {}


## Reads the light of a painting. `stand`: where the characters stand, as a share of the canvas.
## `src`: the painting already read, if the caller has it (a 2560 px PNG: ~35 ms each time it is
## read, and the arena read it three times as the fight began: a stutter).
static func analyse(path: String, stand := Vector2(0.5, 0.78), src: Image = null) -> Dictionary:
	var key := path + str(stand)
	if _cache.has(key):
		return _cache[key]
	var light := NEUTRAL.duplicate()
	var img: Image = src
	if img == null and ResFile.exists(path):
		img = ResFile.image(path)
	if img != null:
		light = from_image(img, stand)
	_cache[key] = light
	return light


static func from_image(src: Image, stand := Vector2(0.5, 0.78)) -> Dictionary:
	var img := src.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.resize(64, 36, Image.INTERPOLATE_BILINEAR)
	var sum := Color(0, 0, 0)
	var lums: Array = []
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			sum += c
			lums.append([c.get_luminance(), x, y])
	var n := float(img.get_width() * img.get_height())
	var avg := Color(sum.r / n, sum.g / n, sum.b / n)
	var avg_l := avg.get_luminance()
	# The brightest 3%: where the light comes from (sky, fire, torches) and its colour.
	lums.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var top := maxi(1, int(n * 0.03))
	var centre := Vector2.ZERO
	var hot := Color(0, 0, 0)
	var hot_l := 0.0
	for i in top:
		var e: Array = lums[i]
		var w := float(e[0])
		centre += Vector2(float(e[1]) + 0.5, float(e[2]) + 0.5) * w
		hot += img.get_pixel(int(e[1]), int(e[2])) * w
		hot_l += w
	centre /= hot_l
	hot = Color(hot.r / hot_l, hot.g / hot_l, hot.b / hot_l)
	var spot := Vector2(centre.x / img.get_width(), centre.y / img.get_height())
	var dir := spot - stand
	dir = dir.normalized() if dir.length() > 0.05 else Vector2(-0.4, -0.9)
	# Ambient: the painting's hue, gently, and its brightness (a dark cave darkens them).
	var hue := _unit(avg)
	var tint := Color(1, 1, 1).lerp(hue, 0.35)
	var bright := clampf(0.55 + avg_l * 1.4, 0.72, 1.05)
	var ambient := Color(tint.r * bright, tint.g * bright, tint.b * bright)
	# Rim: the colour of the light, as strong as the light stands out from the scene.
	var contrast := clampf((hot_l / top - avg_l) * 1.3, 0.15, 0.75)
	var rim := _unit(hot).lerp(Color(1, 1, 1), 0.25)
	rim.a = contrast
	return {"ambient": ambient, "rim": rim, "dir": dir, "shadow": clampf(0.25 + contrast * 0.5, 0.25, 0.6), "bump": BUMP}


static func _unit(c: Color) -> Color:
	var m := maxf(c.r, maxf(c.g, c.b))
	return Color(c.r / m, c.g / m, c.b / m) if m > 0.001 else Color(1, 1, 1)


## Sets the light on a character drawn with knight_tint.gdshader. `facing`: -1 when the picture
## is mirrored (the rim must stay on the side of the light). `rim_px`: rim width, texture pixels.
static func apply(mat: ShaderMaterial, light: Dictionary, facing := 1.0, rim_px := 5.0) -> void:
	var a: Color = light["ambient"]
	mat.set_shader_parameter("ambient", Vector3(a.r, a.g, a.b))
	mat.set_shader_parameter("rim_color", light["rim"])
	var d: Vector2 = light["dir"]
	mat.set_shader_parameter("rim_dir", Vector2(d.x * signf(facing if facing != 0.0 else 1.0), d.y) * rim_px)
	mat.set_shader_parameter("flip_x", signf(facing if facing != 0.0 else 1.0))
	mat.set_shader_parameter("bump", float(light.get("bump", 0.0)))


## Real lights for a painting, to add under `parent` (whose local space is the painting's, in
## pixels, centred): one flickering light per fire found, plus the scene's key light from the
## direction of its brightest part. Both light only the characters (light_mask bit FireLight.MASK).
static func add_lights(parent: Node2D, path: String, size: Vector2, light: Dictionary, src: Image = null) -> int:
	var FireLight = load("res://scripts/fire_light.gd")
	var n := 0
	for f: Dictionary in find_fires(path, 6, src):
		var c: Color = f["color"]
		var l: PointLight2D = FireLight.make(c.lerp(Color(1.0, 0.6, 0.25), 0.4), size.y * 0.35, FIRE_ENERGY)
		l.position = ((f["uv"] as Vector2) - Vector2(0.5, 0.5)) * size
		parent.add_child(l)
		n += 1
	var key := DirectionalLight2D.new()
	var rim: Color = light["rim"]
	key.color = Color(rim.r, rim.g, rim.b)
	key.energy = 0.35 + 0.5 * rim.a
	key.height = 0.45
	key.range_item_cull_mask = FireLight.MASK
	key.blend_mode = Light2D.BLEND_MODE_ADD
	var d: Vector2 = light["dir"]
	key.rotation = Vector2.DOWN.angle_to(-d)   # it shines away from where the light is
	parent.add_child(key)
	return n


## A sprite that draws `of`'s silhouette as its shadow. Add it under the same parent, before it.
static func make_shadow(light: Dictionary) -> Sprite2D:
	if _shadow_shader == null:
		_shadow_shader = Shader.new()
		_shadow_shader.code = SHADOW_SHADER_CODE
	var s := Sprite2D.new()
	var mat := ShaderMaterial.new()
	mat.shader = _shadow_shader
	mat.set_shader_parameter("strength", float(light["shadow"]))
	s.material = mat
	return s


## Copies the picture of `of` onto its shadow and lays it on the ground. `parent_scale`: the
## scale of the node both hang from (the shadow must lie the same way whatever the facing).
## The sprite's own origin must be at the feet.
static func lay_shadow(sh: Sprite2D, of: Sprite2D, light: Dictionary, parent_scale := Vector2.ONE) -> void:
	sh.texture = of.texture
	sh.centered = of.centered
	sh.offset = of.offset
	sh.flip_h = of.flip_h
	sh.region_enabled = of.region_enabled
	sh.region_rect = of.region_rect
	sh.visible = of.visible and of.texture != null
	var d: Vector2 = light["dir"]
	# Away from the light: sideways by its x, and always a little towards the viewer.
	var dx := -d.x * SHADOW_LEN
	var dy := SHADOW_FLAT
	# A point of the picture at height h above the feet lands h*dy below them and h*dx aside,
	# in world terms; the parent's scale (which may mirror the facing) is undone.
	var ps := Vector2(parent_scale.x if parent_scale.x != 0.0 else 1.0, parent_scale.y if parent_scale.y != 0.0 else 1.0)
	var k := absf(of.scale.y) * absf(ps.y)
	sh.transform = Transform2D(Vector2(of.scale.x, 0.0), -k * Vector2(dx / ps.x, dy / ps.y), of.position)


## Same, for a shadow hung from the sprite itself (add it with show_behind_parent = true).
## `foot`: where the feet are in the sprite's own coordinates (0, 0 when its offset puts them
## at its origin).
static func lay_child_shadow(sh: Sprite2D, of: Sprite2D, light: Dictionary, foot := Vector2.ZERO) -> void:
	sh.texture = of.texture
	sh.centered = of.centered
	sh.offset = of.offset
	sh.flip_h = of.flip_h
	sh.region_enabled = of.region_enabled
	sh.region_rect = of.region_rect
	sh.visible = of.texture != null
	var d: Vector2 = light["dir"]
	var dx := -d.x * SHADOW_LEN
	var dy := SHADOW_FLAT
	var sx := of.scale.x if of.scale.x != 0.0 else 1.0
	var sy := absf(of.scale.y) if of.scale.y != 0.0 else 1.0
	# Height above the feet (foot.y - y) goes along the ground: dx aside (in world terms, so
	# undo the sprite's own scale and mirroring) and dy towards the viewer.
	var y_axis := Vector2(-sy * dx / sx, -dy)
	sh.transform = Transform2D(Vector2(1, 0), y_axis, Vector2(0.0, foot.y) - foot.y * y_axis)


## The fires of a painting (torches, braziers, lit windows): [{uv, size, color}], uv and size
## as shares of the canvas, the biggest first, at most `most`.
static func find_fires(path: String, most := 6, src: Image = null) -> Array:
	var key := "fires:" + path
	if _cache.has(key):
		return _cache[key]
	var out: Array = []
	_cache[key] = out
	var img: Image = src
	if img == null and ResFile.exists(path):
		img = ResFile.image(path)
	if img == null:
		return out
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	var w := 192
	var h := maxi(1, int(192.0 * img.get_height() / img.get_width()))
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var hot := PackedByteArray()
	hot.resize(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			hot[y * w + x] = 1 if c.r > 0.78 and c.g > 0.3 and (c.r - c.b) / c.r > 0.5 and c.get_luminance() > 0.5 else 0
	var seen := PackedByteArray()
	seen.resize(w * h)
	var blobs: Array = []
	for start in w * h:
		if hot[start] == 0 or seen[start] == 1:
			continue
		var stack := [start]
		seen[start] = 1
		var n := 0
		var sum := Vector2.ZERO
		var col := Color(0, 0, 0)
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var px := i % w
			var py := i / w
			n += 1
			sum += Vector2(px + 0.5, py + 0.5)
			col += img.get_pixel(px, py)
			for nb: int in [i - 1, i + 1, i - w, i + w]:
				if nb < 0 or nb >= w * h or (absi(nb % w - px) > 1):
					continue
				if hot[nb] == 1 and seen[nb] == 0:
					seen[nb] = 1
					stack.append(nb)
		# A fire is small and stands out of the dark around it (a sunlit patch does not).
		var ctr := Vector2(sum.x / n, sum.y / n)
		var ring := 0.0
		var rn := 0
		var rad := sqrt(float(n)) + 3.0
		for k in 16:
			var q := ctr + Vector2.from_angle(TAU * k / 16.0) * rad
			if q.x >= 0.0 and q.y >= 0.0 and q.x < w and q.y < h:
				ring += img.get_pixel(int(q.x), int(q.y)).get_luminance()
				rn += 1
		var dark_around := rn > 0 and ring / rn < 0.42
		# A flame is orange (green well under red); sunlit moss, leaves and stone are yellower.
		var orange := col.g < col.r * FIRE_GREEN
		# Nothing burns on the floor the fighters walk on: a bright patch there is sun or a
		# reflection, and a light there would glare on whoever walks through it.
		var off_floor := sum.y / n / h < FIRE_FLOOR
		if n >= 2 and n <= 90 and dark_around and orange and off_floor:
			blobs.append({"uv": Vector2(sum.x / n / w, sum.y / n / h), "size": sqrt(float(n)) / w,
				"color": _unit(Color(col.r / n, col.g / n, col.b / n)), "n": n})
	blobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["n"] > b["n"])
	for b: Dictionary in blobs.slice(0, most):
		out.append(b)
	return out
