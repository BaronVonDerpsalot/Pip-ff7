shader_type spatial;
// What is in the air between the districts (WildAir): petals and seeds by day, little lights after dark, and the seeds a dandelion clock lets go.
// Each instance: COLOR.r which of the two colours, .g 1 a seed from a clock, .b when it was let go (-1: never); INSTANCE_CUSTOM four throws of the dice.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;
uniform vec3 him = vec3(0.0, -500.0, 0.0);
uniform vec3 one : source_color = vec3(1.0);
uniform vec3 two : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(0.8, 1.0, 0.4);
uniform float seedy = 1.0;      // 1: dandelion down, 0: petals
uniform float thick = 1.0;      // how much of it there is
const vec3 ROOM = vec3(38.0, 6.5, 38.0);

varying vec3 tint;
varying flat float down;
varying float light;
varying float there;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec3 at;
	float size;
	light = 0.0;
	if (COLOR.g > 0.5) {        // from a clock, up and away on the wind
		float age = clock - COLOR.b * 1000.0;
		float go = clamp((age - dice.x * 0.5) / (5.0 + 4.0 * dice.y), 0.0, 1.0);
		vec3 out_ = normalize(vec3(dice.x - 0.5, dice.y - 0.25, dice.z - 0.5) + 0.001);
		at = MODEL_MATRIX[3].xyz + out_ * (0.35 + 1.6 * (1.0 - exp(-age * 1.4)));
		at += vec3(1.0, 0.0, 0.36) * go * go * 15.0 + vec3(sin(age * 1.3 + dice.w * 6.3), 0.0, cos(age * 1.1 + dice.z * 6.3)) * 0.5 * go;
		at.y += go * (2.0 + 4.5 * dice.w);
		there = COLOR.b < 0.0 || age < 0.0 || go >= 1.0 ? 0.0 : smoothstep(0.0, 0.05, age) * smoothstep(1.0, 0.7, go);
		size = 0.30;
		down = 1.0;
		tint = mix(vec3(0.99, 0.98, 0.93), glow, night * 0.35);
	} else {
		float pace = mix(0.8, 1.5, dice.w);
		vec3 wind = mix(vec3(1.25, -0.34, 0.45), vec3(0.95, 0.03, 0.34), seedy) * pace * (1.0 - 0.85 * night);
		at = dice.xyz * ROOM + wind * clock;
		at.xz += vec2(sin(clock * 0.9 * pace + dice.x * 40.0), cos(clock * 0.7 * pace + dice.y * 40.0)) * (0.5 + 1.3 * night);
		vec3 mid = MODEL_MATRIX[3].xyz + him + vec3(0.0, 2.6, 0.0);
		at = mod(at - mid, ROOM) - ROOM * 0.5;
		float edge = smoothstep(19.0, 14.0, max(abs(at.x), abs(at.z))) * smoothstep(3.25, 2.4, abs(at.y));
		at += mid;
		there = edge * step(dice.w * 0.999, thick * mix(1.0, 0.8, night));
		down = seedy;
		size = mix(0.25, 0.32, seedy) * mix(0.8, 1.3, dice.y);
		tint = COLOR.r < 0.5 ? one : two;
		float blink = smoothstep(0.1, 0.9, sin(clock * (0.7 + dice.x) + dice.z * 50.0) * 0.5 + 0.5);
		light = night * blink;
		there *= mix(1.0, blink, night);
		tint = mix(tint, mix(glow, COLOR.r < 0.5 ? one : two, 0.35), night);
		size = mix(size, 0.55, night);
	}
	vec2 v = VERTEX.xy * 2.0;
	if (down < 0.5 && night < 0.5) {     // a petal turns over as it falls
		float spin = clock * (1.0 + 2.0 * dice.y) + dice.x * 30.0;
		v.y *= 0.55 + 0.45 * sin(spin * 1.7);
		v = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * v;
	}
	vec3 eye = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	there *= smoothstep(1.2, 3.0, -eye.z);
	POSITION = PROJECTION_MATRIX * vec4(eye + vec3(v * 0.5 * size * step(0.001, there), 0.0), 1.0);
}

void fragment() {
	vec2 on = UV * 2.0 - 1.0;
	float d = length(on);
	float a;
	if (light > 0.0 && night > 0.3) {
		ALBEDO = mix(tint, vec3(1.0, 1.0, 0.86), smoothstep(0.3, 0.0, d));
		a = smoothstep(0.24, 0.10, d) + 0.5 * pow(max(0.0, 1.0 - d), 2.0);
	} else if (down > 0.5) {             // down: a few fine hairs, and the seed under them
		float ray = abs(fract(atan(on.y, on.x) / 6.28318 * 9.0) - 0.5) * 2.0;
		ALBEDO = tint;
		a = smoothstep(0.62, 0.95, ray) * smoothstep(1.0, 0.75, d) * step(-0.2, on.y) + smoothstep(0.24, 0.12, length(on * vec2(1.6, 1.0) + vec2(0.0, 0.25)));
	} else {                             // a petal
		ALBEDO = tint * (1.0 - 0.18 * smoothstep(-0.4, 0.8, on.y));
		a = smoothstep(1.0, 0.86, length(on * vec2(1.5, 1.0)));
	}
	ALPHA = clamp(a, 0.0, 1.0) * there;
}
