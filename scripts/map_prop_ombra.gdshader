// Trial (MAP_PROVA=ab): the shadow of a map prop. Not its picture laid flat (that only works for
// a thing standing straight up: a wall, a broken column or a heap of rubble painted with its own
// ground became a dark slab apart from it), but a soft pool hugging its foot, a little longer away
// from the sun: the picture squashed hard towards the foot (world_view.gd _cast_shadow) and
// blurred wide, darkest where it touches the ground.
shader_type canvas_item;

uniform float strength = 0.5;
uniform vec2 soft = vec2(18.0, 120.0);   // blur radius, texture pixels: far taller than wide, as
                                          // the picture is squashed ~10x in height (else a thin line)
uniform float foot_v = 0.92;   // UV.y of the prop's foot

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * soft;   // per axis
	float a = texture(TEXTURE, UV).a * 0.12;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398 + 0.39;
		vec2 d = vec2(cos(ang), sin(ang));
		a += texture(TEXTURE, UV + d * px * 0.5).a * 0.06;
		a += texture(TEXTURE, UV + d * px).a * 0.05;
	}
	// The far end (the top of the picture) fades out; the foot is darkest.
	float fade = mix(0.15, 1.0, smoothstep(0.1, foot_v, UV.y));
	// What is painted below the foot would land above it, as a thin straight line: none.
	fade *= 1.0 - smoothstep(foot_v - 0.01, foot_v + 0.02, UV.y);
	COLOR = vec4(0.03, 0.025, 0.035, a * strength * fade);
}
