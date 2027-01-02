shader_type spatial;
// Smoke, sparks and rings of coloured steam (Steam): each is a card that turns to whoever looks. INSTANCE_CUSTOM: its place in the line, which kind
// (0 smoke from a chimney, 1 part of a ring, 2 a spark), when it was let go, how big it is.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;
varying vec3 tint;
varying float there;
varying flat float kind;

void vertex() {
	tint = COLOR.rgb;
	kind = INSTANCE_CUSTOM.y;
	float own = INSTANCE_CUSTOM.x;
	float big = INSTANCE_CUSTOM.w;
	vec3 at = MODEL_MATRIX[3].xyz;
	float wide;
	if (kind < 0.5) {                              // up, off down the wind, and thinner
		float age = fract(clock * 0.085 + own);
		at += vec3(age * age * 7.0 + 0.5 * sin(clock * 0.7 + own * 20.0) * age, age * 9.0 * big, age * age * 3.0);
		wide = (0.45 + 2.3 * age) * big;
		there = smoothstep(0.0, 0.12, age) * pow(1.0 - age, 0.7);
	} else if (kind < 1.5) {                       // a ring: goes up, opens, and lets go of itself
		float age = (clock - INSTANCE_CUSTOM.z) / 2.6;
		float live = step(0.0, age) * step(age, 1.0);
		float round_ = own * 6.28318;
		float out_ = 0.25 + 2.9 * sqrt(max(age, 0.0));
		at += vec3(cos(round_) * out_, 5.5 * (1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 2.0)) + 0.12 * sin(round_ * 3.0 + clock * 3.0), sin(round_) * out_) * big;
		wide = (0.42 + 0.62 * age) * big * live;
		there = smoothstep(0.0, 0.06, age) * pow(1.0 - clamp(age, 0.0, 1.0), 1.1) * live;
	} else {                                       // a spark: quick, and all over the place
		float age = fract(clock * (0.28 + 0.2 * own) + own * 7.0);
		at += vec3(sin(own * 50.0 + age * 5.0) * 1.6 * age + age * age * 3.0, age * 7.5 + sin(own * 90.0) * 0.6, cos(own * 70.0 + age * 4.0) * 1.6 * age);
		wide = 0.10 * big * (1.0 - age) * smoothstep(0.35, 0.7, night);
		there = 1.0;
	}
	vec3 eye = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(eye + vec3(VERTEX.xy * wide * 2.0, 0.0), 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float puff = smoothstep(1.0, 0.72, d + 0.10 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 5.0 + clock * 0.6));   // a hard edge, as the clouds have
	float lit = smoothstep(0.75, 0.15, UV.y + 0.25 * (UV.x - 0.5));
	if (kind > 1.5) {
		ALBEDO = tint;
		ALPHA = smoothstep(1.0, 0.4, d);
	} else {
		vec3 day = mix(tint * 0.80, min(tint * 1.12, vec3(1.0)), lit);
		ALBEDO = mix(day, kind > 0.5 ? tint * 1.05 : day * vec3(0.20, 0.23, 0.40), night);
		ALPHA = puff * there * (kind > 0.5 ? 0.9 : 0.92);
	}
}
