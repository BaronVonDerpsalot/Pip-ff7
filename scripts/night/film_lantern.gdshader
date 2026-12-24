shader_type spatial;
// A paper lantern of the night piano's film, lit from inside.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "film_colour.gdshaderinc"
#include "film_lantern.gdshaderinc"

varying float up;
varying float kind;

void vertex() {
	vec4 at = lantern(INSTANCE_CUSTOM, float(INSTANCE_ID));
	float lean = 0.12 * sin(now * 0.9 + INSTANCE_CUSTOM.x * 40.0);
	up = UV.y;
	NORMAL = normalize(NORMAL);
	kind = INSTANCE_CUSTOM.y;
	vec3 v = VERTEX;
	v.xy = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * v.xy;
	VERTEX = at.xyz + v * at.w * (0.8 + 0.5 * INSTANCE_CUSTOM.z) * mix(1.0, 1.5, rings);
}

void fragment() {
	float flame = 0.93 + 0.07 * sin(now * 9.0 + kind * 60.0);
	vec3 paper = mix(vec3(1.0, 0.4, 0.1), vec3(1.0, 0.34, 0.24), step(0.72, kind));
	float round_ = abs(NORMAL.z);
	float hot = (exp(-up * 2.2) + 0.25) * (0.5 + 0.5 * round_);
	vec3 c = mix(paper * mix(1.0, 0.72, up), vec3(1.0, 0.9, 0.6), clamp(hot * 1.1, 0.0, 1.0));
	c *= 0.94 + 0.06 * cos(UV.x * TAU * 6.0);   // its ribs
	ALBEDO = as_seen(c * flame * (1.45 + 0.35 * round_), OUTPUT_IS_SRGB);
}
