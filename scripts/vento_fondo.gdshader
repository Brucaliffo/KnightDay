shader_type canvas_item;
// Wind in the far and middle layers of an arena painting (arena_view.gd WIND): the canopy sways, the trunks
// barely, the ground not at all. Now and then a gust crosses the wood from left to right, and the
// coloured foliage flutters a little on top of the sway. Displacements are in canvas pixels.

uniform float strength = 1.0;      // 0 still .. 1 the forest's wind
uniform float sway_px = 11.0;       // the slow sway of the crowns
uniform float gust_px = 6.0;        // a gust passing
uniform float flutter_px = 2.6;    // the leaves' flutter
uniform float ground = 0.6;        // where the painted ground starts (share of the height): still below
uniform float top_full = 0.1;      // above this the sway is full

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Smooth value noise, so the flutter comes in clumps and not in stripes.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y) * 2.0 - 1.0;
}

uniform float flash = 0.0;       // a lightning flash lighting it up (arena_flash.gd), 0..1

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float h = smoothstep(ground, top_full, uv.y);   // 0 on the ground, 1 in the crowns
	h *= h;
	float sway = sin(t * 0.55 + uv.x * 5.0 + uv.y * 2.0) * 0.6 + sin(t * 0.93 - uv.x * 9.0 + uv.y * 4.0) * 0.4;
	// A gust: a slow wave crossing from the left, felt for a few seconds every ~24 s.
	// Broad and smooth across the painting: a gust that changed quickly from place to place twisted
	// the branches instead of moving them.
	float g = max(sin(t * 0.26 - uv.x * 1.2), 0.0);
	float gust = pow(g, 4.0) * (0.85 + 0.15 * sin(t * 1.3));
	// The leaves: the coloured, not too dark parts of the painting.
	vec4 src = texture(TEXTURE, uv);
	float mx = max(src.r, max(src.g, src.b));
	float mn = min(src.r, min(src.g, src.b));
	float leafy = smoothstep(0.22, 0.5, (mx - mn) / max(mx, 0.001)) * smoothstep(0.08, 0.25, mx);
	vec2 q = uv * vec2(60.0, 40.0);
	float fx = noise(q + vec2(t * 1.7, t * 0.6));
	float fy = noise(q * 1.3 + vec2(17.0 - t * 1.1, t * 1.4));
	vec2 off;
	off.x = (sway * sway_px + gust * gust_px) * h + fx * flutter_px * leafy * h;
	off.y = (sway * 0.15 * sway_px + gust * 0.2 * gust_px) * h + fy * flutter_px * leafy * h;
	off *= strength * TEXTURE_PIXEL_SIZE;
	COLOR = texture(TEXTURE, clamp(uv + off, TEXTURE_PIXEL_SIZE * 0.5, 1.0 - TEXTURE_PIXEL_SIZE * 0.5));
	COLOR.rgb *= 1.0 + flash * vec3(0.9, 0.95, 1.1);   // lightning (arena_flash.gd)
}
