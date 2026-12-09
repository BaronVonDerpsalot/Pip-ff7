shader_type canvas_item;

// A puddle laid on the painting (scripts/puddle_splashes.gd): an uneven patch of shallow water that darkens the
// ground under it, picks up the sky's colour towards its far edge, and ripples in rings where Pip steps.
// Drawn on a square sprite stretched to the puddle's size; UV 0..1 across it.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec4 sky_colour : source_color = vec4(0.42, 0.66, 0.95, 1.0);
uniform float seed = 0.0;
uniform float depth = 0.55;          // how much the water darkens the mud under it
uniform float sky = 0.7;            // how much sky it reflects at its far edge
uniform vec2 size_px = vec2(100.0, 36.0);
// Up to four rings: x, y (0..1 across the puddle), age in seconds, strength.
uniform vec4 rings[4];

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	// An uneven edge: the ellipse's radius wanders with the angle.
	float ang = atan(c.y, c.x);
	float wobble = noise(vec2(cos(ang), sin(ang)) * 1.8 + seed * 7.3) * 0.38 + noise(vec2(cos(ang), sin(ang)) * 4.0 + seed) * 0.12;
	float r = length(c) / (0.62 + wobble);
	float inside = 1.0 - smoothstep(0.92, 1.0, r);
	if (inside <= 0.0) {
		discard;
	}
	// Rings: a crest moving out from each step, squashed like the puddle.
	vec2 off = vec2(0.0);
	float crest_sum = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 ring = rings[i];
		if (ring.w <= 0.0) {
			continue;
		}
		vec2 d = (UV - ring.xy) * size_px * vec2(1.0, 2.2);
		float dist = length(d);
		float radius = 8.0 + ring.z * 120.0;
		float fade = ring.w * exp(-ring.z * 2.6);
		float crest = exp(-pow((dist - radius) / 5.0, 2.0)) * fade;
		crest += 0.4 * exp(-pow((dist - radius * 0.55) / 4.0, 2.0)) * fade * smoothstep(0.1, 0.3, ring.z);
		off += normalize(d + 0.0001) * crest * 2.0;
		crest_sum += crest;
	}
	vec4 ground = texture(screen_tex, SCREEN_UV + off * SCREEN_PIXEL_SIZE);
	float far = clamp(1.0 - UV.y * 1.3, 0.0, 1.0);  // the far edge reflects the bright sky
	vec3 wet = ground.rgb * (1.0 - depth);
	wet = mix(wet, sky_colour.rgb, sky * (0.45 + 0.55 * far));
	float rim = smoothstep(0.7, 0.95, r) * (1.0 - smoothstep(0.95, 1.0, r));
	wet = mix(wet, ground.rgb * 0.7, rim * 0.6);  // a darker band of wet mud around the edge
	// A soft band of brighter sky across the middle, broken up a little, as the painting's own ponds have.
	float glint = smoothstep(0.25, 0.0, abs(c.y + 0.15 + 0.1 * c.x)) * (0.6 + 0.4 * noise(c * 6.0 + seed));
	wet += glint * 0.18 * vec3(1.0, 1.0, 0.95) * inside;
	wet += crest_sum * 0.55 * vec3(1.0, 0.97, 0.9);
	COLOR = vec4(wet, inside);
}
