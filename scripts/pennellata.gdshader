shader_type canvas_item;
// A painted brush stroke as a bar (hud.gd: my health in red, my stamina in ochre; the strokes from
// tools/hud_pennellate.py). The picture is never stretched: it is shown from its start up to
// `level`, and where it stops every bristle stops at its own length, so the end is always the
// frayed tail of a brush, never a clean cut. What a blow just took stays a moment as pale dried
// ink (`trail`); a stroke filling up again has a wet, brighter tip (`fresh`).

uniform float level : hint_range(0.0, 1.0) = 1.0;
uniform float trail : hint_range(0.0, 1.0) = 1.0;   // >= level
uniform float flash = 0.0;                          // 1 just hit
uniform float fresh = 0.0;                          // 1 being painted back
uniform float danger = 0.0;                         // 1 almost gone: it flickers
uniform float seed = 0.0;
uniform float bed = 0.0;                            // the whole stroke, dark and faint, under what is left (over the heads)

const float START = 0.035;   // where the brush touched down, share of the width
const float TAIL = 0.07;     // how far the bristles reach past one another

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i + seed * 17.0), hash(i + 1.0 + seed * 17.0), f);
}

// Where the stroke ends on this row, for a level: the bristles in the middle reach furthest.
float end_at(float lv, float y) {
	float e = mix(START, 1.0 + TAIL, lv);
	float bristle = 0.65 * noise(y * 46.0) + 0.35 * noise(y * 140.0 + 3.0);
	float edge = abs(y - 0.5) * 2.0;
	return e - TAIL * clamp(0.55 * bristle + 0.45 * edge * edge, 0.0, 1.0);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	tex.g = min(tex.g, tex.r);   // what is left of the green sheet on the ragged edges (red and ochre never lean green)
	float u = UV.x;
	float c = end_at(level, UV.y);
	float ct = end_at(max(trail, level), UV.y);
	// Dry brush near the tip: some streaks run out a little sooner than others.
	float dry = noise(UV.y * 260.0 + 7.0) * 0.018;
	float ink = 1.0 - smoothstep(c - 0.004 - dry, c, u);
	float ghost = (1.0 - smoothstep(ct - 0.004 - dry, ct, u)) * (1.0 - ink);
	vec3 col = tex.rgb;
	// The wet tip of a stroke being painted back, and a slow sheen running along the ink.
	float tip = smoothstep(c - 0.09, c - 0.01, u) * ink;
	col = mix(col, col * 1.35 + 0.06, tip * fresh);
	float sheen = exp(-pow((u - fract(TIME * 0.12 + seed)) * 9.0, 2.0)) * 0.07;
	col += sheen * ink;
	col = mix(col, vec3(1.0, 0.95, 0.85), flash * 0.35);
	// The ink just lost: pale and dry.
	float lum = dot(tex.rgb, vec3(0.3, 0.59, 0.11));
	vec3 dried = mix(vec3(lum), tex.rgb, 0.35) * 0.7 + vec3(0.32, 0.28, 0.24);
	col = mix(col, dried, ghost);
	float rest = (1.0 - ink) * (1.0 - ghost) * bed;
	col = mix(col, tex.rgb * 0.18, rest);
	float a = tex.a * (ink + ghost * 0.5 + rest);
	a *= 1.0 - danger * 0.35 * (0.5 + 0.5 * sin(TIME * 9.0));
	COLOR = vec4(col, a);
}
