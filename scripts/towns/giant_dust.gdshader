shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Dust where the giant's muck breaks off him and where it lands (THE-451, giant.gd). INSTANCE_CUSTOM: when it goes up, in seconds after he stirs,
// how big it gets in metres, how long it lasts, and a number of its own.
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 dust : source_color = vec3(0.74, 0.66, 0.52);
uniform float woke = -1.0;
varying flat vec2 of_it;

void vertex() {
	float k = (woke - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.z;
	float there = step(0.0, k) * step(k, 1.0);
	float size = INSTANCE_CUSTOM.y * (0.35 + 0.65 * sqrt(clamp(k, 0.0, 1.0))) * there;
	vec3 mid = MODEL_MATRIX[3].xyz + vec3(0.0, 0.5 * k * there, 0.0);
	vec3 at = mid + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size + INV_VIEW_MATRIX[2].xyz * 0.8;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	of_it = vec2(k, INSTANCE_CUSTOM.w);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = texture(paint, UV * 0.22 + of_it.y).g - 0.5;
	float round_ = 1.0 - smoothstep(0.35, 0.95, length(q) + n * 0.9);
	ALBEDO = dust * mix(0.86, 1.08, smoothstep(0.6, -0.6, q.y + n));
	ALPHA = round_ * 0.62 * smoothstep(0.0, 0.08, of_it.x) * (1.0 - smoothstep(0.35, 1.0, of_it.x));
}
