shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
// Falling rain (RainShower): thin streaks in a box that goes along with the camera, each wrapped back in as it leaves, so
// nothing on the CPU moves. One MultiMesh, one draw. INSTANCE_CUSTOM: where in the box it starts (x, y, z) and how fast (w).

uniform vec3 box = vec3(20.0, 12.0, 20.0);
uniform float amount = 0.0;    // 0 dry, 1 pouring
uniform vec3 drop : source_color = vec3(0.86, 0.93, 1.0);

varying float shown;

void vertex() {
	vec3 ahead = -vec3(VIEW_MATRIX[0][2], VIEW_MATRIX[1][2], VIEW_MATRIX[2][2]);
	vec3 middle = CAMERA_POSITION_WORLD + normalize(vec3(ahead.x, 0.0, ahead.z) + 1e-4) * 9.0;
	vec3 at = INSTANCE_CUSTOM.xyz * box;
	at.y -= TIME * mix(13.0, 18.0, INSTANCE_CUSTOM.w);
	at.x += at.y * 0.06;
	at = middle + (fract((at - middle) / box) - 0.5) * box;
	float far = distance(at, CAMERA_POSITION_WORLD);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at));
	float wide = max(0.012, far * 0.0024);   // never thinner than a pixel or so
	VERTEX = at + side * (UV.x - 0.5) * wide + vec3(0.06, 1.0, 0.0) * (0.5 - UV.y) * mix(0.45, 0.8, INSTANCE_CUSTOM.w);
	shown = smoothstep(2.0, 5.0, far) * step(INSTANCE_CUSTOM.w * 0.98, amount) * min(amount * 2.0, 1.0);
}

void fragment() {
	ALBEDO = drop;
	ALPHA = shown * 0.55 * smoothstep(0.0, 0.5, UV.y);
}
