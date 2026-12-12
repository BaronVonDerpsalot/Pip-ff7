shader_type canvas_item;
// World-map look trial: a colour grade on the finished picture (cool shadows, warm highlights, a little more
// contrast and colour), a soft bloom on the bright parts, and a gentle vignette. Drawn on a full-screen
// rectangle (scripts/world_map_look.gd). Off by default.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float contrast = 1.08;
uniform float saturation = 1.12;
uniform vec3 shadows : source_color = vec3(0.90, 0.95, 1.08);
uniform vec3 highlights : source_color = vec3(1.08, 1.02, 0.90);
uniform float bloom = 0.35;
uniform float vignette = 0.28;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	// Bloom: average a ring of taps, keep only what's brighter than the threshold, add it back.
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5236;
		for (int k = 1; k <= 2; k++) {
			vec2 o = vec2(cos(a), sin(a)) * float(k) * 9.0 * SCREEN_PIXEL_SIZE;
			vec3 s = texture(screen_tex, SCREEN_UV + o).rgb;
			glow += max(s - vec3(0.72), vec3(0.0));
		}
	}
	c += glow / 24.0 * 3.0 * bloom;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= mix(shadows, highlights, smoothstep(0.15, 0.85, l));
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - dot(d, d) * vignette * 2.2;
	COLOR = vec4(c, 1.0);
}
