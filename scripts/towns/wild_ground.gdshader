shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The ground between Tidesend's districts (THE-486): tidesend_ground.gdshader's painting, without its tracks, beaches and gravel, in the colours of whoever's
// country it is (WildCountry.picture, looked up at the corners). Far drifts of flowers are only specks of colour here, the near ones are real (WildGrowth).
// Clouds go over it, and the wind. UV.x is metres inside the nearest road.

uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform sampler2D country : source_color, filter_linear, repeat_disable;
uniform vec2 wide = vec2(1840.0, 1640.0);   // metres the picture covers
uniform vec4 holes[10];              // from x, z to x, z, in its own metres: where a district really stands
uniform vec2 home = vec2(0.0);
uniform float level = 0.0;
uniform float high_tide = 0.75;
uniform vec3 mud : source_color = vec3(0.34, 0.27, 0.21);
uniform vec3 mud_pale : source_color = vec3(0.50, 0.42, 0.32);
uniform vec3 weed : source_color = vec3(0.27, 0.31, 0.15);
uniform vec3 crust : source_color = vec3(0.80, 0.72, 0.55);
uniform vec3 shine : source_color = vec3(0.86, 0.86, 0.76);
uniform vec3 stone_deep : source_color = vec3(0.50, 0.46, 0.43);
uniform vec3 stone_pale : source_color = vec3(0.74, 0.70, 0.62);
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;
uniform float stars = 0.0;

varying vec3 world;
varying vec2 own;
varying float up;
varying vec4 grass_deep;
varying vec3 grass_pale;
varying vec3 grass_dry;
varying vec3 lane_deep;
varying vec3 lane_pale;
varying vec4 bloom;

vec4 strip(vec2 at, float which) {
	float half_ = 0.5 * 6.0 / float(textureSize(country, 0).y);
	return textureLod(country, vec2(at.x, (which + clamp(at.y, half_, 1.0 - half_)) / 6.0), 0.0);
}

void vertex() {
	own = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(home.x, 0.0, home.y);
	up = abs(NORMAL.y);
	vec2 at = own / wide;
	grass_deep = strip(at, 0.0);
	grass_pale = strip(at, 1.0).rgb;
	grass_dry = strip(at, 2.0).rgb;
	lane_deep = strip(at, 3.0).rgb;
	lane_pale = strip(at, 4.0).rgb;
	bloom = strip(at, 5.0);
}

void fragment() {
	for (int i = 0; i < 10; i++) {
		if (own.x > holes[i].x && own.y > holes[i].y && own.x < holes[i].z && own.y < holes[i].w) {
			discard;
		}
	}
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float off = length(VERTEX);
	float blot = texture(paint, world.xz * 0.019).r;
	vec3 near = texture(paint, world.xz * 0.12).rgb;
	float speck = texture(paint, world.xz * 0.31).b;
	float brush = near.g;
	float mix_up = blot * 0.65 + brush * 0.35;
	float open = grass_deep.a;       // 0 at a district's edge, where this must match its own ground

	vec3 grass = mix(grass_deep.rgb, grass_pale, smoothstep(0.30, 0.52, mix_up));
	grass = mix(grass, grass_dry, smoothstep(0.62, 0.78, mix_up) * 0.75);
	float broad = texture(paint, world.xz * 0.0045 + 0.37).r;                       // whole fields of it greener or paler, for a long view
	grass = mix(grass, mix(grass_deep.rgb, grass_dry, smoothstep(0.42, 0.6, broad)), 0.30 * open);
	float thick = bloom.a * smoothstep(0.30, 0.55, blot + bloom.a * 0.25);
	float dots = smoothstep(0.56, 0.66, texture(paint, world.xz * 0.47).b);
	grass = mix(grass, bloom.rgb, thick * mix(dots * 0.75, 0.34 + 0.25 * brush, smoothstep(14.0, 60.0, off)));

	float in_lane = UV.x - 0.3 + (brush - 0.5) * 1.3 + (blot - 0.5) * 0.8;
	vec3 lane = mix(lane_deep, lane_pale, smoothstep(0.32, 0.6, mix_up) * 0.75 + 0.25 * smoothstep(0.6, 2.2, UV.x));
	lane = mix(lane, crust * 1.12, step(0.86, speck) * 0.5);
	lane = mix(lane, lane_deep * 0.82, step(speck, 0.06) * 0.6);
	vec3 c = mix(grass, grass_deep.rgb * 0.80, smoothstep(-0.45, 0.0, in_lane));
	c = mix(c, lane, smoothstep(0.0, 0.12, in_lane));

	// too steep for anything to hold on: stone, in beds
	float bed = abs(fract(world.y * 0.34 + blot * 1.3) - 0.5);
	vec3 stone = mix(stone_deep, stone_pale, smoothstep(0.3, 0.7, mix_up)) * (1.0 - 0.22 * smoothstep(0.36, 0.45, bed));
	c = mix(c, stone, smoothstep(0.86, 0.74, up + (brush - 0.5) * 0.14));

	float h = world.y + (brush - 0.5) * 0.16;
	vec3 bank = mix(mud, mud_pale, smoothstep(0.35, 0.65, mix_up));
	bank = mix(bank, crust, smoothstep(0.55, 0.75, broad + (brush - 0.5) * 0.3) * 0.55);          // bars of sand
	bank = mix(bank, crust, smoothstep(high_tide + 0.06, high_tide + 0.12, h) * (1.0 - smoothstep(high_tide + 0.17, high_tide + 0.22, h)) * 0.75);
	bank = mix(bank, weed, smoothstep(high_tide - 0.42, high_tide - 0.25, h) * (1.0 - smoothstep(high_tide - 0.02, high_tide + 0.04, h)) * 0.8 * smoothstep(0.35, 0.6, blot));
	float line = abs(fract(h * 3.3 + blot) - 0.5);
	bank *= 1.0 - 0.13 * smoothstep(0.40, 0.48, line);
	float ripple = sin((world.z + (brush - 0.5) * 1.6 + sin(world.x * 0.21) * 1.4) * 4.1);       // and what the last tide combed into them
	bank *= 1.0 - 0.10 * smoothstep(0.3, 0.8, ripple) * (1.0 - smoothstep(18.0, 45.0, off));
	float wet = 1.0 - smoothstep(level + 0.05, level + 0.22, h);
	bank *= 1.0 - 0.25 * wet;
	float grazing = pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 3.0);
	bank = mix(bank, shine, (0.10 + grazing * 0.55) * smoothstep(0.50, 0.60, blot) * (1.0 - smoothstep(0.1, 0.5, h)) * (1.0 - 0.8 * stars));
	bank = mix(bank, lane * 0.92, smoothstep(0.0, 0.12, in_lane) * 0.55);
	c = mix(bank, c, smoothstep(high_tide + 0.30, high_tide + 0.42, h));

	// clouds go over, and the wind
	float cloud = texture(paint, (world.xz + vec2(3.1, 1.2) * TIME) * 0.0031).r;
	c *= 1.0 - 0.24 * smoothstep(0.50, 0.60, cloud) * open * (1.0 - stars);
	float gust = texture(paint, (world.xz - vec2(5.5, 1.9) * TIME) * vec2(0.011, 0.017)).r;
	c *= 1.0 + 0.16 * smoothstep(0.55, 0.68, gust) * open * step(high_tide + 0.4, h) * (1.0 - smoothstep(-0.3, 0.0, in_lane));

	ALBEDO = c * mix(0.72, 1.0, smoothstep(0.35, 0.8, up));
	ROUGHNESS = 1.0;
	if (up > 0.6) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.55));
	}
}

#include "res://scripts/toon_light.gdshaderinc"
