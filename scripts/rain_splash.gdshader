shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Where the drops land (RainShower): a little ring that opens and goes. INSTANCE_CUSTOM.x is when it landed, on `now`'s clock.

uniform float now = 0.0;
uniform float lasts = 0.5;

varying flat float age;

void vertex() {
	age = clamp((now - INSTANCE_CUSTOM.x) / lasts, 0.0, 1.0);
}

void fragment() {
	float at = mix(0.05, 0.42, sqrt(age));
	float ring = smoothstep(0.10, 0.0, abs(length(UV - 0.5) - at));
	ALBEDO = vec3(0.92, 0.96, 1.0);
	ALPHA = ring * (1.0 - age) * 0.9;
}
