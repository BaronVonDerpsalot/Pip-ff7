shader_type spatial;
render_mode unshaded;
// Compatibility check (ours, Compatibility z mapping): shows how far BELOW the water plane the scene behind it is, in metres/2, from hint_depth_texture.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0);
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	v.xyz /= v.w;
	float behind = -v.z - (-VERTEX.z);   // scene depth minus water-surface depth, along the view axis
	ALPHA = 0.999;
	ALBEDO = vec3(clamp(behind * 0.5, 0.0, 1.0), clamp(1.0 - behind * 0.5, 0.0, 1.0), 0.0);
}
