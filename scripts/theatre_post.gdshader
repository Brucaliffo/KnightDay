shader_type canvas_item;
// The theatre's last pass over the whole screen (theatre.gd): a colour grade that can turn the
// same shot sickly or cold in a moment, a paper texture fixed to the screen and a moving grain that
// hold different pictures together, a heavy vignette, a flash of light and the fade to black.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float time = 0.0;
uniform float fade = 1.0;                       // 1: black
uniform float flash = 0.0;                      // 1: all light
uniform vec3 flash_color = vec3(1.0, 0.86, 0.62);
uniform vec3 grade = vec3(1.0);                 // the dramatic turn's tint
uniform float grade_amount = 0.0;
uniform float exposure = 1.0;
uniform float saturation = 0.88;
uniform float contrast = 1.08;
uniform float vignette = 0.85;
uniform float grain = 0.05;
uniform float paper = 0.07;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * exposure;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	// The turn: the picture keeps its light and dark but takes one colour.
	vec3 toned = mix(c * grade, vec3(l) * grade * 1.5, 0.55);
	c = mix(c, toned, grade_amount);
	vec2 px = SCREEN_UV * vec2(1280.0, 720.0);
	float pn = vnoise(px / 2.5) * 0.45 + vnoise(px / 13.0) * 0.35 + vnoise(px / 61.0) * 0.2;
	c *= 1.0 + (pn - 0.5) * paper * 2.0;
	float g = hash(floor(px) + floor(time * 24.0) * vec2(91.7, 37.3)) - 0.5;
	c += g * grain * (0.35 + l);
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.3, 1.0);
	c *= 1.0 - smoothstep(0.22, 0.88, length(d)) * vignette;
	c = mix(c, flash_color, clamp(flash, 0.0, 1.0));
	c *= 1.0 - fade;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
