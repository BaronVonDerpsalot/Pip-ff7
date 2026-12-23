shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Small fireflies after dusk (THE-316). The card turns to the camera, wanders round its spot and blinks, all here, so they
// cost the processor nothing. No lights: only a soft dot. INSTANCE_CUSTOM: x and y its own rhythm, z how big.

uniform vec3 colour : source_color = vec3(0.80, 1.0, 0.36);
uniform float lit = 1.0;

varying float glow;

void vertex() {
	float a = INSTANCE_CUSTOM.x * 6.283;
	float t = TIME * (0.35 + 0.3 * INSTANCE_CUSTOM.y);
	vec3 off = vec3(sin(t + a) + 0.5 * sin(t * 2.3 + a * 3.0), 0.45 * sin(t * 1.4 + a * 2.0), cos(t * 0.9 + a * 1.7) + 0.4 * sin(t * 1.9 + a)) * 0.9;
	vec3 at = MODEL_MATRIX[3].xyz + off;
	float beat = TIME * (0.9 + 0.7 * INSTANCE_CUSTOM.y) + a * 4.0;
	glow = smoothstep(-0.25, 0.75, sin(beat)) * lit;
	vec3 eye = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	glow *= smoothstep(1.2, 3.0, -eye.z);
	eye.xy += VERTEX.xy * INSTANCE_CUSTOM.z * (0.7 + 0.3 * glow);
	POSITION = PROJECTION_MATRIX * vec4(eye, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float halo = pow(max(1.0 - r, 0.0), 2.4) * 0.55;
	float core = smoothstep(0.2, 0.08, r);
	ALBEDO = (colour * halo + mix(colour, vec3(1.0), 0.6) * core) * glow;
}
