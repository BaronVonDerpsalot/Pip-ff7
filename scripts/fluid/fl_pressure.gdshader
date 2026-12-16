shader_type canvas_item;
render_mode unshaded;
uniform sampler2D prs : filter_nearest, repeat_disable;
uniform sampler2D div_tex : filter_nearest, repeat_disable;
uniform vec2 texel;
uniform float decay = 0.8;
void fragment() {
	float L = texture(prs, UV - vec2(texel.x, 0)).x;
	float R = texture(prs, UV + vec2(texel.x, 0)).x;
	float B = texture(prs, UV - vec2(0, texel.y)).x;
	float T = texture(prs, UV + vec2(0, texel.y)).x;
	float d = texture(div_tex, UV).x;
	COLOR = vec4((L + R + B + T - d) * 0.25 * decay, 0.0, 0.0, 1.0);
}
