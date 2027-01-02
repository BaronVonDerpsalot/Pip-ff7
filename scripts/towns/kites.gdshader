shader_type spatial;
// Kites over the market, each on its string, and the bunting between the masts (Kites). UV2.x: 0 a kite, 1 its tail, 2 its string, 3 bunting.
// A kite's instance stands where its string is tied; INSTANCE_CUSTOM: how long that is, its own beat, which shape its patches are.
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;
varying vec3 tint;
varying flat float part;
varying vec2 on;

vec3 flies(float long_, float beat, float t) {
	float a = 0.55 + 0.16 * sin(t * 0.23 + beat * 9.0) + 0.05 * sin(t * 0.9 + beat * 20.0);
	float e = 0.95 + 0.14 * sin(t * 0.31 + beat * 14.0);
	return vec3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * long_;
}

void vertex() {
	part = UV2.x;
	on = UV;
	tint = COLOR.rgb;
	vec3 w;
	if (part > 2.5) {
		w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		w += vec3(0.25, 0.1, 0.3) * sin(clock * 3.0 + w.x * 1.1 + w.z * 0.8) * UV.y;
	} else {
		float long_ = INSTANCE_CUSTOM.x;
		float beat = INSTANCE_CUSTOM.y;
		vec3 tied = MODEL_MATRIX[3].xyz;
		vec3 up_there = flies(long_, beat, clock);
		vec3 wind = normalize(vec3(0.85, 0.1, 0.52));
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), wind));
		float roll = 0.35 * sin(clock * 0.8 + beat * 30.0);
		vec3 across = side * cos(roll) + vec3(0.0, 1.0, 0.0) * sin(roll);
		vec3 high = normalize(cross(wind, across)) * 0.8 + wind * 0.55;
		if (part < 0.5) {
			w = tied + up_there + (across * VERTEX.x + high * VERTEX.y) * 1.7 - wind * abs(VERTEX.x) * -0.25;
		} else if (part < 1.5) {
			float s = UV.y;
			w = tied + up_there - high * 1.9 + wind * s * 6.0 - vec3(0.0, 1.0, 0.0) * s * 2.2 + (across * 0.8 + vec3(0.0, 0.7, 0.0)) * sin(clock * 3.2 - s * 9.0 + beat * 10.0) * s * 0.9 + high * VERTEX.y * 0.34;
		} else {
			float s = UV.y;
			w = tied + up_there * s - vec3(0.0, 1.0, 0.0) * sin(s * 3.14159) * long_ * 0.07 + side * VERTEX.x * 0.02;
		}
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec3 c = tint;
	if (part < 0.5) {
		c = (on.x > 0.0) == (on.y > 0.0) ? tint : mix(tint, vec3(1.0, 0.95, 0.83), 0.85);
		c = mix(c, vec3(0.42, 0.25, 0.22), step(min(abs(on.x), abs(on.y)), 0.035));
	} else if (part < 1.5) {
		c = fract(on.y * 5.0) > 0.5 ? tint : vec3(1.0, 0.94, 0.82);
	} else if (part < 2.5) {
		c = vec3(0.45, 0.34, 0.32);
	}
	ALBEDO = mix(c, c * vec3(0.20, 0.23, 0.42) + tint * 0.10, night);
}
