shader_type canvas_item;
// The smoke of a painted fire rising (arena_view.gd, PAINTING "fumo"): its picture, cut out of the
// layer, carried slowly upward (two copies sliding and taking turns, so it never jumps back), swaying
// more the higher it goes and thinning at the top.

uniform float rise_px = 26.0;   // how far one copy climbs before the other takes over, picture px
uniform float speed = 0.22;     // turns per second
uniform float sway_px = 6.0;    // how far it sways sideways at the top
uniform float phase = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

vec4 at(sampler2D tex, vec2 uv, float p, vec2 px_size) {
	float up = 1.0 - uv.y;   // 0 at the bottom, 1 at the top
	vec2 px = uv / px_size;
	float t = TIME + phase;
	float sway = (noise(vec2(px.y * 0.02 + p * 3.0, t * 0.5)) * 0.8 + 0.35 * sin(px.y * 0.05 - t * 1.3)) * sway_px * up;
	// sampled from lower down: the smoke moves up; less so at the bottom, where it leaves the flame
	vec2 off = vec2(-sway, p * rise_px * (0.3 + 0.7 * up)) * px_size;
	return texture(tex, uv + off);
}

void fragment() {
	float t = (TIME + phase) * speed;
	float p1 = fract(t);
	float p2 = fract(t + 0.5);
	float w1 = 1.0 - abs(p1 * 2.0 - 1.0);   // each copy fades in and out as it climbs
	vec4 c = at(TEXTURE, UV, p1, TEXTURE_PIXEL_SIZE) * w1 + at(TEXTURE, UV, p2, TEXTURE_PIXEL_SIZE) * (1.0 - w1);
	// thinner, breathing, toward the top
	float up = 1.0 - UV.y;
	c.a *= mix(1.0, 0.55 + 0.25 * noise(vec2(UV.x * 6.0, TIME * 0.7)), smoothstep(0.35, 1.0, up));
	COLOR = c;
}
