shader_type canvas_item;
// Stone skimming's pond (minigame prototype). Reuses the screens' water code (motion_water.gdshaderinc): its
// wobble, glints and ambient ripple rings, on a still pond seen at a low angle. Each skip adds a ring that
// grows from where the stone touched, sized for how far away it is.
#include "res://scripts/motion_water.gdshaderinc"

uniform vec2 screen_size = vec2(1920.0, 1080.0);
uniform float horizon = 430.0;
uniform vec3 near_colour : source_color = vec3(0.16, 0.36, 0.42);
uniform vec3 far_colour : source_color = vec3(0.72, 0.84, 0.86);
// Skip rings: x, y (screen pixels), age in seconds, scale (1 near the bank, smaller far away; 0 = unused).
uniform vec4 skips[16];
uniform float skip_speed = 110.0;
uniform float skip_life = 3.5;

void fragment() {
	vec2 p = UV * screen_size;
	float depth = clamp((p.y - horizon) / (screen_size.y - horizon), 0.0, 1.0); // 0 at the horizon, 1 at the bank
	vec2 off = wobble(p, TIME * pond_speed, vec2(0.0)) * pond_amp * (0.4 + depth);
	off += ring_offset(p, TIME) * rings * 2.0 * depth;
	float crest_sum = 0.0;
	for (int k = 0; k < 16; k++) {
		vec4 r = skips[k];
		if (r.w <= 0.0 || r.z < 0.0 || r.z > skip_life) {
			continue;
		}
		vec2 d = (p - r.xy) * vec2(1.0, 3.2);  // squashed: a ring on the water seen at a low angle
		float life = r.z / skip_life;
		float radius = r.z * skip_speed * r.w;
		float crest = exp(-pow((length(d) - radius) / (6.0 * r.w + 1.5), 2.0)) * (1.0 - life);
		off += normalize(d + 0.001) * crest * 4.0 * r.w;
		crest_sum += crest;
	}
	float shade = clamp(depth + off.y * 0.004, 0.0, 1.0);
	vec3 col = mix(far_colour, near_colour, pow(shade, 0.6));
	col += sparkle(p, TIME * pond_speed, vec2(0.0)) * pond_glints * (1.0 - depth * 0.6);
	col += crest_sum * 0.8;
	col += shimmer * (noise(p * 0.02 + TIME) - 0.5) * 0.3;
	COLOR = vec4(col, 1.0);
}
