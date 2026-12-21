shader_type sky;
// The Prologue's sky (THE-241): the painted clouds, mirrored so they meet all the way round, washed towards a horizon
// colour that the distance fog shares, with a soft sun.

uniform sampler2D clouds : source_color, repeat_enable, filter_linear;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 horizon : source_color = vec3(0.95, 0.88, 0.74);
uniform float haze = 0.35;
uniform vec3 sun_dir = vec3(0.4, 0.35, -0.8);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.9, 0.7);

void sky() {
	float up = EYEDIR.y;
	float turn = atan(EYEDIR.x, -EYEDIR.z) / TAU * 2.0 + TIME * 0.0012;
	float u = abs(fract(turn * 0.5) * 2.0 - 1.0);
	vec3 c = texture(clouds, vec2(u, 1.0 - clamp(up * 1.25, 0.01, 0.99))).rgb * tint;
	c = mix(horizon, c, smoothstep(-0.02, haze, up));
	float near = max(dot(normalize(EYEDIR), normalize(sun_dir)), 0.0);
	c += sun_colour * (pow(near, 12.0) * 0.35 + pow(near, 180.0) * 0.9);
	COLOR = c;
}
