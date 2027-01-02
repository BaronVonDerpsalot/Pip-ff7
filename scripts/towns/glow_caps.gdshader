shader_type spatial;
// A small toadstool that lights up when somebody goes by (GlowCaps), and passes it on to the next. UV.x: 0 the stem, 1 the cap, 2 its glow.
// INSTANCE_CUSTOM: its own pulse, how big it is.
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

const int RINGS = 8;
uniform vec4 rings[RINGS];          // x, z, seconds since he trod there, how strong
uniform float night = 0.0;
varying vec3 tint;
varying float lit;

void vertex() {
	tint = COLOR.rgb;
	vec2 here = MODEL_MATRIX[3].xz;
	float wave = 0.0;
	float push = 0.0;
	for (int i = 0; i < RINGS; i++) {
		float d = distance(rings[i].xy, here);
		float at = rings[i].z * 9.0;
		float w = (d - at) / 1.7;   // squared by hand: pow() of a number under 0 is nothing at all
		float fade = exp(-rings[i].z * 0.75) * rings[i].w;
		wave += fade * exp(-w * w) + fade * 0.8 * step(d, at) * exp(-(at - d) * 0.16);
		push += fade * exp(-2.0 * w * w) * smoothstep(7.0, 0.0, d);
	}
	lit = clamp(wave, 0.0, 1.4) * smoothstep(0.15, 0.7, night) + night * (0.34 + 0.10 * sin(TIME * 1.1 + INSTANCE_CUSTOM.x * 40.0));
	VERTEX.y *= 1.0 - 0.45 * clamp(push, 0.0, 1.0);
	VERTEX.xz *= 1.0 + 0.3 * clamp(push, 0.0, 1.0);
}

void fragment() {
	vec3 sun = normalize((VIEW_MATRIX * vec4(0.5, 0.8, 0.3, 0.0)).xyz);
	float shade = 0.72 + 0.28 * smoothstep(-0.1, 0.5, dot(NORMAL, sun));
	vec3 day = (UV.x < 0.5 ? vec3(0.93, 0.88, 0.76) : mix(tint, vec3(1.0, 0.95, 0.85), step(0.86, fract(UV.y * 5.0)) * 0.8)) * shade;
	vec3 dark = day * vec3(0.13, 0.17, 0.30);
	vec3 glow = mix(tint * 1.15, vec3(1.0), clamp(lit - 0.75, 0.0, 0.5)) * (UV.x < 0.5 ? 0.55 : 1.0);
	ALBEDO = mix(day, dark, night) + glow * lit;
}
