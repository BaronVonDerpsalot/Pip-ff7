shader_type canvas_item;

// Tilt-shift blur (scripts/tilt_shift_3d.gd; post_pass.gd on the painted screens), like Octopath Traveler: the screen stays sharp in a band around
// Pip and blurs smoothly towards the top and bottom, so the scene reads like a miniature. Drawn on a
// full-screen rectangle over everything.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float focus_y = 0.6;       // the sharp band's middle, 0 top .. 1 bottom of the view
uniform float band = 0.16;         // half the sharp band's height, as a share of the view
uniform float ramp = 0.35;         // how far past the band the blur takes to reach full
uniform float max_blur = 7.0;      // pixels, at full blur
uniform float top_bias = 1.25;     // the top (far away) blurs more than the bottom
uniform float starry = 0.0;        // 1 under a starry sky, which is left sharp: blurred, the stars vanish
uniform float sky_line = 0.0;      // where the horizon falls, as a share of the view; above it is sky
// Words standing in the 3D picture, as (left, top, right, bottom) shares of the view: they are never blurred (TiltShift3D).
const int KEEP_MAX = 32;
uniform vec4 keep[KEEP_MAX];
uniform int kept = 0;
uniform float keep_edge = 0.012;   // over how much of the view the blur comes back round them

void fragment() {
	float d = SCREEN_UV.y - focus_y;
	float amount = smoothstep(band, band + ramp, abs(d)) * (d < 0.0 ? top_bias : 1.0);
	float r = max_blur * amount;
	r *= 1.0 - starry * (1.0 - smoothstep(sky_line - 0.06, sky_line, SCREEN_UV.y));
	for (int i = 0; i < kept; i++) {
		vec2 out_by = max(max(keep[i].xy - SCREEN_UV, SCREEN_UV - keep[i].zw), vec2(0.0));
		r *= smoothstep(0.0, keep_edge, length(out_by));
	}
	vec3 sum = texture(screen_tex, SCREEN_UV).rgb;
	float n = 1.0;
	if (r > 0.3) {
		// Eight taps, alternately at half and full radius: soft enough at this size, and cheap on a small card.
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398 + 0.39;
			float reach = (i % 2 == 0) ? r : r * 0.55;
			sum += texture(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * reach * SCREEN_PIXEL_SIZE).rgb;
			n += 1.0;
		}
	}
	COLOR = vec4(sum / n, 1.0);
}
