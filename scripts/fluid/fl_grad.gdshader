shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vel : filter_nearest, repeat_disable;
uniform sampler2D prs : filter_nearest, repeat_disable;
uniform vec2 texel;
void fragment() {
	float L = texture(prs, UV - vec2(texel.x, 0)).x;
	float R = texture(prs, UV + vec2(texel.x, 0)).x;
	float B = texture(prs, UV - vec2(0, texel.y)).x;
	float T = texture(prs, UV + vec2(0, texel.y)).x;
	vec2 v = texture(vel, UV).xy - 0.5 * vec2(R - L, T - B);
	COLOR = vec4(v, 0.0, 1.0);
}
