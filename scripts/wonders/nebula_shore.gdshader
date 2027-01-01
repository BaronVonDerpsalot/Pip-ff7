shader_type spatial;
render_mode unshaded;
// Plain wet rock round the test pool. Only the light the pool throws on it matters. UV.x is metres out from the shore (below 0 under the water).
#include "res://scripts/wonders/nebula_paint.gdshaderinc"
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_way = vec3(-0.5, 0.55, 0.6);
instance uniform float out_by = 0.0;    // for the boulders: metres from the shore, as they have no UV of ours
varying vec3 world;
varying float dry;
varying vec3 up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dry = out_by > 0.0 ? out_by : UV.x;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 a = texture(clouds, world.xz * 0.13).rg;
	vec2 b = texture(clouds, world.zx * 0.61).rg;
	float grain = a.r * 0.65 + b.g * 0.35;
	vec3 n = normalize(up + vec3(b.r - 0.5, 0.0, a.g - 0.5) * 0.7);
	float damp = smoothstep(0.9, 0.0, dry + (a.g - 0.5) * 0.8);
	float sun = max(dot(n, normalize(sun_way)), 0.0);
	vec3 rock = mix(vec3(0.20, 0.17, 0.13), vec3(0.52, 0.47, 0.36), smoothstep(0.3, 0.7, grain));
	rock = mix(rock, vec3(0.16, 0.22, 0.07), smoothstep(0.50, 0.66, a.g) * smoothstep(0.7, 2.5, dry) * 0.8);
	vec3 day = rock * (0.50 + 0.62 * sun) * mix(1.0, 0.45, damp);
	vec3 dark = rock * vec3(0.026, 0.036, 0.070) * (0.7 + 0.6 * n.y * grain);
	float hue = dot(world.xz, vec2(0.062, 0.035)) + TIME * 0.008 + (a.r - 0.5) * 0.3;
	vec3 see = normalize(world - CAMERA_POSITION_WORLD);
	float gleam = pow(1.0 - clamp(dot(n, -see), 0.0, 1.0), 3.0);
	dark += rainbow(hue) * exp(-max(dry, 0.0) * 1.15) * (0.10 + 0.25 * grain * grain + gleam * 0.5 * damp) * 0.55;
	ALBEDO = shown(mix(day, dark, night), OUTPUT_IS_SRGB);
}
