shader_type spatial;
// Paper boats with a candle in, let go on the water after dark (LittleLights). UV2.x: 0 paper, 1 the light round it, 2 what the water makes of that.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;
uniform float level = 0.0;
varying vec3 tint;
varying flat float part;
varying vec2 on;
varying float flick;

void vertex() {
	part = UV2.x;
	on = UV;
	tint = COLOR.rgb;
	float beat = INSTANCE_CUSTOM.x;
	float out_ = smoothstep(0.35 + 0.5 * INSTANCE_CUSTOM.y, 0.5 + 0.5 * INSTANCE_CUSTOM.y, night);      // not all at once
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = clock * 0.07 + beat * 6.28318;
	at.xz += vec2(cos(t) + 0.4 * cos(t * 2.3), sin(t) + 0.4 * sin(t * 1.9)) * INSTANCE_CUSTOM.z;
	at.y = level + 0.03 + 0.05 * sin(clock * 1.1 + beat * 40.0);
	flick = 0.85 + 0.15 * sin(clock * 7.0 + beat * 90.0) * sin(clock * 4.3 + beat * 50.0);
	float turn_ = t + 1.57;
	if (part < 0.5) {
		vec3 v = VERTEX * out_ * 1.5;
		vec3 w = at + vec3(v.x * cos(turn_) - v.z * sin(turn_), v.y, v.x * sin(turn_) + v.z * cos(turn_));
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	} else {
		vec3 eye = (VIEW_MATRIX * vec4(at + vec3(0.0, part < 1.5 ? 0.5 : -0.05, 0.0), 1.0)).xyz;
		vec2 card = part < 1.5 ? VERTEX.xy * 2.1 : vec2(VERTEX.x * 0.42, VERTEX.y * 1.5 - 1.5);
		POSITION = PROJECTION_MATRIX * vec4(eye + vec3(card * out_, 0.0), 1.0);
	}
}

void fragment() {
	if (part < 0.5) {
		ALBEDO = mix(tint * 0.55, tint * 1.1 + 0.15, smoothstep(0.0, 0.45, on.y)) * flick;
		ALPHA = 1.0;
	} else if (part < 1.5) {
		float d = length(on);
		ALBEDO = mix(tint, vec3(1.0, 0.95, 0.75), smoothstep(0.35, 0.0, d));
		ALPHA = (smoothstep(0.16, 0.06, d) + 0.45 * pow(max(0.0, 1.0 - d), 2.0)) * flick;
	} else {
		float wave = 0.5 + 0.5 * sin(on.y * 16.0 + clock * 2.2 + tint.r * 20.0);
		ALBEDO = tint;
		ALPHA = (1.0 - abs(on.x)) * smoothstep(-1.0, 1.0, on.y) * smoothstep(0.25, 0.75, wave) * 0.42 * flick;
	}
}
