shader_type spatial;
// What grows on a sea floor (SeaGarden): anemones that shut as he goes by, and kelp that still leans with a current nobody else can feel.
// INSTANCE_CUSTOM: its own beat, which it is (0 anemone, 1 kelp). UV.x: 0 the foot to 1 the tip; UV.y: 0 a stalk, 1 an arm or a leaf.
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform float clock = 0.0;
uniform float night = 0.0;
uniform vec3 pip;
varying vec3 tint;
varying float lit;
varying flat float kind;

void vertex() {
	kind = INSTANCE_CUSTOM.y;
	tint = COLOR.rgb;
	float beat = INSTANCE_CUSTOM.x * 6.28318;
	vec3 here = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind < 0.5) {
		float shut = smoothstep(4.2, 1.6, distance(here.xz, pip.xz));
		vec3 off = w - here;
		float reach = UV.y * UV.x;
		off.xz *= 1.0 - shut * 0.82 * UV.y;
		off.y *= 1.0 - shut * 0.35;
		off += vec3(sin(clock * 1.5 + beat + off.x * 5.0), 0.0, cos(clock * 1.2 + beat + off.z * 5.0)) * 0.10 * reach * (1.0 - shut);
		w = here + off;
		lit = (1.0 - shut * 0.85) * (0.35 + 0.65 * UV.x) * (0.75 + 0.25 * sin(clock * 1.3 + beat));
	} else {
		float up = UV.x;
		float sway = up * up;
		w.x += (sin(clock * 0.55 + here.x * 0.10 + up * 2.2) * 1.5 + 0.35 * sin(clock * 1.4 + beat + up * 5.0)) * sway;
		w.z += (cos(clock * 0.43 + here.z * 0.12 + up * 1.8) * 1.1 + 0.25 * sin(clock * 1.1 + beat + up * 4.0)) * sway;
		lit = 0.30 * smoothstep(0.55, 1.0, up) * (0.6 + 0.4 * sin(clock * 0.8 + beat));
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec3 day;
	if (kind < 0.5) {
		day = UV.y < 0.5 ? tint * 0.62 : mix(tint * 0.85, mix(tint, vec3(1.0, 0.98, 0.9), 0.75), smoothstep(0.55, 0.62, UV.x));
	} else {
		day = mix(tint * 0.55, tint, smoothstep(0.0, 0.8, UV.x)) * (FRONT_FACING ? 1.0 : 1.25);
	}
	ALBEDO = mix(day, day * vec3(0.12, 0.18, 0.32) + tint * lit * 1.1, night);
}
