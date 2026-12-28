shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Lily pads and their flowers, a whole town's in a few draws (THE-354). They lie on the water, or on the mud when it has gone.
// INSTANCE_CUSTOM: x the height of the bed there, y a seed. COLOR is the instance's own colour.
uniform float level = 0.0;
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;
uniform float through = 0.0;         // the sun through them (TownEffects)
uniform vec3 sun_now = vec3(1.0);
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);
varying float rim;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bob = 0.012 * sin(TIME * 0.8 + INSTANCE_CUSTOM.y * 40.0);
	w.y += max(level + 0.025 + bob, INSTANCE_CUSTOM.x + 0.03);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	rim = UV.x;
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(1.12, 0.78, smoothstep(0.55, 1.0, rim));
	vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	EMISSION = COLOR.rgb * vec3(1.15, 1.1, 0.55) * sun_now * through * smoothstep(0.0, 0.75, dot(look, sun_way)) * mix(0.55, 1.0, rim);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

#include "res://scripts/toon_light.gdshaderinc"
