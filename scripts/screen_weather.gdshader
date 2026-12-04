shader_type canvas_item;
// The glass between the player and a land under foul weather (world_view.gd, docs/design/clima.md):
// frost creeping in from the edges (snow), drops of water standing and running down (rain), sand
// stuck to the glass and blowing over it (sandstorm), damp misting it from the edges (fog).
// Each amount 0..1; drawn over the whole map, under the names and the HUD.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float frost = 0.0;
uniform float rain = 0.0;
uniform float sand = 0.0;
uniform float fog = 0.0;
uniform float heat = 0.0;   // the air trembling over hot ground (the ruins in a sandstorm), not on the glass

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return s;
}

// Round specks on a grid: `density` of the cells hold one, of radius rmin..rmax (share of a cell).
float specks(vec2 p, float cells, float density, float rmin, float rmax, float seed) {
	vec2 g = p * cells;
	vec2 id = floor(g) + seed;
	vec2 f = fract(g) - 0.5;
	vec2 c = (vec2(hash(id), hash(id + 7.7)) - 0.5) * 0.5;
	float r = mix(rmin, rmax, hash(id + 2.2));
	return step(1.0 - density, hash(id + 5.5)) * smoothstep(r, r * 0.55, length(f - c));
}

// Standing drops on a grid that swell and dry: xy = where in the drop (-1..1 from its middle),
// z = how much drop.
vec3 standing(vec2 p, float cells, float t, float seed, float density) {
	vec2 g = p * cells;
	vec2 id = floor(g) + seed;
	vec2 f = fract(g) - 0.5;
	vec2 c = (vec2(hash(id), hash(id + 7.7)) - 0.5) * 0.55;
	float life = fract(t * 0.1 + hash(id + 3.3) * 9.0);
	float size = (0.08 + 0.16 * hash(id + 1.9)) * smoothstep(0.0, 0.15, life);
	float on = step(1.0 - density, hash(id + 5.1)) * smoothstep(1.0, 0.75, life);
	vec2 d = (f - c) * vec2(1.0, 1.1) / max(size, 1e-3);
	float drop = smoothstep(1.0, 0.85, length(d)) * on;
	return vec3(d * drop, drop);
}

// Drops running down the glass in columns, each leaving a thin wet trail.
vec3 running(vec2 p, float t) {
	float w = 0.13;
	float col = floor(p.x / w);
	float h = hash(vec2(col, 4.2));
	float lx = mod(p.x, w) - w * 0.5;
	float head = fract(t * (0.04 + 0.07 * h) + h * 13.0) * 1.4 - 0.2;
	float xc = (h - 0.5) * w * 0.5 + sin(p.y * 18.0 + h * 6.0) * 0.005;
	float r = 0.011 + 0.006 * h;
	vec2 d = vec2(lx - xc, (p.y - head) * 0.8) / r;
	float alive = step(0.4, h);
	float drop = smoothstep(1.0, 0.85, length(d)) * alive;
	float trail = smoothstep(0.0035, 0.001, abs(lx - xc)) * step(p.y, head) * smoothstep(head - 0.28, head, p.y) * 0.5 * alive;
	return vec3(d * drop + vec2((lx - xc) / 0.0035, 0.0) * trail * 0.4, max(drop, trail));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = uv * vec2(aspect, 1.0);                          // in screen heights
	float edge = min(min(p.x, aspect - p.x), min(p.y, 1.0 - p.y));   // to the nearest edge
	float t = TIME;
	vec2 bend = vec2(0.0);
	float n = fbm(p * 5.0);

	// Heat: the air wobbles in waves rising from the ground, strongest low down.
	if (heat > 0.001) {
		float low = mix(0.35, 1.0, smoothstep(0.2, 0.95, uv.y));
		vec2 q = vec2(p.x * 9.0, p.y * 14.0 + t * 2.2);
		vec2 wob = vec2(vnoise(q) - 0.5, vnoise(q * 1.7 + 11.0) - 0.5);
		wob += 0.5 * vec2(sin(p.y * 70.0 + t * 7.0 + vnoise(q * 0.5) * 6.0), 0.0);
		bend += wob * 0.0055 * heat * low;
	}

	// Frost: from the edges inward, thicker in the corners, ragged; feathery veins of ice.
	float fr = 0.0;
	float veins = 0.0;
	if (frost > 0.001) {
		float corner = 1.0 - smoothstep(0.0, 0.5, length(vec2(min(p.x, aspect - p.x), min(p.y, 1.0 - p.y))));
		float reach = frost * (0.16 + 0.14 * corner);
		fr = 1.0 - smoothstep(reach * 0.25, reach, edge + (n - 0.5) * 0.1);
		// Feathers of ice growing in from the nearest edge: strokes long across it, close along it.
		bool sideways = min(p.x, aspect - p.x) < min(p.y, 1.0 - p.y);
		float along = sideways ? p.y : p.x;
		vec2 fq = vec2(along * 55.0 + fbm(p * 6.0) * 4.0, edge * 6.0 + fbm(p * 9.0 + 2.0));
		float feather = pow(1.0 - abs(vnoise(fq) * 2.0 - 1.0), 9.0);
		float fine = pow(1.0 - abs(vnoise(fq * vec2(2.7, 3.1) + 5.0) * 2.0 - 1.0), 12.0);
		float sparkle = specks(p, 260.0, 0.5, 0.08, 0.2, 7.0);
		veins = (feather * 0.6 + fine * 0.4) * smoothstep(0.1, 0.8, fr) + sparkle * fr * 0.8;
		bend += (vec2(fbm(p * 24.0), fbm(p * 24.0 + 5.0)) - 0.5) * 0.01 * fr;
	}

	// Rain: big and small standing drops, and a few running down.
	float wet = 0.0;
	vec2 dn = vec2(0.0);
	if (rain > 0.001) {
		float keep = smoothstep(0.0, 0.6, rain);
		vec3 a = standing(p, 8.0, t, 0.0, 0.4 * keep);
		vec3 b = standing(p, 19.0, t * 1.3, 40.0, 0.35 * keep);
		vec3 c = running(p, t) * keep;
		vec3 d = a.z > 0.01 ? a : (c.z > 0.01 ? c : b);
		wet = clamp(d.z, 0.0, 1.0);
		dn = d.xy;
		bend -= dn * 0.025 * wet;   // a drop is a little lens: the world bent and turned in it
	}

	// Fog: the glass mists over from the edges, a little clearer here and there.
	float mist = 0.0;
	if (fog > 0.001) {
		float m = fbm(p * 2.5 + vec2(t * 0.015, 0.0));
		mist = (1.0 - smoothstep(0.02, 0.26 * fog + 0.04, edge + (m - 0.5) * 0.18)) * fog;
	}

	vec3 col = texture(screen, uv + bend).rgb;
	// Seen through frost or mist: blurred.
	float blur = max(fr * 0.85, mist);
	if (blur > 0.001) {
		col = mix(col, textureLod(screen, uv + bend, 3.5).rgb, blur);
	}

	// Heat: a faint warm, washed-out glare.
	col = mix(col, col * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), heat * 0.6);

	// Frost: a pale icy film, veins catching the light, a cold cast over all.
	col = mix(col, vec3(0.86, 0.92, 0.98), fr * (0.3 + 0.3 * n));
	col += vec3(0.82, 0.92, 1.0) * veins * 0.22;
	col = mix(col, col * vec3(0.93, 0.97, 1.04), frost * 0.5);

	// Rain: inside a drop the world a touch brighter, a dark rim, a glint at the top left.
	if (rain > 0.001) {
		float len = length(dn);
		float rim = wet * smoothstep(0.7, 1.0, len);
		float glint = wet * (1.0 - smoothstep(0.0, 0.35, length(dn - vec2(-0.35, -0.45))));
		col = mix(col, col * vec3(0.9, 0.94, 0.98), rain * 0.2);
		col *= 1.0 + wet * 0.08 - rim * 0.35;
		col += vec3(1.0) * glint * 0.45;
	}

	// Sand: grains stuck to the glass, heaped at the bottom and in the corners, gusts across, a dusty veil.
	if (sand > 0.001) {
		float bottom = 1.0 - smoothstep(0.0, 0.26 * sand + 0.02, (1.0 - p.y) + (n - 0.5) * 0.14);
		float sides = 1.0 - smoothstep(0.0, 0.12 * sand + 0.01, edge + (n - 0.5) * 0.08);
		float stuck = max(bottom, sides * 0.7);
		float g1 = specks(p, 170.0, 0.75 * stuck, 0.2, 0.4, 0.0);
		float g2 = specks(p, 90.0, 0.35 * stuck + 0.03 * sand, 0.18, 0.32, 11.0);
		float g3 = specks(p, 320.0, 0.8 * stuck, 0.15, 0.35, 23.0);
		float gust = smoothstep(0.62, 0.95, vnoise(vec2(p.x * 2.5 - t * 3.0, p.y * 60.0))) * (0.5 + 0.5 * vnoise(vec2(p.y * 4.0, t * 0.4)));
		col = mix(col, vec3(0.78, 0.6, 0.38), sand * (0.08 + 0.35 * stuck));
		col = mix(col, mix(vec3(0.55, 0.4, 0.24), vec3(0.88, 0.74, 0.52), hash(floor(p * 230.0))), clamp(g1 + g2 + g3 * 0.7, 0.0, 1.0) * sand * 0.9);
		col += vec3(0.9, 0.74, 0.5) * gust * sand * 0.16;
	}

	// Fog: a milky film over the misted glass, beaded with tiny drops.
	if (fog > 0.001) {
		float clump = smoothstep(0.35, 0.7, fbm(p * 7.0 + 4.0));   // beads gather in patches, not in rows
		float beads = specks(p, 95.0, 0.5 * clump, 0.12, 0.3, 3.0) * smoothstep(0.4, 0.9, mist);
		float big = specks(p, 40.0, 0.3 * clump, 0.12, 0.28, 21.0) * smoothstep(0.5, 1.0, mist);
		col = mix(col, vec3(0.86, 0.88, 0.87), mist * 0.6);
		col = mix(col, col * 0.82, big * 0.5);
		col += vec3(1.0) * (beads * 0.12 + big * 0.06);
	}

	COLOR = vec4(col, 1.0);
}
