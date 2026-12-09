shader_type canvas_item;
// Recolours the knight's white cloth (tabard, plume, shield face) with the player colour,
// and flashes red when hit. Cloth = light, low-saturation pixels that lean to yellow (green over
// blue); the painted steel is warm too, but pinker, so it is left alone.
// Beheading: the head is cut_rect (texture UV: x0, y0, x1, y1) plus any plume pixels above
// the neck line (cut_rect.w). cut_mode 1 hides the head (body), 2 keeps only the head.

uniform vec3 tint = vec3(0.36, 0.52, 0.80);
uniform float flash = 0.0;
uniform float gain = 1.0;           // brightness, per monster (1 = as painted)
uniform float lift = 1.0;           // gamma, per monster: >1 opens the darks, <1 deepens them, the lights stay
uniform float cloth_amount = 0.9;   // 0 for monsters: their rags are not a player colour
// 1: the tinted cloth keeps its folds (its light stretched round the cloth's middle tone) and a
// calmer colour, for a knight drawn small on a painting, where the plain tint reads as a flat
// sticker (village.gd). 0: the plain tint.
uniform float cloth_shade = 0.0;
uniform vec4 cut_rect = vec4(0.0);
uniform int cut_mode = 0;
// A devouring monster's film has the knight in it, plume painted blue (devour.gd): blue
// pixels take the victim's player colour while plume.a is 1.
uniform vec4 plume = vec4(0.0);
// Where the victim is in that film (x0, x1 in texture pixels, amount): right of it he is drawn
// as his own sprite is (no monster gain or lift, his cloth tinted), so the cut does not show.
uniform vec3 prey = vec3(0.0);
// The scene's light (scene_light.gd): colour multiplied in, and a thin rim of light on the edge
// facing it. rim_dir: towards the light, in texture pixels (its length is the rim width).
uniform vec3 ambient = vec3(1.0);
uniform vec4 rim_color = vec4(1.0, 0.9, 0.7, 0.0);
uniform vec2 rim_dir = vec2(0.0);
// Real 2D lights (torches, braziers): a normal for every pixel, guessed from the picture itself,
// the silhouette rounded like a body (inflated from its edge) plus the painted relief (light and
// dark of the picture). bump 0: flat, no lights. flip_x -1 when the picture is mirrored.
uniform float bump = 0.0;
uniform float flip_x = 1.0;
// The ground line of the frame: x the stored-frame row of the feet, y how far above it the relief and
// the rim fade out. What lies on the ground (the earth and blood of a finisher film) is flat: lit
// as a body it went dark and lost its painting, with a rim of light along its top. y 0: none.
uniform vec2 ground = vec2(0.0);
uniform float ground_lift = 1.8;   // gamma on that ground: >1 opens its darks
uniform vec3 earth_col = vec3(0.0);   // the arena's painted floor (SceneLight "floor"); 0: unknown
uniform float earth_dark = 0.9;       // dug earth, a little darker than the floor round it
// A ghost (monsters.gd "ghost"): how opaque it is at the top of the picture and at the bottom,
// the shroud thinning out towards the tail. 1, 1: solid. Not on the victim in a finisher film.
uniform vec2 ghost = vec2(1.0);
// A raging monster (sprite_knight_view.gd _show_rage): 0..1, a red glow on the edges of the figure
// and a redder cast all over.
uniform float rage = 0.0;
uniform float charge = 0.0;         // a heavy blow being charged: 0..1, a little over 1 as it comes ready (sprite_knight_view.gd)
// Turned to stone by the guardian's gaze (sprite_knight_view.gd, FighterSim.PETRIFIED): the stone has
// climbed him up to stored-frame row x (from his feet), its rough edge y pixels tall. y 0: no stone.
uniform vec2 stone = vec2(0.0);
// A frame cropped to its figure (sprite_knight_view.gd): x, y where this texture sits in the stored
// frame, z, w the stored frame's size, in pixels. 0: the texture is the whole frame. Every position
// above (cut_rect, prey, the ghost's fade) is in the stored frame.
uniform vec4 crop = vec4(0.0);
// Painted over, like the arena backgrounds (tools/dipingi_sfondi.py), so the figure reads as painted
// by the same hand instead of a crisp render pasted on a painting: pixel detail turned into flat dabs
// of paint (a Kuwahara filter, paint_radius at 1080 lines, scaled with the screen), highlights compressed, colours calmed, shadows deepened.
// paint 0: as stored, 1: fully painted. paint_radius: the size of a dab, in screen pixels.
uniform float paint = 0.0;
// A monster's variant (sprite_knight_view.gd VARIANTS): its colours turned round the hue wheel by
// this many radians, so two of the same monster in one arena do not look like clones.
uniform float hue = 0.0;
// The knight's one-handed sets (knight_spada/ascia/mazza) came out brighter and more saturated than
// the two-handed one seen on the map and in the squares: x gain, y gamma, z saturation bring a frame
// back to the same armour (sprite_knight_view.gd SET_GRADE). (1, 1, 1): as stored.
uniform vec3 set_grade = vec3(1.0);
uniform float paint_radius = 4.5;
// The Castellano's white knight (sprite_knight_view.gd colour 5): armour and cloth washed to a pale,
// cold white, the shading kept. 0: as painted.
uniform float white = 0.0;
// A knight-on-knight finisher film (one sprite, both knights): right of victim_split.x (stored-frame
// pixels; 0: none) is the victim, who is white or not by white_victim, not by the executor's white.
uniform vec2 victim_split = vec2(0.0);
uniform float white_victim = 0.0;
// In fragment() COLOR starts as texture * modulate: multiplying the texture by it squares the
// picture. The modulate alone is the vertex colour.
varying vec4 modulated;

void vertex() {
	modulated = COLOR;
}

// Smooth value noise, 0-1, cells of 1.
float stone_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(12.9898, 78.233))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Thin broken veins in the stone: the borders between random cells (stored-frame pixels), only
// some of them, so they read as cracks and not as a paving.
float stone_cracks(vec2 px) {
	vec2 p = px / 26.0;
	vec2 i = floor(p);
	float d1 = 9.0, d2 = 9.0;
	vec2 near = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 o = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(c + o - p);
			if (d < d1) { d2 = d1; d1 = d; near = c; } else if (d < d2) { d2 = d; }
		}
	}
	float line = 1.0 - smoothstep(0.0, 0.06, d2 - d1);
	float some = step(0.45, fract(sin(dot(near, vec2(41.3, 17.9))) * 5113.7));
	return line * some;
}

// The picture as drawn smaller than stored (big monsters are stored at 480 px and drawn at
// 250-400): four samples spread over the screen pixel's footprint, averaged. One plain sample
// either blurs (mipmaps blend in the half-size copy) or shimmers when the figure moves
// (linear alone skips texels); this is sharp and steady. Mipmaps only past 2 texels per pixel.
vec4 picture(sampler2D tex, vec2 uv) {
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 size = vec2(textureSize(tex, 0));
	float foot = max(length(dx * size), length(dy * size));
	if (foot <= 1.0) {
		return texture(tex, uv);   // drawn at its size or larger
	}
	float lod = max(0.0, log2(foot) - 1.0);
	return 0.25 * (textureLod(tex, uv + 0.125 * dx + 0.375 * dy, lod)
		+ textureLod(tex, uv + 0.375 * dx - 0.125 * dy, lod)
		+ textureLod(tex, uv - 0.125 * dx - 0.375 * dy, lod)
		+ textureLod(tex, uv - 0.375 * dx + 0.125 * dy, lod));
}

// The Kuwahara dab: eight sectors around the pixel, each a small cross of samples; the calmer a
// sector (less variance of light), the more its mean counts, so edges stay and texture goes flat.
// Colours are weighted by alpha, so the empty background around the figure never bleeds in.
vec3 dab(sampler2D tex, vec2 uv, vec3 fallback, float screen_h) {
	vec2 size = vec2(textureSize(tex, 0));
	float foot = max(length(dFdx(uv) * size), length(dFdy(uv) * size));
	float r = paint_radius * screen_h / 1080.0 * max(foot, 0.25);   // in texels
	float s = r * 0.45;
	float lod = max(0.0, log2(s) - 1.0);
	vec2 px = 1.0 / size;
	vec3 num = vec3(0.0);
	float den = 0.0;
	for (int k = 0; k < 8; k++) {
		float ang = float(k) * 0.785398;
		vec2 ctr = uv + vec2(cos(ang), sin(ang)) * r * 0.7 * px;
		vec3 sum = vec3(0.0);
		float sa = 0.0, sl = 0.0, sl2 = 0.0;
		for (int i = 0; i < 5; i++) {
			vec2 o = i == 0 ? vec2(0.0) : (i == 1 ? vec2(s, 0.0) : (i == 2 ? vec2(-s, 0.0) : (i == 3 ? vec2(0.0, s) : vec2(0.0, -s))));
			vec4 t = textureLod(tex, ctr + o * px, lod);
			float l = dot(t.rgb, vec3(0.2126, 0.7152, 0.0722));
			sum += t.rgb * t.a;
			sa += t.a;
			sl += l * t.a;
			sl2 += l * l * t.a;
		}
		if (sa < 0.05) {
			continue;
		}
		float m = sl / sa;
		float v = max(sl2 / sa - m * m, 0.0);
		float w = (sa / 5.0) / pow(2e-3 + v * 10.0, 2.0);
		num += sum / sa * w;
		den += w;
	}
	return den > 0.0 ? num / den : fallback;
}

void fragment() {
	vec4 c = picture(TEXTURE, UV);
	vec3 painted = c.rgb;   // as drawn, before any recolouring: the blood is told by this
	if (set_grade != vec3(1.0)) {
		c.rgb = pow(c.rgb, vec3(set_grade.y)) * set_grade.x;
		c.rgb = mix(vec3(dot(c.rgb, vec3(0.2126, 0.7152, 0.0722))), c.rgb, set_grade.z);
	}
	if (paint > 0.0 && c.a > 0.0) {
		c.rgb = mix(c.rgb, dab(TEXTURE, UV, c.rgb, 1.0 / SCREEN_PIXEL_SIZE.y), paint * 0.75);
	}
	vec2 fpx = UV / TEXTURE_PIXEL_SIZE + crop.xy;          // stored-frame pixel
	vec2 fuv = crop.z > 0.0 ? fpx / crop.zw : UV;          // stored-frame UV
	float blue = plume.a * smoothstep(0.06, 0.16, c.b - c.r);
	c.rgb = mix(c.rgb, clamp(dot(c.rgb, vec3(0.3, 0.59, 0.11)) * plume.rgb * 1.5, 0.0, 1.0), blue);
	float as_knight = prey.z > 0.0 ? prey.z * smoothstep(prey.x, prey.y, fpx.x) : 0.0;
	c.rgb = pow(c.rgb, vec3(1.0 / mix(lift, 1.0, as_knight)));
	c.rgb = min(c.rgb * mix(gain, 1.0, as_knight), vec3(1.0));
	if (hue != 0.0) {   // rotate the chroma in YIQ, light kept; the victim in a finisher film keeps his
		mat3 to_yiq = mat3(vec3(0.299, 0.596, 0.211), vec3(0.587, -0.274, -0.523), vec3(0.114, -0.322, 0.312));
		mat3 to_rgb = mat3(vec3(1.0, 1.0, 1.0), vec3(0.956, -0.272, -1.106), vec3(0.621, -0.647, 1.703));
		vec3 yiq = to_yiq * c.rgb;
		float a = hue * (1.0 - as_knight);
		yiq.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * yiq.yz;
		c.rgb = clamp(to_rgb * yiq, 0.0, 1.0);
	}
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx > 0.0 ? (mx - mn) / mx : 0.0;
	float warm = c.r - c.b;
	float light_warm = smoothstep(0.40, 0.60, mx) * smoothstep(0.02, 0.07, warm);
	float pale = light_warm * (1.0 - smoothstep(0.32, 0.52, sat));   // cloth and steel glints: finds the plume
	float cloth = light_warm * (1.0 - smoothstep(0.42, 0.58, sat)) * smoothstep(0.065, 0.115, c.g - c.b);
	if (cloth_shade > 0.0) {   // also the darker cream along the cloth's torn edges, else a pale fringe stays
		float edge = smoothstep(0.26, 0.42, mx) * smoothstep(0.02, 0.06, warm)
			* (1.0 - smoothstep(0.45, 0.6, sat)) * smoothstep(0.04, 0.09, c.g - c.b);
		cloth = max(cloth, edge * cloth_shade);
	}
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 tinted = clamp(lum * tint * 1.35, 0.0, 1.0);
	if (cloth_shade > 0.0) {
		vec3 calm = mix(vec3(dot(tint, vec3(0.3, 0.59, 0.11))), tint, 0.75);
		vec3 folds = clamp(clamp(0.8 + (lum - 0.61) * 2.4, 0.2, 1.2) * calm * 1.05, 0.0, 1.0);
		tinted = mix(tinted, folds, cloth_shade);
	}
	c.rgb = mix(c.rgb, tinted, cloth * mix(cloth_amount, 0.9, as_knight) * (1.0 - blue));
	float victim = victim_split.x > 0.0 ? smoothstep(victim_split.x - 6.0, victim_split.x + 6.0, fpx.x) : 0.0;
	float whiten = mix(white, white_victim, victim);
	if (whiten > 0.0) {
		float wl = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		vec3 bone = clamp(vec3(0.30 + wl * 1.05) * vec3(0.97, 0.98, 1.0), 0.0, 1.0);
		// The blood stays red. Told on the painted colour: the capes are painted red too, but lighter
		// and less saturated; blood is deep, dark crimson (a cape's darkest folds may keep a hint of it).
		float pv = max(painted.r, max(painted.g, painted.b));
		float ps = pv > 0.0 ? (pv - min(painted.r, min(painted.g, painted.b))) / pv : 0.0;
		float blood = smoothstep(0.80, 0.90, ps) * smoothstep(0.46, 0.38, pv)
			* smoothstep(0.08, 0.18, painted.r - max(painted.g, painted.b));
		c.rgb = mix(c.rgb, bone, whiten * (1.0 - blood));
	}
	if (paint > 0.0) {
		// The same tone as the painted backgrounds: no burning highlights, calmer colours, deeper darks.
		vec3 p = c.rgb;
		float pl = dot(p, vec3(0.2126, 0.7152, 0.0722));
		float knee = 0.70;
		float pl2 = pl > knee ? knee + (pl - knee) * 0.5 : pl;
		p *= pl2 / max(pl, 1e-4);
		p = mix(vec3(dot(p, vec3(0.2126, 0.7152, 0.0722))), p, 0.88);
		p = pow(clamp(p, 0.0, 1.0), vec3(1.08));
		c.rgb = mix(c.rgb, p, paint);
	}
	float on_ground = ground.y > 0.0 ? smoothstep(ground.x - ground.y, ground.x - ground.y * 0.6, fpx.y) : 0.0;
	// That earth is painted near black, in the film's own colours: under the game's dark grade
	// (dark_grade.gdshader) it went to a flat black slab, and opened up it looked pasted on. So it
	// becomes this arena's own soil (earth_col, its painted floor), dug and darker, keeping its
	// light and shade; the blood in it stays blood. Feet and bark standing on it (lighter) are left.
	vec3 lw = vec3(0.2126, 0.7152, 0.0722);
	float earth = on_ground * (1.0 - smoothstep(0.08, 0.22, dot(c.rgb, lw)));
	if (earth > 0.0) {
		vec3 opened = pow(c.rgb, vec3(1.0 / ground_lift));
		vec3 soil = opened;
		if (earth_col != vec3(0.0)) {
			float blood = smoothstep(0.08, 0.22, c.r - max(c.g, c.b));
			vec3 own = earth_col * (dot(opened, lw) / max(dot(earth_col, lw), 0.05)) * earth_dark;
			soil = mix(own, opened, blood);
		}
		c.rgb = mix(c.rgb, soil, earth);
	}
	c.rgb *= ambient;
	if (rim_color.a > 0.0) {
		// Volume: the side towards the light a little brighter, the far side a little darker.
		float side = dot(fuv - vec2(0.5), normalize(rim_dir));
		c.rgb *= 1.0 + side * 0.5 * rim_color.a * (1.0 - on_ground);
		vec2 o = rim_dir * TEXTURE_PIXEL_SIZE;
		float open = 1.0 - 0.5 * (texture(TEXTURE, UV + o).a + texture(TEXTURE, UV + o * 0.5).a);
		c.rgb += rim_color.rgb * rim_color.a * 0.9 * open * c.a * (0.6 + 0.4 * lum) * (1.0 - on_ground);
	}
	if (rage > 0.0) {
		float near = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			near += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * 7.0).a;
		}
		float edge = c.a * (1.0 - near / 8.0);
		c.rgb = mix(c.rgb, c.rgb * vec3(1.3, 0.75, 0.7), 0.5 * rage);
		c.rgb += vec3(1.0, 0.12, 0.05) * edge * 1.6 * rage;
	}
	if (stone.y > 0.0) {
		float n = stone_noise(vec2(fpx.x / 9.0, 0.0)) * 0.7 + stone_noise(fpx / 4.0) * 0.3;
		float rough = (n - 0.5) * stone.y;                       // a ragged line, not a straight one
		float cover = smoothstep(0.0, stone.y * 0.6, fpx.y - stone.x + rough);
		float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		vec3 rock = vec3(0.56, 0.54, 0.5) * (0.45 + 0.9 * l);
		rock *= 1.0 - 0.3 * stone_cracks(fpx);
		rock *= 0.88 + 0.24 * stone_noise(fpx / 15.0);   // mottled
		c.rgb = mix(c.rgb, rock, cover);
		float rim = cover * (1.0 - smoothstep(stone.y * 0.6, stone.y * 1.4, fpx.y - stone.x + rough));
		c.rgb += vec3(0.22, 0.2, 0.16) * rim;                    // the dust where the stone is climbing
	}
	if (charge > 0.0) {
		// Charging a heavy blow: an ember glow climbs its edges, wider as the charge grows.
		float near = 0.0;
		float reach = 3.0 + 9.0 * min(charge, 1.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			near += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * reach).a;
		}
		float edge = c.a * (1.0 - near / 8.0);
		c.rgb = mix(c.rgb, c.rgb * vec3(1.18, 0.95, 0.78), 0.4 * min(charge, 1.0));
		c.rgb += vec3(1.0, 0.48, 0.12) * edge * 2.0 * charge;
	}
	c.rgb = mix(c.rgb, vec3(1.0, 0.35, 0.3), flash * 0.5);
	if (cut_mode != 0) {
		bool in_rect = fuv.x >= cut_rect.x && fuv.x <= cut_rect.z && fuv.y >= cut_rect.y && fuv.y <= cut_rect.w;
		bool head = in_rect || (fuv.y < cut_rect.w && pale > 0.5);
		if (head == (cut_mode == 1)) {
			c.a = 0.0;
		}
	}
	if (bump > 0.0) {
		vec2 g = vec2(0.0);
		for (int i = 1; i <= 3; i++) {
			vec2 r = TEXTURE_PIXEL_SIZE * float(i * i) * 4.0;
			g.x += texture(TEXTURE, UV - vec2(r.x, 0)).a - texture(TEXTURE, UV + vec2(r.x, 0)).a;
			g.y += texture(TEXTURE, UV - vec2(0, r.y)).a - texture(TEXTURE, UV + vec2(0, r.y)).a;
		}
		vec2 q = TEXTURE_PIXEL_SIZE * 1.5;
		vec3 w = vec3(0.3, 0.59, 0.11);
		vec2 d = vec2(dot(texture(TEXTURE, UV - vec2(q.x, 0)).rgb - texture(TEXTURE, UV + vec2(q.x, 0)).rgb, w),
			dot(texture(TEXTURE, UV - vec2(0, q.y)).rgb - texture(TEXTURE, UV + vec2(0, q.y)).rgb, w));
		vec2 n = (g * 0.45 + d * 1.5) * bump * (1.0 - on_ground);
		NORMAL = normalize(vec3(n.x * flip_x, n.y, 1.0));
	} else {
		NORMAL = vec3(0.0, 0.0, 1.0);
	}
	// The ghost is only the monster: the victim's side of the film stays solid all along.
	float victim_side = prey.y > 0.0 ? smoothstep(prey.x, prey.y, fpx.x) : 0.0;
	c.a *= mix(mix(ghost.x, ghost.y, smoothstep(0.3, 0.95, fuv.y)), 1.0, victim_side);
	COLOR = c * modulated;
}

// The scene's real lights only add this much of themselves: on art seen as painted, more burns
// out the colours next to a fire. (Turning the lights themselves down darkens the painting.)
const float LIGHT_TAKEN = 0.55;

void light() {
	float facing_it = max(dot(NORMAL, LIGHT_DIRECTION), 0.0);
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * COLOR.rgb * facing_it * LIGHT_TAKEN, LIGHT_COLOR.a);
}
