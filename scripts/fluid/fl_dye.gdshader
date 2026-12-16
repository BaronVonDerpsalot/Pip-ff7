shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vel : filter_linear, repeat_disable;
uniform sampler2D dye : filter_linear, repeat_disable;
uniform vec2 texel;
uniform float dt = 0.016;
uniform float dt_decay = 0.016;   // real-time step: the dye fades at the same real speed whatever the sim speed
uniform float dissipation = 0.5;
uniform float aspect = 1.0;
uniform bool use_mask = false;
uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform int n_splats = 0;
uniform vec4 splat_pos_r[8];
uniform vec4 splat_color[8];
void fragment() {
	vec2 v = texture(vel, UV).xy;
	vec4 c = texture(dye, UV - dt * v * texel);
	c.rgb *= 1.0 / (1.0 + dissipation * dt_decay);
	for (int i = 0; i < 8; i++) {
		if (i >= n_splats) break;
		vec2 d = UV - splat_pos_r[i].xy;
		d.x *= aspect;
		float w = exp(-dot(d, d) / splat_pos_r[i].z);
		c.rgb += splat_color[i].rgb * w;
	}
	if (use_mask) c.rgb *= smoothstep(0.1, 0.7, texture(water_mask, UV).r);
	COLOR = vec4(min(c.rgb, vec3(4.0)), 1.0);
}
