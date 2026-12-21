shader_type spatial;
render_mode specular_disabled;
// The Prologue's land (THE-241): Wickwater's painted grass and dirt tiles, tinted in big soft patches, a worn path with
// a ragged edge, wet mud round the pools and dark forest on the mountains.
// Vertex colour: r how much path, g how close to a pool.

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform vec3 grass_low : source_color = vec3(0.55, 0.74, 0.44);
uniform vec3 grass_high : source_color = vec3(0.92, 0.98, 0.62);
uniform vec3 path_tint : source_color = vec3(0.86, 0.78, 0.66);
uniform vec3 mud : source_color = vec3(0.24, 0.20, 0.13);
uniform vec3 hill_low : source_color = vec3(0.20, 0.36, 0.18);
uniform vec3 hill_high : source_color = vec3(0.26, 0.42, 0.34);
uniform float hill_top = 46.0;

varying vec3 world;
varying vec2 info;
varying vec3 slope;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	info = COLOR.rg;
	slope = abs(NORMAL);
}

void fragment() {
	float wide = texture(patches, world.xz * 0.011).r;
	float mid = texture(patches, world.xz * 0.06 + 0.37).r;
	float fine = texture(patches, world.xz * 0.23 + 0.71).r;
	vec3 g = texture(grass, world.xz * 0.16).rgb;
	// The tile again, bigger and turned, so its repeats don't line up from far away.
	g = mix(g, texture(grass, world.zx * 0.043 + 0.3).rgb, 0.45);
	g *= mix(grass_low, grass_high, smoothstep(0.3, 0.7, wide * 0.6 + mid * 0.4));
	vec3 d = texture(dirt, world.xz * 0.2).rgb * path_tint;
	float edge = (fine - 0.5) * 0.7 + (mid - 0.5) * 0.5;
	float path = smoothstep(0.42, 0.58, info.r + edge);
	vec3 c = mix(g, d, path);
	// A darker lip of turf where the path cuts in.
	c *= 1.0 - 0.28 * smoothstep(0.30, 0.42, info.r + edge) * (1.0 - path);
	c = mix(c, mud, smoothstep(0.35, 0.75, info.g + edge * 0.6) * 0.85);
	vec3 h = mix(hill_low, hill_high, clamp(world.y / hill_top + (mid - 0.5) * 0.4, 0.0, 1.0));
	// On a steep side the pattern is laid from the front, or it would smear down the hill.
	vec3 w = pow(slope, vec3(3.0));
	w /= w.x + w.y + w.z;
	float leaf = texture(patches, world.zy * 0.12).r * w.x + texture(patches, world.xz * 0.12).r * w.y + texture(patches, world.xy * 0.12).r * w.z;
	h *= 0.7 + 0.6 * smoothstep(0.35, 0.65, leaf);
	float hill = smoothstep(1.5, 8.0, world.y);
	ALBEDO = mix(c, h, hill);
	// The hills take the light as their trees do, or the ones with the sun behind them go flat and brown.
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, hill * 0.8));
	ROUGHNESS = 1.0;
}
