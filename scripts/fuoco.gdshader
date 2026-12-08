shader_type canvas_item;
// A painted fire coming alive (arena_view.gd, PAINTING "fuoco"): where the mask says flame, the
// painting is licked upward by rising, wavering tongues and its light flickers. Only flame is taken to
// make flame, so the brazier and the stone round it keep still.

uniform sampler2D mask : filter_linear;   // white where the layer is fire (<layer>_fuoco.png)
uniform float lick_px = 5.0;    // how far the tongues waver sideways, canvas px
uniform float rise = 1.0;       // how fast they climb
uniform float flash = 0.0;      // lightning (arena_flash.gd)
uniform float flicker = 0.0;    // the flame's light right now (fire_glow.gd), so the glow it throws keeps time
uniform bool by_glow = false;   // set when fire_glow.gd drives `flicker`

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

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float m = texture(mask, UV).r;
	COLOR = base;
	if (m > 0.01) {
		float t = TIME * rise;
		vec2 px = UV / TEXTURE_PIXEL_SIZE;   // canvas pixels
		// Noise carried upward (canvas y grows downward), finer near the tips.
		vec2 q = vec2(px.x * 0.045, px.y * 0.03 + t * 2.6);
		float nx = noise(q) + 0.5 * noise(q * 2.1 + vec2(5.2, t * 1.3));
		float ny = noise(q * 1.4 + vec2(9.1, 0.0));
		vec2 off = vec2(nx * lick_px, (0.6 + 0.4 * ny) * lick_px * 1.2) * m * TEXTURE_PIXEL_SIZE;
		float k = texture(mask, UV + off).r;
		vec4 licked = texture(TEXTURE, UV + off);
		COLOR = mix(base, licked, m * k);
		// The light flickers, by itself and in clumps.
		float f = by_glow
			? 0.15 * flicker + 0.04 * noise(vec2(TIME * 7.0, px.y * 0.05))
			: 0.10 * sin(TIME * 9.0 + px.y * 0.02) + 0.12 * noise(vec2(TIME * 5.0, px.x * 0.01));
		COLOR.rgb *= 1.0 + f * m;
	}
	COLOR.rgb *= 1.0 + flash * vec3(0.9, 0.95, 1.1);
}
