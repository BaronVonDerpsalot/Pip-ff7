shader_type spatial;
// Pip's zorb: clear rubber, frosted toward the rim, with coloured patches on it so it can be seen to roll.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 frost : source_color = vec4(0.86, 0.95, 1.0, 1.0);

varying vec3 local;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	local = normalize(VERTEX);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - facing, 1.6);
	float speck = hash(floor(local * 26.0));
	vec3 col = frost.rgb;
	float a = 0.07 + rim * 0.68 + speck * 0.09;
	// Four ringed patches, on the sides and the poles (none in front of his face or belly).
	vec3 q = abs(local);
	float axis = max(q.x, q.y);
	float patch_ = smoothstep(0.955, 0.962, axis);
	float ring = patch_ * (1.0 - smoothstep(0.975, 0.982, axis));
	vec3 tint = q.x == axis ? vec3(1.0, 0.42, 0.45) : vec3(1.0, 0.80, 0.25);
	col = mix(col, tint, ring);
	a = max(a, ring * 0.85);
	// Two seams.
	float seam = 1.0 - smoothstep(0.008, 0.018, min(abs(local.x + local.y), abs(local.z - local.y)) );
	a = max(a, seam * 0.28);
	if (!FRONT_FACING) {
		a *= 0.35;
	} else {
		float shine = pow(max(dot(normalize(NORMAL), normalize(vec3(-0.45, 0.6, 0.66))), 0.0), 28.0);
		col = mix(col, vec3(1.0), shine);
		a = max(a, shine * 0.9);
	}
	ALBEDO = col;
	ALPHA = a;
}
