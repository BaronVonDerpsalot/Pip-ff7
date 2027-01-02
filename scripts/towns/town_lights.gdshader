shader_type spatial;
// The glow of a lamp, or the pool of light under it (TownLights). INSTANCE_CUSTOM: when it comes on, its own flicker, how big it is, and 1 if
// there is a bulb to see (2: it is inside something a metre thick).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float night = 0.0;
uniform float flat_ = 0.0;
varying float on;
varying vec3 tint;
varying float bulb;

void vertex() {
	tint = COLOR.rgb;
	bulb = INSTANCE_CUSTOM.w;
	on = smoothstep(INSTANCE_CUSTOM.x * 0.45, INSTANCE_CUSTOM.x * 0.45 + 0.06, night);
	on *= 1.0 + 0.5 * (smoothstep(0.0, 0.03, night - INSTANCE_CUSTOM.x * 0.45) - smoothstep(0.03, 0.12, night - INSTANCE_CUSTOM.x * 0.45));   // a flare as it catches
	on *= 0.90 + 0.10 * sin(TIME * (2.0 + 3.0 * INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.y * 40.0);
	if (flat_ < 0.5) {
		vec3 mid = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float far = smoothstep(20.0, 120.0, -mid.z);              // from far off a lamp is a star, not a fog
		mid += normalize(-mid) * max(0.5, bulb * 0.5);
		POSITION = PROJECTION_MATRIX * vec4(mid + vec3(VERTEX.xy * INSTANCE_CUSTOM.z * (1.0 + 0.35 * far), 0.0), 1.0);
	}
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float soft = pow(max(1.0 - d, 0.0), 2.4);
	float core = flat_ > 0.5 ? 0.0 : smoothstep(0.16, 0.05, d) * 0.9 * min(bulb, 1.0);
	ALBEDO = (tint * soft * (flat_ > 0.5 ? 0.55 : 0.62) + (tint * 0.5 + 0.5) * core) * on;
}
