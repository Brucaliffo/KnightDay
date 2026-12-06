shader_type canvas_item;
// The whole finale (teatro_finale.gd) painted like the rest of the game, a pass over the screen under
// the subtitles and the choice: a Kuwahara filter (each pixel takes the calmest of the four patches
// round it, so flat strokes of colour with crisp edges replace smooth gradients), a canvas weave and
// a little colour pulled down, as in the paintings.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform float paint = 1.0;          // 0: the film as it is
uniform int radius = 4;             // stroke size, in film pixels at 1280x720
uniform float canvas = 0.06;        // the weave's strength
uniform float saturation = 0.9;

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
	vec2 uv = SCREEN_UV;
	vec4 src = texture(screen_tex, uv);
	vec3 c = src.rgb;
	if (paint > 0.0) {
		vec2 px = vec2(1.0 / 1280.0, 1.0 / 720.0);
		// Strokes lean along a slow noise, not on the screen's grid.
		float ang = vnoise(uv * vec2(9.0, 5.0)) * 3.1416;
		mat2 rot = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang)));
		vec3 mean[4];
		vec3 sq[4];
		for (int k = 0; k < 4; k++) {
			mean[k] = vec3(0.0);
			sq[k] = vec3(0.0);
		}
		float n = float((radius + 1) * (radius + 1));
		for (int j = 0; j <= radius; j++) {
			for (int i = 0; i <= radius; i++) {
				vec2 o = vec2(float(i), float(j));
				vec3 a = texture(screen_tex, uv + rot * vec2(-o.x, -o.y) * px).rgb;
				vec3 b = texture(screen_tex, uv + rot * vec2(o.x, -o.y) * px).rgb;
				vec3 d = texture(screen_tex, uv + rot * vec2(-o.x, o.y) * px).rgb;
				vec3 e = texture(screen_tex, uv + rot * vec2(o.x, o.y) * px).rgb;
				mean[0] += a; sq[0] += a * a;
				mean[1] += b; sq[1] += b * b;
				mean[2] += d; sq[2] += d * d;
				mean[3] += e; sq[3] += e * e;
			}
		}
		float best = 1e9;
		vec3 painted = c;
		for (int k = 0; k < 4; k++) {
			vec3 m = mean[k] / n;
			vec3 v = abs(sq[k] / n - m * m);
			float s = v.r + v.g + v.b;
			if (s < best) {
				best = s;
				painted = m;
			}
		}
		// Canvas: a fine weave of threads, and a broad uneven priming under the paint.
		vec2 sp = uv * vec2(1280.0, 720.0);
		float weave = (sin(sp.x * 1.9) * sin(sp.y * 1.9)) * 0.5 + 0.5;
		float prime = vnoise(sp / 40.0);
		painted *= 1.0 + ((weave - 0.5) * 0.6 + (prime - 0.5)) * canvas * 2.0;
		float l = dot(painted, vec3(0.299, 0.587, 0.114));
		painted = mix(vec3(l), painted, saturation);
		c = mix(c, painted, paint);
	}
	COLOR = vec4(c, 1.0);
}
