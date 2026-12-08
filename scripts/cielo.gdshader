shader_type canvas_item;
// The sky layer of an arena painting (arena_view.gd), and the low clouds in front of it (clouds.png):
// the clouds drift sideways and change shape, as if the wind up there were pushing them. Displacements
// are in canvas pixels; the sky layer is wider than the screen, so the slow pan never shows its edge.
// The low clouds tile sideways and drift on for ever ("scroll"), faster than the sky behind them.

uniform float pan_px = 40.0;     // how far the whole sky drifts, back and forth over minutes
uniform float warp_px = 7.0;     // how much the clouds change shape
uniform float boil_px = 0.0;     // the clouds slowly boiling: their edges swell and fray
uniform float scroll = 0.0;      // canvas px per second, drifting on (the texture must repeat)

// Lightning (arena_flash.gd), 0..1. It lights up inside a cloud at flash_at (UV), the clouds' lighter
// parts and edges most; flash_wide is how much of it lights the whole sky evenly (a near bolt).
uniform float flash = 0.0;
uniform vec2 flash_at = vec2(0.65, 0.2);
uniform float flash_r = 0.2;     // the glow's radius, as a share of the height
uniform float flash_wide = 1.0;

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

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 - 1.9) * 0.15;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec2 off;
	off.x = pan_px * sin(t * 0.012)
		+ warp_px * (sin(t * 0.11 + uv.y * 7.0 + uv.x * 3.0) * 0.6 + sin(t * 0.07 - uv.x * 5.0 + uv.y * 2.0) * 0.4);
	off.y = warp_px * 0.4 * sin(t * 0.09 + uv.x * 6.0 - uv.y * 3.0);
	if (boil_px > 0.0) {
		// Slow, broad, ever-changing: the shapes roll over rather than slide (wraps with the tiling).
		vec2 q = vec2(uv.x * 6.0, uv.y * 4.0);
		off += boil_px * vec2(fbm(q + vec2(t * 0.05, -t * 0.03)), 0.6 * fbm(q + vec2(9.2 - t * 0.04, 4.1 + t * 0.035)));
	}
	off *= TEXTURE_PIXEL_SIZE;
	vec2 at = uv + off;
	if (scroll != 0.0) {
		at.x = fract(at.x - t * scroll * TEXTURE_PIXEL_SIZE.x);
		at.y = clamp(at.y, TEXTURE_PIXEL_SIZE.y * 0.5, 1.0 - TEXTURE_PIXEL_SIZE.y * 0.5);
		COLOR = texture(TEXTURE, at);
	} else {
		COLOR = texture(TEXTURE, clamp(at, TEXTURE_PIXEL_SIZE * 0.5, 1.0 - TEXTURE_PIXEL_SIZE * 0.5));
	}
	if (flash > 0.0) {
		vec2 d = (uv - flash_at) * vec2(TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x, 1.0);
		float spot = exp(-dot(d, d) / (flash_r * flash_r));
		float lum = dot(COLOR.rgb, vec3(0.3, 0.5, 0.2));
		float thin = smoothstep(0.12, 0.55, lum);   // the lighter, thinner parts let the light through
		float lit = flash_wide + (1.0 - flash_wide) * 0.15 + spot * (1.2 + 1.8 * thin);
		vec3 tint = vec3(0.9, 0.95, 1.1);
		COLOR.rgb *= 1.0 + flash * lit * tint;
		COLOR.rgb += flash * spot * 0.22 * tint;   // even the darkest cloud glows from inside
	}
}
