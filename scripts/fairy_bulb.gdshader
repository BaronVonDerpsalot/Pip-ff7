shader_type spatial;
// Fairy light bulbs (scripts/fairy_lights.gd): unshaded, brighter than white so glow blooms them, and each colour
// swells in turn (the chase). INSTANCE_CUSTOM.r is the bulb's colour index; level() matches FairyLights.level().
render_mode unshaded, cull_back, shadows_disabled;

uniform float t = 0.0;
uniform float chase = 0.8;
uniform float period = 6.0;
uniform float brightness = 3.0;
varying vec3 bulb;

void vertex() {
	float ph = 6.2831853 * (t / period - INSTANCE_CUSTOM.r / 5.0);
	float level = 1.0 - chase + chase * pow(0.5 + 0.5 * cos(ph), 3.0);
	bulb = COLOR.rgb * (0.35 + level * brightness);
}

void fragment() {
	// a hot white-ish centre where the bulb faces the camera
	float facing = clamp(dot(normalize(NORMAL), vec3(0.0, 0.0, 1.0)), 0.0, 1.0);
	ALBEDO = mix(bulb, bulb + vec3(0.6), facing * facing * 0.5);
}
