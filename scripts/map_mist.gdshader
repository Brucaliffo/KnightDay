shader_type canvas_item;
// Over the whole map: what hangs in the air of each zone. Mist creeping over the swamp, dust
// over the ruins, sun shafts through the forest, blowing snow haze in the mountains.

uniform sampler2D clouds : repeat_enable, filter_linear;   // seamless noise
uniform sampler2D zones : filter_linear;                     // R=palude G=rovine B=foresta A=monti
uniform vec2 map_size = vec2(9000.0, 6000.0);
uniform vec2 sun = vec2(-0.4, -0.9);
uniform float strength = 1.0;
uniform vec4 storm = vec4(0.0);   // foul weather per land (palude, rovine, foresta, monti), 0..1 (world_view.gd)

varying vec2 world;

void vertex() {
	world = VERTEX;
}

float layer(vec2 p, vec2 drift, float s) {
	return texture(clouds, (p - TIME * drift) / s).r;
}

void fragment() {
	vec4 z = texture(zones, world / map_size);
	z /= max(z.r + z.g + z.b + z.a, 1e-3);
	vec3 col = vec3(0.0);
	float a = 0.0;
	// Swamp mist: two slow banks drifting different ways.
	float m = layer(world, vec2(9.0, 3.0), 1500.0) * 0.6 + layer(world + 700.0, vec2(-6.0, 4.0), 900.0) * 0.4;
	float mist = smoothstep(0.46, 0.78, m) * 0.26 * z.r;
	col += vec3(0.72, 0.8, 0.74) * mist; a += mist;
	// Ruins: a thin warm dust haze.
	float d = layer(world, vec2(14.0, -2.0), 1100.0);
	float dust = smoothstep(0.5, 0.8, d) * 0.13 * z.g;
	col += vec3(0.85, 0.72, 0.52) * dust; a += dust;
	// Forest: shafts of sunlight slanting along the light, slowly breathing.
	vec2 L = normalize(sun);
	float across = dot(world, vec2(-L.y, L.x));
	float shafts = pow(max(0.0, sin(across * 0.0045 + sin(across * 0.0011) * 3.0)), 6.0);
	float breathe = 0.6 + 0.4 * sin(TIME * 0.25 + across * 0.0007);
	float sh = shafts * breathe * smoothstep(0.35, 0.6, layer(world, vec2(3.0, 1.0), 2400.0)) * 0.12 * z.b;
	col += vec3(1.0, 0.88, 0.6) * sh; a += sh;
	// Mountains: snow haze blowing across.
	float s = layer(world, vec2(40.0, 10.0), 1300.0) * 0.5 + layer(world, vec2(70.0, 16.0), 600.0) * 0.5;
	float snow = smoothstep(0.5, 0.8, s) * 0.2 * z.a;
	col += vec3(0.9, 0.93, 0.98) * snow; a += snow;
	// Foul weather (docs/design/clima.md), over its own land only.
	vec4 st = storm * z;
	// Rain: a grey veil with darker sheets sweeping across.
	float rain = (0.22 + 0.16 * smoothstep(0.4, 0.75, layer(world, vec2(-90.0, 160.0), 700.0))) * st.r;
	col += vec3(0.42, 0.47, 0.52) * rain; a += rain;
	// Sandstorm: ochre clouds racing east.
	float sand = (0.2 + 0.32 * smoothstep(0.3, 0.75, layer(world, vec2(260.0, 20.0), 900.0) * 0.6
		+ layer(world, vec2(420.0, -30.0), 400.0) * 0.4)) * st.g;
	col += vec3(0.8, 0.62, 0.38) * sand; a += sand;
	// Fog: a thick white blanket, thinner here and there.
	float fog = (0.3 + 0.3 * smoothstep(0.3, 0.7, layer(world, vec2(10.0, 3.0), 1300.0))) * st.b;
	col += vec3(0.86, 0.88, 0.86) * fog; a += fog;
	// Snowfall: a white haze, driven by the wind.
	float flurry = (0.16 + 0.24 * smoothstep(0.35, 0.75, layer(world, vec2(110.0, 50.0), 800.0))) * st.a;
	col += vec3(0.94, 0.96, 1.0) * flurry; a += flurry;
	float cap = mix(0.6, 0.72, max(max(st.r, st.g), max(st.b, st.a)));
	COLOR = vec4(col / max(a, 1e-3), min(a * strength, cap));
}
