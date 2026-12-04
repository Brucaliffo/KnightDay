shader_type canvas_item;
render_mode blend_mul;
// Over the whole map (ground, props and knights): cloud shadows drifting with the wind and a
// gentle colour per zone. Multiplies what is under it, so it can only darken.

uniform sampler2D clouds : repeat_enable, filter_linear;   // seamless noise
uniform sampler2D zones : filter_linear;                     // R=palude G=rovine B=foresta A=monti
uniform vec2 map_size = vec2(9000.0, 6000.0);
uniform vec2 wind = vec2(22.0, 7.0);       // world units per second
uniform float scale = 3200.0;              // world units per noise repeat
uniform float dark = 0.28;                 // how dark a cloud shadow is
uniform vec3 tint_palude = vec3(0.86, 0.95, 0.88);
uniform vec3 tint_rovine = vec3(1.0, 0.95, 0.86);
uniform vec3 tint_foresta = vec3(0.92, 1.0, 0.88);
uniform vec3 tint_monti = vec3(0.9, 0.95, 1.0);

varying vec2 world;

void vertex() {
	world = VERTEX;   // the node sits at the map origin
}

void fragment() {
	float n1 = texture(clouds, (world - TIME * wind) / scale).r;
	float n2 = texture(clouds, (world * 1.9 - TIME * wind * 1.4) / scale + vec2(0.37, 0.61)).r;
	float cloud = smoothstep(0.5, 0.72, n1 * 0.7 + n2 * 0.3);
	vec4 z = texture(zones, world / map_size);
	z /= max(z.r + z.g + z.b + z.a, 1e-3);
	vec3 tint = tint_palude * z.r + tint_rovine * z.g + tint_foresta * z.b + tint_monti * z.a;
	COLOR = vec4(tint * (1.0 - dark * cloud), 1.0);
}
