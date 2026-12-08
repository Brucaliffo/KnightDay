shader_type canvas_item;
// The moss hanging from a painting's branches swinging (arena_view.gd, PAINTING "alghe"): where the
// mask says strand, the picture is taken from a little to the side, more toward the tip (the mask
// grows down each strand from where it hangs), the sway rolling down it a little late, as a strand does.

uniform sampler2D mask : filter_linear;   // white down the hanging strands (<layer>_alghe.png)
uniform float sway_px = 7.0;    // how far a tip swings, canvas px
uniform float flash = 0.0;      // lightning (arena_flash.gd)

void fragment() {
	float m = texture(mask, UV).r;
	COLOR = texture(TEXTURE, UV);
	if (m > 0.005) {
		vec2 px = UV / TEXTURE_PIXEL_SIZE;
		float t = TIME;
		// a slow breath through the room, each strand a little out of step, rolling down it
		float s = 0.7 * sin(t * 0.9 + px.x * 0.006 - px.y * 0.01)
			+ 0.3 * sin(t * 2.1 + px.x * 0.031 - px.y * 0.02);
		COLOR = texture(TEXTURE, UV - vec2(s * sway_px * m, 0.0) * TEXTURE_PIXEL_SIZE);
	}
	COLOR.rgb *= 1.0 + flash * vec3(0.9, 0.95, 1.1);
}
