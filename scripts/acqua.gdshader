shader_type canvas_item;
// The still water of an arena painting rippling (arena_view.gd, PAINTING "acqua"): where the mask says
// water, the reflections waver sideways in thin bands, more the nearer the bank, and glints come and go.
// Only water is taken to make water, so the roots and posts standing in it keep still.

uniform sampler2D mask : filter_linear;   // white where the layer is water (<layer>_acqua.png)
uniform float wave_px = 3.0;    // how far a reflection wavers, canvas px, close by
uniform float speed = 1.0;
uniform float flash = 0.0;      // lightning (arena_flash.gd)

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float m = texture(mask, UV).r;
	COLOR = base;
	if (m > 0.01) {
		float t = TIME * speed;
		float y = UV.y / TEXTURE_PIXEL_SIZE.y;      // canvas rows
		float x = UV.x / TEXTURE_PIXEL_SIZE.x;
		// Bands thinner far off (the top of the water), broader near.
		float band = 0.55 + 0.45 * m;
		float w = sin(y * 0.9 / band + t * 1.6 + sin(x * 0.012 + t * 0.4) * 2.0)
			+ 0.5 * sin(y * 2.3 / band - t * 2.3 + x * 0.02);
		vec2 off = vec2(w * wave_px * (0.4 + 0.6 * m), 0.0) * TEXTURE_PIXEL_SIZE;
		float k = texture(mask, UV + off).r;
		vec4 moved = texture(TEXTURE, UV + off);
		COLOR = mix(base, moved, m * k);
		// Glints: a little lighter on the crests, drifting.
		float glint = smoothstep(0.75, 1.0, sin(y * 1.7 + t * 2.0 + sin(x * 0.03 - t) * 3.0) * sin(x * 0.05 + t * 0.7));
		COLOR.rgb *= 1.0 + glint * 0.12 * m;
	}
	COLOR.rgb *= 1.0 + flash * vec3(0.9, 0.95, 1.1);
}
