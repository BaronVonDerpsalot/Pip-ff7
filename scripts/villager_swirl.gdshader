shader_type spatial;
// A hypnotised villager's swirly eye: a two-armed spiral on a disc, turning in steps like the hand-drawn
// loops. Sits on a small quad in front of each eye (VillagerLive3D.set_swirl). Unshaded, so the toon bands
// and the light map don't dull it; the sprite's light tint still lands on it like the rest of him.
render_mode unshaded, cull_disabled;

// 1 = full size, 0 = shrunk to nothing (the swirl pops out as he wakes).
uniform float size : hint_range(0.0, 1.0) = 1.0;
// Whole turns a second, and how often the drawing updates (the sheets and the line boil step at about 8).
uniform float turns_per_second = 0.6;
uniform float steps_per_second = 12.0;
// Arms of the spiral, and how many times each winds from the middle to the rim.
uniform float arms = 2.0;
uniform float windings = 1.6;
uniform vec3 ink : source_color = vec3(0.13, 0.09, 0.16);
uniform vec3 paper : source_color = vec3(0.98, 0.96, 0.88);
// The dark ring round the rim, as a fraction of the radius.
uniform float rim = 0.12;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) / max(size, 0.001);
	if (r > 1.0) {
		discard;
	}
	float t = floor(TIME * steps_per_second) / steps_per_second;
	float a = atan(p.y, p.x) / TAU;
	float band = fract(a * arms - r * windings * arms + t * turns_per_second * arms);
	vec3 col = band < 0.5 ? ink : paper;
	if (r > 1.0 - rim) {
		col = ink;
	}
	ALBEDO = col;
}
