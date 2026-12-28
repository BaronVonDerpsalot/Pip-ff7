shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Tidesend's bare ground and its lanes (THE-354): olive grass, lanes of trodden shell and sand with a ragged edge, banks that go from grass to
// weed to mud, and the marks the tide leaves. UV.x is metres inside the nearest lane (negative off it), so the lane and the grass beside it
// are one painting, on the ground and on the lane's own strip alike. `paint` is tools/plank_kit/ground_paint.py's.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec2 home = vec2(0.0);       // where the town's own corner is: the paint goes with the town when it is moved (tidesend.gd)
uniform float level = 0.0;           // where the water is now
uniform float high_tide = 0.75;
uniform vec3 grass_deep : source_color = vec3(0.32, 0.39, 0.25);
uniform vec3 grass_pale : source_color = vec3(0.50, 0.55, 0.34);
uniform vec3 grass_dry : source_color = vec3(0.63, 0.61, 0.39);
uniform vec3 lane_deep : source_color = vec3(0.56, 0.47, 0.36);
uniform vec3 lane_pale : source_color = vec3(0.75, 0.67, 0.53);
uniform vec3 mud : source_color = vec3(0.31, 0.24, 0.18);
uniform vec3 mud_pale : source_color = vec3(0.43, 0.35, 0.26);
uniform vec3 weed : source_color = vec3(0.27, 0.31, 0.15);
uniform vec3 crust : source_color = vec3(0.77, 0.70, 0.53);
uniform vec3 shine : source_color = vec3(0.86, 0.86, 0.76);
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;

varying vec3 world;
varying float up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(home.x, 0.0, home.y);
	up = abs(NORMAL.y);
}

void fragment() {
	float blot = texture(paint, world.xz * 0.019).r;
	vec3 near = texture(paint, world.xz * 0.12).rgb;
	float speck = texture(paint, world.xz * 0.31).b;
	float brush = near.g;
	float mix_up = blot * 0.65 + brush * 0.35;

	vec3 grass = mix(grass_deep, grass_pale, smoothstep(0.30, 0.52, mix_up));
	grass = mix(grass, grass_dry, smoothstep(0.62, 0.78, mix_up) * 0.75);

	float in_lane = UV.x - 0.3 + (brush - 0.5) * 1.3 + (blot - 0.5) * 0.8;
	vec3 lane = mix(lane_deep, lane_pale, smoothstep(0.32, 0.6, mix_up) * 0.75 + 0.25 * smoothstep(0.6, 2.2, UV.x));
	lane = mix(lane, crust * 1.12, step(0.86, speck) * 0.7);            // bits of shell
	lane = mix(lane, lane_deep * 0.82, step(speck, 0.06) * 0.6);
	vec3 c = mix(grass, grass_deep * 0.80, smoothstep(-0.45, 0.0, in_lane));   // the turf's dark lip
	c = mix(c, lane, smoothstep(0.0, 0.12, in_lane));

	float h = world.y + (brush - 0.5) * 0.16;
	vec3 bank = mix(mud, mud_pale, smoothstep(0.35, 0.65, mix_up));
	bank = mix(bank, crust, smoothstep(high_tide + 0.06, high_tide + 0.12, h) * (1.0 - smoothstep(high_tide + 0.17, high_tide + 0.22, h)) * 0.75);
	bank = mix(bank, weed, smoothstep(high_tide - 0.42, high_tide - 0.25, h) * (1.0 - smoothstep(high_tide - 0.02, high_tide + 0.04, h)) * 0.8);
	float line = abs(fract(h * 3.3 + blot) - 0.5);                      // older tides, fainter, all the way down
	bank *= 1.0 - 0.13 * smoothstep(0.40, 0.48, line);
	float wet = 1.0 - smoothstep(level + 0.05, level + 0.22, h);
	bank *= 1.0 - 0.25 * wet;
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float grazing = pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 3.0);
	bank = mix(bank, shine, grazing * 0.45 * smoothstep(0.45, 0.7, blot) * (1.0 - smoothstep(0.1, 0.5, h)));   // pools left on the mud
	c = mix(bank, c, smoothstep(high_tide + 0.30, high_tide + 0.42, h));

	ALBEDO = c * mix(0.72, 1.0, smoothstep(0.35, 0.8, up));
	ROUGHNESS = 1.0;
	if (up > 0.6) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));   // gentle slopes stay in one band of light
	}
}

#include "res://scripts/toon_light.gdshaderinc"
