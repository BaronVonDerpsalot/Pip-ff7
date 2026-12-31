shader_type sky;
// Tidesend's morning sky, with the far cypress swamp in two bands along the horizon, nearly lost in the haze.
#include "res://scripts/towns/tidesend_sky.gdshaderinc"
uniform vec3 swamp_near : source_color = vec3(0.66, 0.70, 0.57);
uniform vec3 swamp_far : source_color = vec3(0.80, 0.81, 0.69);

float treetops(float a, float n, float tall) {
	float t = textureLod(sky_paint, vec2(a * n, 0.13 * n), 0.0).r * 0.6 + textureLod(sky_paint, vec2(a * n * 5.0, 0.7), 0.0).g * 0.4;
	return tall * (0.35 + t);
}

void sky() {
	float pixel = max(length(fwidth(EYEDIR)), 0.0004);
	vec3 c = morning(EYEDIR, TIME);
	if (stars > 0.0 && !AT_CUBEMAP_PASS) {
		c = night_sky(c, EYEDIR, pixel, TIME);
	}
	float a = atan(EYEDIR.x, EYEDIR.z) / 6.2831853 + 0.5;
	c = mix(c, swamp_far, 1.0 - smoothstep(-0.003, 0.003, EYEDIR.y - treetops(a, 5.0, 0.058)));
	c = mix(c, swamp_near, 1.0 - smoothstep(-0.003, 0.003, EYEDIR.y - treetops(a, 9.0, 0.032)));
	c = mix(c, haze, (1.0 - smoothstep(-0.01, 0.035, EYEDIR.y)) * 0.75);
	COLOR = c;
}
