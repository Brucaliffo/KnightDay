shader_type canvas_item;
// The Vegliante's eye (scripts/teatro_finale.gd): the dome seen from below (assets/finale/cupola.png).
// The three engraved rings round the opening turn, each on its own; the opening's light narrows to an
// upright slit, like a pupil focusing; the rings' engravings glow like an iris; the rest of the dome
// sinks into the dark. Nobody is seen: the hall itself looks down.

uniform vec2 centre = vec2(1276.0, 674.0);              // the opening's centre, texture pixels
uniform vec4 bands = vec4(212.0, 340.0, 540.0, 592.0);  // radii: rim | stars ring | symbols ring | notched ring
uniform float open_r = 200.0;   // the opening's radius
uniform vec3 turn = vec3(0.0);  // each ring's angle, radians
uniform float pupil = 0.0;      // 0 the opening as it is, 1 narrowed to an upright slit of light
uniform float iris = 0.0;       // the rings' engravings glow
uniform float dim = 0.0;        // the dome beyond the rings goes dark
uniform float pulse = 0.0;      // 0..1 the glow beating while the voice speaks

const float SOFT = 5.0;
const vec3 GOLD = vec3(1.0, 0.74, 0.38);

vec2 rot(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

float band(float r, float a, float b) {
	return smoothstep(a - SOFT, a + SOFT, r) - smoothstep(b - SOFT, b + SOFT, r);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 d = UV * size - centre;
	float r = length(d);
	float w1 = band(r, bands.x, bands.y);
	float w2 = band(r, bands.y, bands.z);
	float w3 = band(r, bands.z, bands.w);
	float rings = w1 + w2 + w3;
	float a = turn.x * w1 + turn.y * w2 + turn.z * w3;
	vec4 col = texture(TEXTURE, (centre + rot(d, -a)) / size);

	// The iris: the engravings (the brighter strokes) catch a golden light, beating with the voice.
	float lum = dot(col.rgb, vec3(0.3, 0.59, 0.11));
	float strokes = smoothstep(0.3, 0.62, lum);
	float beat = 0.85 + 0.45 * pulse;
	col.rgb = mix(col.rgb, col.rgb * vec3(1.2, 1.02, 0.8), iris * rings);
	col.rgb += GOLD * strokes * rings * iris * 0.45 * beat;
	// a warm haze over the iris, stronger near the pupil
	col.rgb += GOLD * rings * iris * 0.05 * (1.0 - smoothstep(bands.x, bands.w, r)) * beat;

	// The dark: the ribs and walls fade, the rings a little.
	float outside = smoothstep(bands.w - 10.0, bands.w + 160.0, r);
	col.rgb *= 1.0 - dim * (0.8 * outside + 0.35 * rings);

	// The pupil: the opening closes from the sides into an upright slit of light.
	if (r < open_r + 6.0) {
		vec2 q = vec2(d.x * mix(1.0, 3.2, pupil), d.y * mix(1.0, 1.05, pupil));
		float p = mix(open_r, open_r * 0.86, pupil);
		float rq = length(q);
		float inside = 1.0 - smoothstep(p - 7.0, p + 7.0, rq);
		float closed = (1.0 - inside) * (1.0 - smoothstep(open_r - 2.0, open_r + 6.0, r));
		col.rgb = mix(col.rgb, vec3(0.018, 0.012, 0.008), closed * clamp(pupil * 2.5, 0.0, 1.0));
		float core = 1.0 - smoothstep(0.0, p, rq);
		vec3 light = vec3(1.0, 0.88, 0.62) * (0.7 + 0.45 * core) * beat;
		col.rgb = mix(col.rgb, light, inside * pupil * 0.8);
		col.rgb += GOLD * exp(-abs(rq - p) / 6.0) * pupil * 0.8 * beat;
	}
	// the slit's light spills a little onto what is round it
	vec2 qs = vec2(d.x * mix(1.0, 3.2, pupil), d.y * 1.05);
	float spill = max(length(qs) - open_r * 0.86, 0.0);
	col.rgb += GOLD * exp(-spill / 40.0) * pupil * 0.22 * beat * (1.0 - smoothstep(open_r - 2.0, open_r + 30.0, r) * 0.6);
	COLOR = vec4(col.rgb, 1.0);   // not col * COLOR: COLOR already holds the (unturned) texture
}
