shader_type canvas_item;
render_mode blend_mul;
// The shadows of clouds passing over the floor of an arena painting (arena_view.gd, PAINTING "ombre"):
// big soft patches sliding slowly across the ground, darker and a little bluer, laid out on the
// ground's own perspective (wide and flat far off, broad close by). Drawn over the floor layer with a
// multiply, so it only ever darkens what is under it.

uniform vec2 origin = vec2(-300.0, 430.0);   // the rect's top-left on the stage (its top: the horizon)
uniform vec2 size = vec2(1900.0, 400.0);
uniform float dark = 0.32;                   // how much a shadow darkens
uniform vec3 tint = vec3(0.82, 0.86, 1.0);   // ... and how it cools
uniform float cover = 0.45;                  // share of the ground in shadow, about
uniform float speed = 22.0;                  // ground units per second
uniform float scale = 600.0;                 // the size of a cloud's shadow, in ground units

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.03 + 5.1) * 0.28 + noise(p * 4.1 - 2.7) * 0.12;
}

void fragment() {
	vec2 st = origin + UV * size;          // the stage point
	float below = st.y - origin.y;           // how far below the horizon
	float depth = below + 40.0;
	// On the ground: x spread by distance, z the distance itself.
	vec2 g = vec2((st.x - 640.0) * 420.0 / depth, 90000.0 / depth);
	g += vec2(TIME * speed, TIME * speed * 0.25);
	float n = fbm(g / scale);
	float m = smoothstep(1.0 - cover - 0.08, 1.0 - cover + 0.12, n);
	m *= smoothstep(0.0, 70.0, below);       // fading out towards the horizon
	vec3 shade = mix(vec3(1.0), tint * (1.0 - dark), m);
	COLOR = vec4(shade, 1.0);
}
