shader_type spatial;
render_mode cull_disabled, specular_disabled;
// One bluebell plant, drawn many times. COLOR is the paint, COLOR.a how far up the plant it is. The plants sway, and lean
// toward the middle of the glade as the woman shows herself (`lean`).
uniform float lean = 0.0;
uniform vec3 middle;

varying vec3 paint;
varying float up;

void vertex() {
	paint = COLOR.rgb * mix(0.86, 1.14, INSTANCE_CUSTOM.r);
	up = COLOR.a;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.3 + at.x * 0.5 + at.z * 0.35) * 0.05 + sin(TIME * 2.7 + at.z * 1.1) * 0.02;
	vec2 in_ward = middle.xz - at.xz;
	in_ward = normalize(in_ward + vec2(0.0001)) * lean * 0.26 * smoothstep(8.0, 3.0, length(in_ward));
	world.xz += (vec2(wind, wind * 0.5) + in_ward) * up * up;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	ALBEDO = paint;
	EMISSION = paint * (0.16 + 0.22 * lean) * up;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);  // lit as one soft carpet
}
