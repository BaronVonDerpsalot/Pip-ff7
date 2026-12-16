shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vel : filter_nearest, repeat_disable;
uniform vec2 texel;
void fragment() {
	float L = texture(vel, UV - vec2(texel.x, 0)).y;
	float R = texture(vel, UV + vec2(texel.x, 0)).y;
	float B = texture(vel, UV - vec2(0, texel.y)).x;
	float T = texture(vel, UV + vec2(0, texel.y)).x;
	COLOR = vec4(0.5 * (R - L - T + B), 0.0, 0.0, 1.0);
}
