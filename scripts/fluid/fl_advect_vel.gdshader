shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vel : filter_linear, repeat_disable;
uniform sampler2D curl_tex : filter_nearest, repeat_disable;
uniform vec2 texel;
uniform float dt = 0.016;
uniform float damping = 0.2;
uniform float viscosity = 0.0;
uniform float vorticity = 20.0;
uniform float aspect = 1.0;
uniform vec2 current = vec2(0.0);   // constant push, texels/s per second
uniform bool use_mask = false;
uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform int n_splats = 0;
uniform vec4 splat_pos_r[8];   // xy uv, z radius, w unused
uniform vec4 splat_force[8];   // xy force in texels/s
void fragment() {
	vec2 v = texture(vel, UV).xy;
	vec2 back = UV - dt * v * texel;
	vec2 nv = texture(vel, back).xy;
	// viscosity: blend towards neighbour average
	vec2 avg = (texture(vel, UV + vec2(texel.x, 0)).xy + texture(vel, UV - vec2(texel.x, 0)).xy
		+ texture(vel, UV + vec2(0, texel.y)).xy + texture(vel, UV - vec2(0, texel.y)).xy) * 0.25;
	nv = mix(nv, avg, clamp(viscosity, 0.0, 1.0));
	// vorticity confinement
	float cL = texture(curl_tex, UV - vec2(texel.x, 0)).x;
	float cR = texture(curl_tex, UV + vec2(texel.x, 0)).x;
	float cB = texture(curl_tex, UV - vec2(0, texel.y)).x;
	float cT = texture(curl_tex, UV + vec2(0, texel.y)).x;
	float cC = texture(curl_tex, UV).x;
	vec2 f = 0.5 * vec2(abs(cT) - abs(cB), abs(cR) - abs(cL));
	f /= length(f) + 1e-4;
	f *= vorticity * cC;
	f.y = -f.y;
	nv += f * dt;
	nv += current * dt;
	nv *= 1.0 / (1.0 + damping * dt);
	for (int i = 0; i < 8; i++) {
		if (i >= n_splats) break;
		vec2 d = UV - splat_pos_r[i].xy;
		d.x *= aspect;
		nv += splat_force[i].xy * exp(-dot(d, d) / splat_pos_r[i].z);
	}
	if (use_mask) nv *= smoothstep(0.2, 0.9, texture(water_mask, UV).r);
	COLOR = vec4(clamp(nv, vec2(-1000.0), vec2(1000.0)), 0.0, 1.0);
}
