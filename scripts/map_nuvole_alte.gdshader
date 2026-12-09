shader_type canvas_item;
// High clouds over the map (trial, MAP_PROVA=ab in world_view.gd): a few soft clouds drifting with
// the wind, high above the land, and their shadows on the ground. The same cloud field is drawn
// twice: "shadow" (a cool dark veil, under the clouds) where the sun projects it on the ground, down and to
// the right of the cloud (the light comes from the upper left); "cloud" (blended over everything),
// seen with a little parallax as they are nearer the camera than the ground.

uniform bool shadow = false;
uniform sampler2D clouds : repeat_enable, filter_linear;   // seamless noise
uniform vec2 cam = vec2(0.0);           // the camera's centre, world units
uniform vec2 wind = vec2(26.0, 9.0);     // world units per second
uniform float scale = 2400.0;            // world units per noise repeat
uniform float cover = 0.36;              // share of the sky with clouds, about
uniform float parallax = 0.18;           // how much nearer the clouds are than the ground
uniform vec2 cast = vec2(520.0, 760.0);  // the shadow's offset from its cloud on the ground
uniform float dark = 0.5;
uniform vec3 shade_tint = vec3(0.78, 0.84, 0.98);
uniform float opacity = 0.5;
uniform vec3 lit = vec3(0.97, 0.99, 1.04);    // the cloud's sunlit top
uniform vec3 under = vec3(0.62, 0.68, 0.8);
uniform float clear = 0.32;   // around the camera's centre (the player) the sky shows no cloud, only shadows   // its belly

varying vec2 world;

void vertex() {
	world = VERTEX;   // the node sits at the map origin
}

float field(vec2 x) {
	vec2 p = (x - TIME * wind) / scale;
	// A wavy edge: the finer layers push it in and out, so a cloud frays into wisps.
	float n = texture(clouds, p).r * 0.6 + texture(clouds, p * 2.3 + vec2(0.41, 0.17)).r * 0.22
		+ texture(clouds, p * 5.1 + vec2(0.13, 0.77)).r * 0.12 + texture(clouds, p * 11.0 + vec2(0.7, 0.3)).r * 0.06;
	return smoothstep(1.0 - cover - 0.02, 1.0 - cover + 0.16, n);
}

void fragment() {
	if (shadow) {
		float c = field(world - cast);
		// Over what is under it: a cool, dark veil as thick as the cloud above.
		COLOR = vec4(shade_tint * 0.18, c * dark);
	} else {
		// The cloud seen at this point of the screen is, really, nearer the camera's centre.
		vec2 x = cam + (world - cam) / (1.0 + parallax);
		float c = field(x);
		// Lit on the side towards the sun: the field a step towards the upper left is thinner.
		float up = field(x + vec2(-70.0, -100.0));
		vec3 col = mix(under, lit, clamp(0.55 + (c - up) * 2.5, 0.0, 1.0));
		// Thicker in the middle, so it reads as a mass and not as a flat patch.
		float core = smoothstep(0.35, 1.0, c);
		col *= mix(0.88, 1.06, core);
		float away = length((world - cam) / vec2(1700.0, 960.0));   // 0 centre .. ~0.6 screen edge
		COLOR = vec4(col, c * opacity * smoothstep(clear * 0.5, clear + 0.15, away));
	}
}
