// The hazy morning over Tidesend (THE-354), shared by the sky and by the water that mirrors it. `sky_paint` is ground_paint_base.png.
#include "res://scripts/towns/tidesend_stars.gdshaderinc"
uniform sampler2D sky_paint : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.93, 0.89, 0.77);
uniform vec3 sky_low : source_color = vec3(0.80, 0.86, 0.80);
uniform vec3 sky_high : source_color = vec3(0.47, 0.67, 0.73);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.965, 0.88);
uniform vec3 cloud_shade : source_color = vec3(0.79, 0.80, 0.80);
uniform vec3 sun_way = vec3(-0.5, 0.55, 0.6);

vec3 morning(vec3 dir, float time) {
	float y = max(dir.y, 0.0);
	vec3 c = mix(haze, sky_low, smoothstep(0.0, 0.16, y));
	c = mix(c, sky_high, smoothstep(0.10, 0.62, y));
	vec2 at = dir.xz / (y + 0.22) * 0.105 + vec2(time * 0.0006, 0.0);
	float body = textureLod(sky_paint, at, 0.0).r * 0.72 + textureLod(sky_paint, at * 2.7 + 0.3, 0.0).r * 0.28;
	float under = textureLod(sky_paint, at + normalize(dir.xz + 0.001) * 0.018, 0.0).r * 0.72 + textureLod(sky_paint, at * 2.7 + 0.32, 0.0).r * 0.28;
	float cloud = smoothstep(0.54, 0.62, body) * smoothstep(0.03, 0.2, y) * (1.0 - 0.6 * stars);
	vec3 puff = mix(cloud_lit, cloud_shade, smoothstep(0.0, 0.14, under - body + 0.05) * 0.8);
	c = mix(c, puff, cloud * 0.85);
	float sun = max(dot(dir, normalize(sun_way)), 0.0);
	c += (vec3(0.30, 0.21, 0.08) * pow(sun, 6.0) + vec3(0.35, 0.28, 0.15) * pow(sun, 60.0)) * (1.0 - stars);   // no gold where a sun has set
	return c;
}
