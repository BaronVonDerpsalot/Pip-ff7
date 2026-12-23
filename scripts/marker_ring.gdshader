shader_type spatial;
// The ring on the ground round a door, a quest spot or a minigame host (District3D.marker_ring): chalk by day and a glow by
// night, drawn a little by hand, where there used to be a flat coloured disc.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 colour : source_color = vec4(1.0);
uniform float strength = 0.75;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float wobble = 0.012 * sin(a * 3.0 + 1.0) + 0.009 * sin(a * 7.0 + 2.0);
	float soft = fwidth(r) + 0.02;
	float d = abs(r - 0.84 - wobble);
	float line = 1.0 - smoothstep(0.03, 0.03 + soft, d);
	// chalk skips on stone
	line *= 0.72 + 0.28 * sin(a * 23.0 + 3.0 * sin(a * 5.0));
	float breathe = 0.85 + 0.15 * sin(TIME * 2.2);
	float glow = exp(-d * 9.0) * 0.32 * breathe + smoothstep(0.84, 0.0, r) * 0.08;
	ALBEDO = mix(colour.rgb, vec3(1.0), line * 0.35);
	ALPHA = clamp((line * 0.8 + glow) * strength, 0.0, 1.0) * smoothstep(1.0, 0.95, r);
}
