shader_type canvas_item;
// Map ground: four tileable painted terrains blended by a low-res zone mask (the sprite's own
// texture, R=palude G=rovine B=foresta A=monti). Borders are softened by blurring the mask
// and broken up by a "height blend" (brighter bits of a terrain poke through first).
// Tiling is hidden by mixing a second, rotated sample of each terrain through a noise mask.

uniform sampler2D t_palude : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D t_rovine : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D t_foresta : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D t_monti : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D macro : filter_linear;   // R: brightness noise, G: variant selector
uniform vec2 map_size = vec2(9000.0, 6000.0);
uniform vec2 mask_texel = vec2(0.00222, 0.00333);
uniform float tile = 720.0;                 // world units per texture repeat
uniform float edge_dark = 900.0;            // map border darkening distance
// Relief: the painting's brightness read as height (bright = high), lit by the map sun (the
// same light the knights' shadows follow), plus broad rolling hills from the macro noise.
uniform vec2 sun = vec2(-0.4, -0.9);        // screen direction towards the light
uniform float relief = 0.55;                // fine relief strength
uniform float relief_step = 1.6;            // world units between the height samples
uniform float hills = 0.22;                 // broad hills strength
uniform vec4 zone_relief = vec4(0.8, 1.0, 0.9, 1.4);   // per zone: palude rovine foresta monti
uniform float glints = 1.0;                 // sparkles on the marsh water

float lum(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }

vec3 sample2(sampler2D t, vec2 uv, vec2 uv2, float sel) {
	return mix(texture(t, uv).rgb, texture(t, uv2).rgb, sel);
}

void fragment() {
	vec2 world = UV * map_size;
	vec2 uv = world / tile;
	// Second sample: rotated ~37 degrees, other scale and offset.
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 uv2 = rot * uv * 0.83 + vec2(0.37, 0.71);
	vec4 m = texture(macro, UV);
	float sel = smoothstep(0.42, 0.58, m.g);

	vec4 w = vec4(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			w += texture(TEXTURE, UV + vec2(float(x), float(y)) * mask_texel * 2.5);
		}
	}
	w /= 9.0;

	vec3 c0 = sample2(t_palude, uv, uv2, sel);
	vec3 c1 = sample2(t_rovine, uv, uv2, sel);
	vec3 c2 = sample2(t_foresta, uv, uv2, sel);
	vec3 c3 = sample2(t_monti, uv, uv2, sel);
	vec4 h = vec4(lum(c0), lum(c1), lum(c2), lum(c3));
	vec4 v = w * (0.55 + h * 1.4);
	float mx = max(max(v.x, v.y), max(v.z, v.w));
	vec4 wt = max(v - vec4(mx - 0.12), vec4(0.0));
	wt /= max(wt.x + wt.y + wt.z + wt.w, 1e-4);
	vec3 c = c0 * wt.x + c1 * wt.y + c2 * wt.z + c3 * wt.w;

	// Fine relief: brightness one step towards the light and one step across.
	vec2 L = normalize(sun);
	vec2 d1 = L * relief_step / tile;
	vec2 d2 = vec2(-L.y, L.x) * relief_step / tile;
	vec2 r1 = rot * d1 * 0.83;
	vec2 r2 = rot * d2 * 0.83;
	float h0 = lum(c);
	float h1 = lum(sample2(t_palude, uv + d1, uv2 + r1, sel) * wt.x + sample2(t_rovine, uv + d1, uv2 + r1, sel) * wt.y
		+ sample2(t_foresta, uv + d1, uv2 + r1, sel) * wt.z + sample2(t_monti, uv + d1, uv2 + r1, sel) * wt.w);
	float h2 = lum(sample2(t_palude, uv + d2, uv2 + r2, sel) * wt.x + sample2(t_rovine, uv + d2, uv2 + r2, sel) * wt.y
		+ sample2(t_foresta, uv + d2, uv2 + r2, sel) * wt.z + sample2(t_monti, uv + d2, uv2 + r2, sel) * wt.w);
	float zr = dot(wt, zone_relief);
	// Ground rising towards the light turns its back to it (shade); falling, it faces it (lit).
	// The cross slope only roughens a little.
	float lit = (h0 - h1) * 6.0 - abs(h2 - h0) * 1.5;
	c *= 1.0 + clamp(lit, -0.45, 0.45) * relief * zr;

	// Broad hills: the slope of the macro noise, lit by the same sun.
	vec2 mt = mask_texel * 3.0;
	float m1 = texture(macro, UV + L * mt).r;
	float m2 = texture(macro, UV - L * mt).r;
	c *= 1.0 + clamp((m1 - m2) * 4.0, -1.0, 1.0) * hills * zr;

	// Marsh water (the teal patches of the swamp painting): slow ripples and sparkles.
	float water = wt.x * smoothstep(0.015, 0.07, c0.b - c0.r) * smoothstep(0.05, 0.2, c0.b);
	if (water > 0.01) {
		vec2 q = world * 0.045;
		float ripple = sin(q.x * 1.3 + TIME * 1.1 + sin(q.y * 0.9 + TIME * 0.6) * 2.0)
			* sin(q.y * 1.1 - TIME * 0.8 + sin(q.x * 0.7) * 2.0);
		c += vec3(0.05, 0.07, 0.08) * ripple * water;
		vec2 cell = floor(world / 9.0);
		float rnd = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float blink = pow(max(0.0, sin(TIME * (1.5 + rnd * 2.5) + rnd * 40.0)), 24.0);
		c += vec3(0.75, 0.85, 0.8) * blink * step(0.93, rnd) * water * glints;
	}

	c *= mix(0.82, 1.12, m.r);
	float e = min(min(world.x, map_size.x - world.x), min(world.y, map_size.y - world.y)) / edge_dark;
	c *= mix(0.55, 1.0, clamp(e, 0.0, 1.0));
	COLOR = vec4(c, 1.0);
}
