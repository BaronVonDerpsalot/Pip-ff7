shader_type spatial;
render_mode unshaded;
// Compatibility check (ours): inverts whatever hint_screen_texture holds behind the water plane, with a small wobble.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
void fragment() {
	vec2 uv = SCREEN_UV + vec2(sin(SCREEN_UV.y * 60.0) * 0.01, 0.0);
	ALBEDO = vec3(1.0) - texture(screen_tex, uv).rgb;
}
