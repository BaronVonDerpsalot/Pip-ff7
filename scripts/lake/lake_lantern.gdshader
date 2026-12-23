shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled, world_vertex_coords;
// A paper lantern on its raft of leaves (THE-319). The paper glows from inside; the leaves only catch the light.
#include "res://scripts/lake/lake_lantern.gdshaderinc"

uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform float glow = 1.0;

varying flat vec4 own;
varying float up;

void vertex() {
	own = INSTANCE_CUSTOM;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 from = VERTEX - mid;
	up = from.y;
	// tips as it rides
	vec2 tip = vec2(sin(TIME * 0.9 + own.x * 6.0), cos(TIME * 0.77 + own.x * 8.0)) * 0.05 * own.y;
	from.y += dot(from.xz, tip);
	VERTEX = mid + from + riding(own, TIME);
}

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float is_paper = smoothstep(0.55, 0.8, c.r);
	vec3 lit = paper(own) * flicker(own, TIME) * glow;
	ALBEDO = mix(c, c * mix(vec3(1.0), paper(own) * 1.3, own.w), is_paper);
	ROUGHNESS = 1.0;
	EMISSION = c * lit * mix(0.25, 1.15, is_paper) * smoothstep(0.35, -0.15, up * 0.6);
}
