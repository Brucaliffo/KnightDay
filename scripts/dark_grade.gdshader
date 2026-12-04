shader_type canvas_item;
// Full-screen colour grade for a darker, grimmer look: lower exposure, less saturation,
// more contrast, cold shadows / warm lights, and a heavy vignette.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float exposure = 0.8;
uniform float saturation = 0.68;
uniform float contrast = 1.15;
uniform vec3 shadow_tint = vec3(0.78, 0.86, 1.08);
uniform vec3 light_tint = vec3(1.06, 0.96, 0.86);
uniform float vignette = 0.65;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * exposure;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= mix(shadow_tint, light_tint, smoothstep(0.1, 0.7, l));
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.25, 1.0);
	c *= 1.0 - smoothstep(0.3, 0.85, length(d)) * vignette;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
