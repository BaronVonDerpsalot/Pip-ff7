shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha, shadows_disabled, fog_disabled;
// Somebody made of the murk's smoke (LowmereGlimpse): a violet shape, bright at the edges, that wavers and never quite holds.
uniform float shown = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	float waver = 0.5 + 0.5 * sin(at.y * 11.0 - TIME * 2.6 + sin(at.x * 9.0 + TIME) * 1.4);
	ALBEDO = mix(vec3(0.5, 0.26, 0.78), vec3(1.0, 0.86, 1.0), clamp(rim + waver * 0.16, 0.0, 1.0));
	ALPHA = clamp(shown * (0.8 + rim * 0.4 + waver * 0.12), 0.0, 1.0);
}
