shader_type canvas_item;

// Tilt-shift blur (scripts/post_pass.gd), like Octopath Traveler: the screen stays sharp in a band around
// Pip and blurs smoothly towards the top and bottom, so the scene reads like a miniature. Drawn on a
// full-screen rectangle over everything.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float focus_y = 0.6;       // the sharp band's middle, 0 top .. 1 bottom of the view
uniform float band = 0.16;         // half the sharp band's height, as a share of the view
uniform float ramp = 0.35;         // how far past the band the blur takes to reach full
uniform float max_blur = 7.0;      // pixels, at full blur
uniform float top_bias = 1.25;     // the top (far away) blurs more than the bottom

void fragment() {
	float d = SCREEN_UV.y - focus_y;
	float amount = smoothstep(band, band + ramp, abs(d)) * (d < 0.0 ? top_bias : 1.0);
	float r = max_blur * amount;
	vec3 sum = texture(screen_tex, SCREEN_UV).rgb;
	float n = 1.0;
	if (r > 0.3) {
		// Two rings of eight taps, turned against each other, for a soft round blur.
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec2 dir = vec2(cos(a), sin(a));
			sum += texture(screen_tex, SCREEN_UV + dir * r * 0.5 * SCREEN_PIXEL_SIZE).rgb;
			sum += texture(screen_tex, SCREEN_UV + vec2(cos(a + 0.39), sin(a + 0.39)) * r * SCREEN_PIXEL_SIZE).rgb;
			n += 2.0;
		}
	}
	COLOR = vec4(sum / n, 1.0);
}
