shader_type spatial;
// The bubble of gas round Pip in a fight (BattleStage.bubble): clear in the middle, a wobbling rim in soap colours.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

void vertex() {
	VERTEX *= 1.0 + 0.02 * sin(TIME * 3.0 + VERTEX.y * 5.0) + 0.015 * sin(TIME * 4.3 + VERTEX.x * 6.0);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 soap = 0.5 + 0.5 * cos(6.28 * (rim * 1.4 + UV.y + TIME * 0.12 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(0.55, 0.85, 1.0), soap, 0.35);
	ALPHA = clamp(0.07 + rim * 0.85, 0.0, 0.9);
}
