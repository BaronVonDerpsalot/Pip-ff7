shader_type canvas_item;
// OURS (not from godotshaders; nothing there was a drop-in paper overlay for 3D). Full-screen ColorRect over the 3D view:
// multiplies a procedural paper grain and a soft edge vignette into the finished frame. Reads hint_screen_texture only
// for the pass-through, which Compatibility supports. Pixel-locked to the screen so it doesn't swim when the camera moves.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float grain : hint_range(0.0, 0.3) = 0.07;
uniform float fibre : hint_range(0.0, 0.3) = 0.05;
uniform float vignette : hint_range(0.0, 1.0) = 0.25;
uniform vec3 paper_tint : source_color = vec3(1.0, 0.97, 0.90);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.35;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec2 px = FRAGCOORD.xy;
	float g = vn(px * 0.9) * 0.6 + vn(px * 0.23) * 0.4;                 // paper tooth
	float fb = vn(vec2(px.x * 0.02, px.y * 0.45)) * vn(vec2(px.x * 0.4, px.y * 0.03)); // faint fibres
	c *= 1.0 - grain * (g - 0.5) * 2.0 - fibre * fb;
	c = mix(c, c * paper_tint, tint_amount);
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * smoothstep(0.25, 0.8, dot(q, q) * 2.0);
	COLOR = vec4(c, 1.0);
}
