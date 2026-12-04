shader_type canvas_item;
// Fire drawn on black (the dragon's jet, arena_fire.gd, and the flames on a burning knight,
// burning_body.gd) as a solid layer: black is see-through, the bright flames cover what is behind
// them. Additive light alone vanished on a bright sky or floor; this goes under it.

uniform float from_black = 0.04;   // darker than this is nothing
uniform float solid = 0.45;        // brighter than this hides the background fully

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float m = max(t.r, max(t.g, t.b));
	float a = smoothstep(from_black, solid, m);
	// The flame's own colour, not darkened by the black it was filmed on.
	vec3 c = min(t.rgb / max(m, 0.001) * mix(m, 1.0, 0.4), vec3(1.0));
	COLOR = vec4(c, a * COLOR.a);
}
