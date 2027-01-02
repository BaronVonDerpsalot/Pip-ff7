shader_type spatial;
// A bar of sunlight (SunShafts): leans the way the light does, turns to face whoever looks, and breathes.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float day = 1.0;
varying float own;
varying float near;

void vertex() {
	own = INSTANCE_CUSTOM.x;
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 up = normalize(vec3(0.42, 1.0, 0.26)) * length(MODEL_MATRIX[1].xyz);
	vec3 look = CAMERA_POSITION_WORLD - foot;
	vec3 side = normalize(cross(up, look)) * length(MODEL_MATRIX[0].xyz);
	near = smoothstep(4.0, 11.0, length(look.xz)) * smoothstep(110.0, 70.0, length(look.xz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(foot + side * VERTEX.x * (1.0 + 0.5 * (1.0 - VERTEX.y)) + up * VERTEX.y, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float bars = 0.65 + 0.35 * sin(UV.x * 17.0 + own * 30.0 + TIME * 0.15);
	float ends = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.82, UV.y);
	ALBEDO = vec3(1.0, 0.88, 0.58) * across * across * bars * ends * near * day * (0.17 + 0.06 * sin(TIME * 0.35 + own * 20.0));
}
