shader_type canvas_item;
// Mood (scripts/screen_fx.gd): a grade over the whole finished screen, Pip and the mole included, relit from
// the depth map so the distance changes differently from the foreground.
//   time_of_day   0 = as painted, 0.5 = golden evening, 1 = night
//   rain          0..1: a wet, greyer screen with slanting streaks (the ripples on the water are in fx_painting);
//                 rain_drops, rain_opacity and rain_length tune the streaks
//   murk          0..1: ink spreading out from murk_source, draining colour and darkening what it reaches
//   overcast      0..1: the sun behind cloud: flatter, greyer, a little darker light (the Weather autoload)
//   fog           0..1: drifting fog thickening with distance; the near ground and characters stay clearest
//   dawn          0..1: the warm half of time_of_day is morning, not evening: pinker and cooler than gold
// Overcast goes on before the time of day, so the evening still warms it. Fog goes on after, in its own colour
// lit by the time of day, so night fog reads as pale moonlit mist rather than more darkness.
#include "res://scripts/fx_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform float time_of_day : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float rain_drops : hint_range(0.0, 4.0) = 1.0;     // how many streaks: 1 = as first tried, 2 = twice as many
uniform float rain_opacity : hint_range(0.0, 2.0) = 1.0;   // how strongly the streaks show: 1 = as first tried
uniform float rain_length : hint_range(0.2, 4.0) = 1.0;    // how long each streak is: 1 = as first tried
uniform float murk : hint_range(0.0, 1.0) = 0.0;
uniform vec2 murk_source = vec2(860.0, 640.0);   // painting pixels: where the murk spreads from
uniform vec3 murk_colour : source_color = vec3(0.22, 0.12, 0.3);
uniform float overcast : hint_range(0.0, 1.0) = 0.0;
uniform float fog : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fog_colour : source_color = vec3(0.8, 0.83, 0.86);
uniform float dawn : hint_range(0.0, 1.0) = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 grade_time(vec3 c, float near, float sky, float t) {
	float l = luma(c);
	// Evening: warm and a touch darker, the distance hazed gold, the sky toward orange.
	// Dawn (dawn = 1): rose rather than gold, and cooler in the shadows.
	vec3 eve = c * mix(vec3(1.12, 0.92, 0.72), vec3(1.07, 0.9, 0.9), dawn);
	eve = mix(eve, mix(vec3(1.0, 0.72, 0.42), vec3(1.0, 0.76, 0.72), dawn) * (0.4 + l), (1.0 - near) * 0.35);
	eve = mix(eve, mix(vec3(1.0, 0.62, 0.38), vec3(1.0, 0.7, 0.68), dawn) * (0.55 + 0.6 * l), sky * 0.55);
	eve *= 0.92;
	// Night: blue moonlight, colour drained, the distance darker than the foreground; the sky deep blue.
	vec3 nite = mix(vec3(l), c, 0.35) * vec3(0.45, 0.58, 0.95);
	nite *= mix(0.35, 0.7, smoothstep(0.1, 0.8, near));
	nite = mix(nite, vec3(0.05, 0.08, 0.2) + vec3(0.2, 0.25, 0.4) * l, sky);
	vec3 out_c = t < 0.5 ? mix(c, eve, t * 2.0) : mix(eve, nite, (t - 0.5) * 2.0);
	return out_c;
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float near = fx_near_soft(world);
	float sky = fx_sky(world);

	if (overcast > 0.0) {
		// Flat grey light: less contrast and colour, a touch darker, the sky toward cloud grey.
		float l = luma(c);
		vec3 dull = mix(vec3(l), c, 0.55);
		dull = mix(vec3(0.42), dull, 0.78) * 0.9;
		dull = mix(dull, vec3(0.72, 0.75, 0.79) * (0.75 + 0.3 * l), sky * 0.8);
		c = mix(c, dull, overcast);
	}

	if (time_of_day > 0.0) {
		c = grade_time(c, near, sky, time_of_day);
	}

	if (fog > 0.0) {
		// Thick in the distance, thinning toward the viewer, in slow drifting banks laid on the ground.
		vec2 g = fx_ground(world, near);
		float n = fx_fbm(g * vec2(2.2, 3.5) + vec2(TIME * 0.025, TIME * 0.006));
		float far = 1.0 - smoothstep(0.12, 0.85, near);
		float amount = clamp(far * 1.1 + (n - 0.5) * 0.7, 0.0, 1.0);
		amount *= fog * (0.55 + 0.45 * fog);
		// Not the raw sky mask here: it holds the fronds where they hang at rest, and they'd leave fog ghosts.
		vec3 fc = time_of_day > 0.0 ? grade_time(fog_colour, 1.0, 0.0, time_of_day) : fog_colour;
		// Moonlit mist: greyer than the night grade, and glowing a little against the dark.
		float moon = smoothstep(0.5, 1.0, time_of_day);
		fc = mix(fc, vec3(luma(fc)) * vec3(0.82, 0.88, 1.0) * 1.3, moon * 0.6);
		c = mix(c, fc * (0.92 + 0.16 * n), clamp(amount, 0.0, 0.94));
	}

	if (rain > 0.0) {
		// Wet: darker, a little greyer and cooler, the distance lost in the rain.
		float l = luma(c);
		c = mix(c, mix(vec3(l), c, 0.7) * vec3(0.85, 0.9, 1.0) * 0.82, rain);
		c = mix(c, vec3(0.62, 0.66, 0.72) * (0.6 + 0.4 * l), (1.0 - near) * 0.35 * rain);
		// Streaks: thin slanting lines in three layers falling at different speeds.
		float streaks = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			vec2 q = world * vec2(1.0, 1.0) + vec2(world.y * 0.18, 0.0);  // slant
			q.y -= TIME * (900.0 + fi * 350.0);
			// Each cell holds at most one streak; a longer streak gets a taller cell, so the count of streaks
			// on screen stays what rain_drops says.
			vec2 cell = vec2(5.0 + fi * 3.0, (90.0 + fi * 40.0) * rain_length);
			vec2 id = floor(q / cell);
			vec2 f = fract(q / cell);
			float share = clamp((0.14 + rain * 0.12) * rain_drops, 0.0, 1.0);  // of cells with a streak
			float on = step(1.0 - share, fx_hash(id + fi * 13.0));
			float line = smoothstep(0.5, 0.0, abs(f.x - 0.5) * cell.x) * smoothstep(0.0, 0.3, f.y) * smoothstep(1.0, 0.6, f.y);
			streaks += line * on * (0.5 - fi * 0.12);
		}
		c = mix(c, vec3(0.85, 0.9, 1.0), clamp(streaks * rain * rain_opacity, 0.0, 0.6 * max(rain_opacity, 1.0)));
	}

	if (murk > 0.0) {
		// Distance from the source, roughened by noise so the edge runs like ink in wet paper.
		vec2 d = (world - murk_source) / painting_size.x;
		float wob = fx_fbm(world * 0.006 + vec2(TIME * 0.05, 0.0)) - 0.5;
		float r = length(d * vec2(1.0, 1.6)) + wob * 0.18;
		float reach = murk * 1.25;
		float inside = smoothstep(reach, reach - 0.06, r);
		float edge = inside * smoothstep(reach - 0.12, reach - 0.02, r);  // the dark tide line at the front
		float l = luma(c);
		vec3 drained = mix(vec3(l), c, 0.25) * 0.6 + murk_colour * 0.35;
		// Tendrils of ink inside it.
		float tendril = smoothstep(0.55, 0.75, fx_fbm(world * 0.012 - vec2(0.0, TIME * 0.03)));
		drained = mix(drained, murk_colour * 0.5, tendril * 0.35);
		c = mix(c, drained, inside);
		c = mix(c, murk_colour * 0.35, edge * 0.7);
	}
	COLOR = vec4(c, 1.0);
}
