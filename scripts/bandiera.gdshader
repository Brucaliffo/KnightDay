shader_type canvas_item;
// A banner cut out of an arena painting (arena_view.gd, bandiere.json): it hangs from its top edge and
// waves in the wind, the more the lower down, with its folds catching the light and losing it.
// Displacements are in the picture's pixels; the picture has a clear margin all round to wave into.

uniform float wind = 1.0;        // 0 still .. 1 a breeze .. more in a storm
uniform float wave_px = 9.0;     // how far its bottom swings, in a breeze
uniform float phase = 0.0;       // each banner on its own beat
uniform float flash = 0.0;       // lightning (arena_flash.gd)

void fragment() {
	float t = TIME * (0.8 + 0.35 * wind) + phase;
	float v = UV.y;
	float hang = pow(v, 1.3);                     // nailed at the top, free at the bottom
	float w1 = sin(t * 1.7 - v * 5.0 + UV.x * 1.5);
	float w2 = sin(t * 2.9 + phase * 1.7 - v * 9.0 + UV.x * 4.0);
	float gust = pow(max(sin(t * 0.31), 0.0), 3.0);   // now and then a stronger push one way
	vec2 off;
	off.x = hang * wave_px * wind * (w1 * 0.65 + w2 * 0.25 + gust * 0.8);
	off.y = hang * wave_px * wind * 0.12 * w2 - hang * gust * wind * 2.0;   // lifted a little by a gust
	vec2 at = UV - off * TEXTURE_PIXEL_SIZE;
	COLOR = texture(TEXTURE, at);
	// The folds: lit where the cloth turns to the light, dark where it turns away.
	float fold = cos(t * 1.7 - v * 5.0 + UV.x * 7.0) * 0.6 + cos(t * 2.9 + phase * 1.7 - v * 9.0 + UV.x * 10.0) * 0.4;
	COLOR.rgb *= 1.0 + fold * 0.16 * hang * min(wind, 1.5);
	COLOR.rgb *= 1.0 + flash * vec3(0.9, 0.95, 1.1);
}
