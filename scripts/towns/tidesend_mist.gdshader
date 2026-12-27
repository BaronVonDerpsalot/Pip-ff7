shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Low banks of mist that lie along the water and drift (THE-354). Each card turns to face the camera, and is gone before he reaches it.
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 colour : source_color = vec3(0.96, 0.93, 0.83);
uniform float thick = 0.42;
varying float seed;
varying float near;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	seed = fract(at.x * 0.137 + at.z * 0.071);
	vec3 w = at + side * (VERTEX.x * length(MODEL_MATRIX[0].xyz) + 2.0 * sin(TIME * 0.05 + seed * 30.0)) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	near = smoothstep(16.0, 42.0, length(to));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float body = texture(paint, UV * vec2(0.55, 0.16) + vec2(seed * 7.0 + TIME * 0.0025, seed)).r;
	float edge = smoothstep(0.0, 0.32, UV.x) * smoothstep(1.0, 0.68, UV.x) * smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.72, UV.y);
	ALBEDO = colour;
	ALPHA = edge * smoothstep(0.18, 0.75, body) * thick * near;
}
