shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vel : filter_nearest, repeat_disable;
uniform vec2 texel;
void fragment() {
	float L = texture(vel, UV - vec2(texel.x, 0)).x;
	float R = texture(vel, UV + vec2(texel.x, 0)).x;
	float B = texture(vel, UV - vec2(0, texel.y)).y;
	float T = texture(vel, UV + vec2(0, texel.y)).y;
	vec2 C = texture(vel, UV).xy;
	if (UV.x - texel.x < 0.0) L = -C.x;
	if (UV.x + texel.x > 1.0) R = -C.x;
	if (UV.y - texel.y < 0.0) B = -C.y;
	if (UV.y + texel.y > 1.0) T = -C.y;
	COLOR = vec4(0.5 * (R - L + T - B), 0.0, 0.0, 1.0);
}
