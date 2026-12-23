shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The rings a fish leaves (THE-316). INSTANCE_CUSTOM: x how old, 0 to 1; y how strong.

uniform vec3 shine : source_color = vec3(0.93, 0.98, 1.0);

varying flat vec2 life;

void vertex() {
	life = INSTANCE_CUSTOM.xy;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float out_to = 0.12 + 0.86 * (1.0 - (1.0 - life.x) * (1.0 - life.x));
	float wide = 0.035 + 0.03 * life.x;
	float seen = 0.0;
	for (int i = 0; i < 3; i++) {
		float at = out_to * (1.0 - 0.3 * float(i));
		seen += smoothstep(wide, wide * 0.35, abs(r - at)) * (1.0 - 0.28 * float(i));
	}
	ALBEDO = shine;
	ALPHA = clamp(seen, 0.0, 1.0) * (1.0 - life.x) * life.y * smoothstep(1.0, 0.94, r);
}
