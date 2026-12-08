shader_type canvas_item;
// Clouds flowing between mountains inside one layer of an arena painting (arena_view.gd, PAINTING
// "flusso"): where the mask says cloud, the painting is carried slowly along, the mountains stay put.
// A flow map: two copies sliding the same way, half a cycle apart, each fading out before it has gone
// too far and in again from the start, so the clouds seem to stream on for ever. Only cloud is taken
// to make cloud (a mountain sampled by the slide is left out).

uniform sampler2D mask : filter_linear;   // white where the layer is cloud (<layer>_flusso.png)
uniform float flow_px = 70.0;   // how far one cycle carries them, canvas px
uniform float period = 9.0;     // seconds per cycle
uniform vec2 dir = vec2(1.0, 0.06);
uniform float flash = 0.0;      // lightning (arena_flash.gd)

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float m0 = texture(mask, UV).r;
	COLOR = base;
	if (m0 > 0.01) {
		float ph = TIME / period;
		float f1 = fract(ph);
		float f2 = fract(ph + 0.5);
		float w1 = 1.0 - abs(2.0 * f1 - 1.0);
		float w2 = 1.0 - w1;
		// A slow swell so it is not a plain slide.
		vec2 wob = vec2(sin(UV.y * 22.0 + TIME * 0.3), cos(UV.x * 15.0 - TIME * 0.25)) * 5.0;
		vec2 o1 = (dir * (f1 - 0.5) * flow_px + wob) * TEXTURE_PIXEL_SIZE;
		vec2 o2 = (dir * (f2 - 0.5) * flow_px + wob) * TEXTURE_PIXEL_SIZE;
		float k1 = texture(mask, UV - o1).r * w1;
		float k2 = texture(mask, UV - o2).r * w2;
		float kw = k1 + k2;
		if (kw > 0.001) {
			vec4 flowed = (texture(TEXTURE, UV - o1) * k1 + texture(TEXTURE, UV - o2) * k2) / kw;
			COLOR = mix(base, flowed, m0 * clamp(kw * 1.6, 0.0, 1.0));
		}
	}
	COLOR.rgb *= 1.0 + flash * vec3(0.9, 0.95, 1.1);
}
