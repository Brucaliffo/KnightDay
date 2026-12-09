shader_type canvas_item;
// Props on the map (trees, rocks, logs, signposts...). Each picture was painted with a patch of
// lit grass under it, which sat on the darker ground like a sticker. The low part of the prop
// now frays and dissolves at its outline (deep inside the shape it stays), darkens toward the
// ground's colour, and the whole prop is graded down to the terrain's light.
// Props that sway in the wind (amount > 0): the crown bends, the foot stays put.

uniform float amount = 0.0;     // sway at the top, in texture pixels
uniform float speed = 1.2;
uniform float flat_prop = 0.0;  // 1: lies on the ground (pond, ring): the whole edge frays
uniform float ground_from = 0.55;  // UV.y where the base starts to melt into the ground
uniform float reach = 28.0;     // how far in from the outline the fraying goes, texture pixels
uniform float darken = 0.5;
uniform vec3 ground : source_color = vec3(0.20, 0.16, 0.10);
uniform float grade = 0.88;     // overall light, to sit with the terrain
uniform float desat = 0.15;
uniform float ground_mix = 0.3;    // how much the frayed outline takes the ground's colour
uniform float land_tint = 0.0;     // the whole prop a little towards the ground's hue
uniform float base_tint = 0.0;     // the whole low part turned to the ground's hue (its own light kept):
                                   // a grassy foot on sand stops reading as a patch of another land

varying float sway;
varying vec4 tint;    // modulate (COLOR in fragment() already holds the texture too)

void vertex() {
	tint = COLOR;
	vec2 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 + at.x * 0.0012 - at.y * 0.0007);
	sway = (sin(TIME * speed + at.x * 0.013 + at.y * 0.007) * 0.7
		+ sin(TIME * speed * 2.3 + at.x * 0.031) * 0.3) * gust;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float up = clamp(1.0 - UV.y / 0.9, 0.0, 1.0);   // the bottom tenth (roots, base) stays still
	vec2 uv = UV - vec2(sway * amount * up * up * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	float low = flat_prop > 0.5 ? 1.0 : smoothstep(ground_from, 0.98, UV.y);
	if (low > 0.0 && c.a > 0.0) {
		// How deep inside the shape this pixel is: the mean alpha around it.
		float m = 0.0;
		for (int i = 0; i < 8; i++) {
			float t = float(i) * 0.785398;
			vec2 d = vec2(cos(t), sin(t)) * TEXTURE_PIXEL_SIZE * reach;
			m += texture(TEXTURE, uv + d).a + texture(TEXTURE, uv + d * 0.45).a;
		}
		m /= 16.0;
		vec2 px = UV / TEXTURE_PIXEL_SIZE;
		float n = vnoise(px / 7.0) * 0.65 + vnoise(px / 2.5) * 0.35;
		float keep = smoothstep(0.55, 0.97, m + (n - 0.5) * 0.55);
		c.a *= mix(1.0, keep, low);
		float edge = low * (1.0 - smoothstep(0.6, 1.0, m));
		c.rgb *= 1.0 - darken * (0.45 * low + 0.55 * edge);
		c.rgb = mix(c.rgb, ground, ground_mix * edge);
		if (base_tint > 0.0) {
			float lg = max(dot(ground, vec3(0.3, 0.55, 0.15)), 0.05);
			vec3 hue = ground * (dot(c.rgb, vec3(0.3, 0.55, 0.15)) / lg);
			c.rgb = mix(c.rgb, hue, base_tint * low * (0.5 + 0.5 * edge));
		}
	}
	float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	c.rgb = mix(c.rgb, vec3(l), desat) * grade;
	if (land_tint > 0.0) {   // the whole prop takes on the land's colour a little: the same air and light
		float lg = max(dot(ground, vec3(0.3, 0.55, 0.15)), 0.05);
		c.rgb = mix(c.rgb, ground * (dot(c.rgb, vec3(0.3, 0.55, 0.15)) / lg), land_tint);
	}
	COLOR = c * tint;
}
