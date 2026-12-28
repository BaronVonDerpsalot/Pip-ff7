shader_type spatial;
render_mode unshaded, cull_disabled;
// The body of a waterfall and the foam at its foot (town_fall.gd). UV.x is round it and UV.y metres it has come down. Lumps of water run down
// the outside, which is what gives it thickness; the edges are cut ragged rather than faded, so that it stays solid and the haze lies over it.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform float which = 0.0;      // its own pattern: 0 is the main body
uniform float heap = 0.0;       // 1: the foam at the foot
uniform float tall = 12.0;
uniform vec3 deep : source_color = vec3(0.36, 0.55, 0.55);
uniform vec3 shade : source_color = vec3(0.62, 0.77, 0.76);
uniform vec3 pale : source_color = vec3(0.86, 0.93, 0.89);
uniform vec3 foam : source_color = vec3(0.99, 0.99, 0.95);

varying vec3 out_way;
varying float swell;

float ripple(vec2 at) {   // round it without a seam
	return 0.5 + 0.25 * sin(at.x * 5.0 * TAU + sin(at.y * 1.3 + which) * 1.6 + which) + 0.25 * sin(at.x * 8.0 * TAU - at.y * 0.9 + which * 2.3);
}

void vertex() {
	out_way = NORMAL;
	if (heap > 0.5) {
		swell = 0.5 + 0.28 * sin(UV.x * 7.0 * TAU + TIME * 3.1) * sin(UV.y * 9.0 - TIME * 4.3) + 0.22 * sin(UV.x * 4.0 * TAU - TIME * 5.7 + UV.y * 5.0);
		VERTEX += NORMAL * (swell - 0.4) * 0.42 * sin(clamp(UV.y * 1.1 + 0.15, 0.0, 1.0) * PI * 0.8);
	} else {
		float far = clamp(UV.y / tall, 0.0, 1.0);
		float run = sqrt(max(UV.y, 0.0)) * 3.2 - TIME * 7.0;   // it goes faster the further it has come
		swell = ripple(vec2(UV.x, run * 0.5)) * 0.6 + 0.4 * (0.5 + 0.5 * sin(run * 2.0 + UV.x * 3.0 * TAU + which));
		VERTEX += NORMAL * (swell - 0.5) * mix(0.05, 0.36, far);
	}
}

void fragment() {
	float lit = dot(normalize(out_way), normalize(vec3(-0.45, 0.6, 0.55)));
	if (heap > 0.5) {
		float t = texture(paint, vec2(UV.x * 1.5, UV.y * 0.35 - TIME * 0.12)).r;
		float b = swell * 0.6 + lit * 0.4 + (t - 0.5) * 0.9 + 0.02;
		ALBEDO = mix(shade, mix(pale, foam, smoothstep(0.50, 0.54, b)), smoothstep(0.26, 0.31, b));
		ALPHA = step(UV.y + (0.5 - t) * 1.1, 0.93);
	} else {
		float far = clamp(UV.y / tall, 0.0, 1.0);
		float run = sqrt(max(UV.y, 0.0)) * 3.2;
		float slow = texture(paint, vec2(UV.x * 1.0 + which * 0.17, run * 0.045 - TIME * 0.16)).g;
		float quick = texture(paint, vec2(UV.x * 3.0 + which * 0.31, run * 0.09 - TIME * 0.42)).r;
		float streak = slow * 0.5 + quick * 0.5;
		float b = streak + (swell - 0.5) * 0.30 + lit * 0.16 + far * 0.05 - 0.09;
		vec3 c = mix(deep, shade, smoothstep(0.38, 0.42, b));
		c = mix(c, pale, smoothstep(0.47, 0.51, b));
		ALBEDO = mix(c, foam, smoothstep(0.57, 0.61, b));
		// torn into threads: the strands from the start, the body only low down
		float torn = which > 0.0 ? 0.42 + 0.10 * far : 0.30 + 0.10 * far;
		ALPHA = step(torn, streak + 0.05 * swell);
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
