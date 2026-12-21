shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// A marsh pool (THE-241): the sky lying in still water, broken by slow ripples, a bright rim where it meets the mud and
// points of sun. A unit disc, scaled per pool. No depth or screen texture, so it is the same in both renderers.

uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform sampler2D sky : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.07, 0.20, 0.22);
uniform vec3 sheen : source_color = vec3(1.0, 0.93, 0.78);
uniform float reflect_amount = 0.8;

varying vec3 world;
varying vec2 disc;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	disc = VERTEX.xz;
}

void fragment() {
	vec2 p = world.xz;
	float a = texture(patches, p * 0.035 + vec2(TIME * 0.008, TIME * 0.005)).r;
	float b = texture(patches, p * 0.11 - vec2(TIME * 0.014, TIME * 0.01)).r;
	vec2 bend = (vec2(a, b) - 0.5) * 0.09;
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	vec3 up = vec3(eye.x, abs(eye.y), eye.z);
	vec2 sky_uv = vec2(atan(up.x, -up.z) / 6.2831 * 2.0 + 0.5, 1.0 - clamp(up.y * 1.1, 0.02, 0.98)) + bend + p * 0.004;
	vec3 mirror = texture(sky, sky_uv).rgb * sheen;
	float flat_look = pow(1.0 - clamp(-eye.y, 0.0, 1.0), 1.4);
	vec3 c = mix(deep, mirror, reflect_amount * (0.45 + 0.55 * flat_look));
	float band = smoothstep(0.56, 0.60, a * 0.55 + b * 0.45);
	c = mix(c, c * 1.18 + 0.03, band);
	float r = length(disc);
	c += vec3(0.35, 0.36, 0.3) * smoothstep(0.012, 0.0, abs(fract(r * 7.0 - TIME * 0.12 + a * 0.6) - 0.5) - 0.02) * smoothstep(0.55, 0.95, r) * 0.35;
	float glint = smoothstep(0.80, 0.86, texture(patches, p * 0.9 + TIME * 0.03).r * 0.6 + b * 0.5);
	ALBEDO = vec3(0.0);
	EMISSION = c + sheen * glint * 0.8;
	ROUGHNESS = 1.0;
}
