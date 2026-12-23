// The 3D districts' light: the sun in flat bands, lamps as soft pools. The shader that includes it declares `band_mid`,
// `band_lit` and `lamp_gain`.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float s = ATTENUATION;
	if (!LIGHT_IS_DIRECTIONAL) {
		// Lamps and other point lights: a soft pool that fades out with distance, not the sun's hard bands, which
		// turned every lamp into a flat, over-bright disc (THE-209). lamp_gain sets how bright the pool's middle is.
		// (No early return: Compatibility inlines light() into its light loop, so a return drops the other lights.)
		float face = smoothstep(-0.15, 0.45, ndl);
		DIFFUSE_LIGHT += LIGHT_COLOR * s * s * face * 0.318 * lamp_gain;
	} else {
		float lit = smoothstep(band_lit - 0.02, band_lit + 0.02, ndl * s);
		float mid = smoothstep(band_mid - 0.02, band_mid + 0.02, ndl * s);
		// the shade band takes a cool tint through the ambient; the mid band is half lit, the lit band full
		float k = mid * 0.55 + lit * 0.45;
		// Godot's light colour carries the energy times PI, so divide it back out: a lit band shows the albedo as painted.
		DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.318;
	}
}
