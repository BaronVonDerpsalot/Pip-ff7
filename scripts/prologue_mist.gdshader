shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Drifting mist and shafts of light (THE-241): soft sheets that turn to face the camera and thin out as it nears, so
// they never show an edge. `shaft` 1 draws a leaning beam instead of a bank.

uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform vec4 colour : source_color = vec4(1.0, 0.97, 0.9, 0.5);
uniform float shaft = 0.0;
varying float close;
varying vec3 root;

void vertex() {
	root = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 at = root + right * (VERTEX.x + VERTEX.y * 0.55 * shaft) * length(MODEL_MATRIX[0].xyz)
			+ vec3(0.0, 1.0, 0.0) * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	at.x += sin(TIME * 0.09 + root.z) * 2.0 * (1.0 - shaft);
	close = smoothstep(3.0, 14.0, distance(at, CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 q = UV - 0.5;
	float n = texture(patches, UV * vec2(0.5, 0.16) + vec2(TIME * 0.006 + root.x * 0.13, root.z * 0.17)).r;
	float bank = smoothstep(0.5, 0.1, length(q * vec2(1.0, 1.0))) * smoothstep(0.25, 0.8, n);
	float beam = smoothstep(0.5, 0.0, abs(q.x)) * smoothstep(1.0, 0.55, UV.y) * smoothstep(0.0, 0.2, UV.y)
			* (0.75 + 0.25 * sin(TIME * 0.5 + root.x));
	ALBEDO = colour.rgb;
	ALPHA = clamp(mix(bank, beam, shaft) * colour.a * close, 0.0, 1.0);
}
