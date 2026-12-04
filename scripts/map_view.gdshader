shader_type canvas_item;
// The map seen from a tilted camera, as a screen effect over the world (under the HUD):
// the near (bottom) part of the screen is magnified, the far (top) part shrinks towards a
// hazy horizon, and the corners darken.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float tilt = 0.22;          // 0 = straight down; how much bigger the bottom row is
uniform vec4 haze : source_color = vec4(0.72, 0.74, 0.78, 0.42);  // far haze colour, alpha at the top
uniform float haze_reach = 0.38;    // share of the screen height the haze comes down to
uniform float vignette = 0.38;
// Grading: more contrast and colour, warm lights and cool shadows (as in late afternoon sun).
uniform float contrast = 1.16;
uniform float saturation = 1.12;
uniform vec3 warm = vec3(1.06, 1.0, 0.9);
uniform vec3 cool = vec3(0.9, 0.96, 1.06);
uniform float lift = 0.04;
// Painted over like the arenas (tools/dipingi_sfondi.py, knight_tint.gdshader "paint"): ground, props,
// towns and knights turned into flat dabs of paint (a Kuwahara filter on the screen), highlights
// compressed, colours calmed, darks deepened. paint 0: off. paint_radius: dab size at 1080 lines.
uniform float paint = 1.0;
uniform float paint_radius = 3.5;   // smaller than the arenas: the map is seen from far, its detail is small

vec3 dab(sampler2D tex, vec2 uv, vec2 px, float r) {
	float s = r * 0.45;
	float lod = max(0.0, log2(s) - 1.0);
	vec3 num = vec3(0.0);
	float den = 0.0;
	for (int k = 0; k < 8; k++) {
		float ang = float(k) * 0.785398;
		vec2 ctr = uv + vec2(cos(ang), sin(ang)) * r * 0.7 * px;
		vec3 sum = vec3(0.0);
		float sl = 0.0, sl2 = 0.0;
		for (int i = 0; i < 5; i++) {
			vec2 o = i == 0 ? vec2(0.0) : (i == 1 ? vec2(s, 0.0) : (i == 2 ? vec2(-s, 0.0) : (i == 3 ? vec2(0.0, s) : vec2(0.0, -s))));
			vec3 t = textureLod(tex, ctr + o * px, lod).rgb;
			float l = dot(t, vec3(0.2126, 0.7152, 0.0722));
			sum += t;
			sl += l;
			sl2 += l * l;
		}
		float m = sl / 5.0;
		float v = max(sl2 / 5.0 - m * m, 0.0);
		float w = 1.0 / pow(2e-3 + v * 10.0, 2.0);
		num += sum / 5.0 * w;
		den += w;
	}
	return num / den;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// Width sampled at height y: 1 at the top, 1 - tilt at the bottom. The vertical mapping
	// keeps the local proportions (its slope follows the width).
	float y = uv.y;
	float total = 1.0 - tilt * 0.5;
	float sy = (y - tilt * y * y * 0.5) / total;
	float w = (1.0 - tilt * y) / total;
	vec2 s = vec2(0.5 + (uv.x - 0.5) * w * total, sy);
	vec3 c = textureLod(screen_tex, s, 0.0).rgb;
	if (paint > 0.0) {
		float lines = 1.0 / SCREEN_PIXEL_SIZE.y;
		c = mix(c, dab(screen_tex, s, SCREEN_PIXEL_SIZE, paint_radius * lines / 1080.0), paint * 0.75);
	}
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.42) * contrast + 0.42 + lift;
	c *= mix(cool, warm, smoothstep(0.15, 0.6, l));
	c = clamp(c, 0.0, 1.0);
	// Far haze.
	float h = haze.a * pow(1.0 - smoothstep(0.0, haze_reach, y), 1.6);
	c = mix(c, haze.rgb, h);
	if (paint > 0.0) {
		// The painted arenas' tone: no burning highlights, calmer colours, deeper darks.
		vec3 p = c;
		float pl = dot(p, vec3(0.2126, 0.7152, 0.0722));
		float pl2 = pl > 0.70 ? 0.70 + (pl - 0.70) * 0.5 : pl;
		p *= pl2 / max(pl, 1e-4);
		p = mix(vec3(dot(p, vec3(0.2126, 0.7152, 0.0722))), p, 0.88);
		p = pow(clamp(p, 0.0, 1.0), vec3(1.08));
		c = mix(c, p, paint);
	}
	// Vignette.
	vec2 v = (uv - 0.5) * vec2(1.0, 1.25);
	c *= 1.0 - vignette * smoothstep(0.35, 0.85, length(v));
	COLOR = vec4(c, 1.0);
}
