shader_type spatial;
// Hesper's family on their way out for the evening (BatRibbon): one long ribbon that pours out of the belfry, winds down round the tower, up again and
// away over the sea. All of it is worked out here from where each bat is in the line. INSTANCE_CUSTOM: x its place in the line (0 to 1), y and z how far
// it keeps from the middle of it, w a number of its own. `speck` draws the light each of them carries in place of the bat.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float t = 0.0;            // seconds since they set off
uniform float lasts = 46.0;
uniform float line = 0.62;        // how much of the way the line of them covers
uniform vec3 tower = vec3(0.0);   // the belfry's middle
uniform vec3 away = vec3(1.0, 0.0, 0.3);
uniform vec3 fur : source_color = vec3(0.17, 0.11, 0.24);
varying float there;

vec3 way(float s) {               // s: 0 in the belfry, 1 out of sight
	float turns = s * 5.2;
	float a = turns * 6.28318 * smoothstep(0.0, 0.1, s) + 0.6;
	float wide = mix(1.2, 7.5, smoothstep(0.0, 0.12, s)) + 5.5 * smoothstep(0.2, 0.75, s);
	float high = 2.0 - 15.0 * smoothstep(0.05, 0.42, s) + 25.0 * smoothstep(0.42, 0.95, s);
	vec3 round_ = vec3(cos(a) * wide, high + sin(a * 2.0) * 0.9, sin(a) * wide);
	float gone = smoothstep(0.74, 1.0, s);
	return tower + round_ * (1.0 - 0.6 * gone) + away * gone * gone * 150.0;
}

void vertex() {
	float s = clamp(t / lasts * (1.0 + line) - INSTANCE_CUSTOM.x * line, 0.0, 1.0);
	there = smoothstep(0.0, 0.015, s) * (1.0 - smoothstep(0.96, 1.0, s));
	vec3 p = way(s);
	vec3 on = way(min(s + 0.004, 1.0)) - way(max(s - 0.004, 0.0));
	vec3 ahead = length(on) > 0.0001 ? normalize(on) : vec3(0.0, 0.0, 1.0);
	vec3 right = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, ahead);
	float own = INSTANCE_CUSTOM.w * 43.0;
	float loose = 0.35 + 1.15 * smoothstep(0.0, 0.1, s);
	p += (right * (INSTANCE_CUSTOM.y + 0.35 * sin(t * 1.7 + own)) + up * (INSTANCE_CUSTOM.z + 0.3 * sin(t * 2.3 + own * 2.0))) * loose;
#ifdef SPECK
	vec3 v = (VIEW_MATRIX * vec4(p - ahead * 0.16 - up * 0.1, 1.0)).xyz;
	v.xy += VERTEX.xy * (0.24 + 0.08 * sin(t * 5.0 + own)) * there;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
#else
	float flap = sin(t * (15.0 + 4.0 * fract(own)) + own * 3.0);
	float wing = abs(VERTEX.x);
	vec3 v = right * VERTEX.x * (1.0 - 0.2 * abs(flap)) + up * (VERTEX.y + wing * flap * 0.75) + ahead * VERTEX.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + v * there * (0.85 + 0.35 * fract(own * 1.7)), 1.0);
#endif
}

void fragment() {
#ifdef SPECK
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = mix(vec3(1.0, 0.72, 0.30), vec3(1.0, 0.97, 0.85), smoothstep(0.4, 0.0, d)) * (pow(max(1.0 - d, 0.0), 2.0) * 0.75 + smoothstep(0.32, 0.0, d)) * there;
#else
	ALBEDO = fur;
#endif
}
