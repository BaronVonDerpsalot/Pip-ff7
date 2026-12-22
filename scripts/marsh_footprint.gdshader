shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// One of Pip's footprints pressed into the marsh path (MarshView3D): a pad and three toes sunk in wet mud, with a lip of
// pushed-up earth, and marsh water that seeps in and lies there rippling with the sky in it. Drawn from the shape itself,
// flat on the ground, so it always has the scene's own perspective and light.

uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sky : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 path_tint : source_color = vec3(0.86, 0.78, 0.66);
uniform vec3 mud : source_color = vec3(0.26, 0.15, 0.07);
uniform vec3 water : source_color = vec3(0.13, 0.27, 0.31);
uniform float seep = 0.0;   // 0 just pressed, 1 the water has come in

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float oval(vec2 p, vec2 at, vec2 r, float turn) {
	p -= at;
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float join(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// Below 0 inside the print, in shares of its length. Toes point to -y.
float print(vec2 p) {
	float pad = join(oval(p, vec2(0.0, 0.10), vec2(0.17, 0.17), 0.0), oval(p, vec2(0.01, 0.24), vec2(0.115, 0.12), 0.0), 0.08);
	float toes = min(oval(p, vec2(-0.165, -0.14), vec2(0.056, 0.076), -0.35),
			min(oval(p, vec2(0.0, -0.20), vec2(0.062, 0.084), 0.0), oval(p, vec2(0.165, -0.14), vec2(0.056, 0.076), 0.35)));
	return min(pad, toes) + (noise(p * 17.0 + world.xz) - 0.5) * 0.022;
}

// The ground's height across the print: down to a flat floor, up over a soft lip.
float height(vec2 p) {
	float d = print(p);
	return -0.075 * smoothstep(0.012, -0.05, d) + 0.03 * exp(-pow((d - 0.032) / 0.026, 2.0)) + (noise(p * 46.0) - 0.5) * 0.006;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV - 0.5;
	float d = print(p);
	const float REACH = 0.008;
	float h = height(p);
	vec2 slope = vec2(height(p + vec2(REACH, 0.0)) - h, height(p + vec2(0.0, REACH)) - h) / REACH;
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 earth = texture(dirt, world.xz * 0.2).rgb * path_tint;
	float damp = smoothstep(0.17, 0.0, d + (noise(p * 9.0 + 3.0) - 0.5) * 0.12);
	vec3 c = mix(earth, mud, damp * 0.85 + 0.1 * smoothstep(0.0, -0.04, d));
	// The water comes in from the edge, then stands level.
	float full = mix(0.055, -0.004, smoothstep(0.0, 1.0, seep));
	float wet = smoothstep(0.004, -0.010, d + full) * smoothstep(0.02, 0.2, seep);
	float ring = length(p - vec2(0.02, 0.1));
	float ripple = sin(ring * 95.0 - TIME * 5.0) * exp(-ring * 7.0) * (0.35 + 0.65 * (1.0 - seep)) + (noise(p * 14.0 + TIME * 0.7) - 0.5) * 0.7;
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	vec3 calm = normalize(vec3(ripple * 0.10, 1.0, ripple * 0.13));
	vec3 mirror = reflect(eye, calm);
	vec3 above = texture(sky, vec2(atan(mirror.x, -mirror.z) / TAU * 2.0 + 0.5, 1.0 - clamp(mirror.y * 1.1, 0.02, 0.98))).rgb;
	float look = 0.16 + 0.42 * pow(1.0 - clamp(-eye.y, 0.0, 1.0), 1.5);
	vec3 pool = mix(water, above, look);
	pool += vec3(1.0, 0.95, 0.8) * smoothstep(0.62, 0.8, ripple + noise(p * 22.0 - TIME * 0.4) * 0.4) * 0.35;
	pool += vec3(0.8, 0.85, 0.8) * smoothstep(0.010, 0.0, abs(d + full + 0.012)) * 0.35;  // the bright line where it meets the mud
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(up, vec3(0.0, 1.0, 0.0), wet), 0.0)).xyz);
	ALBEDO = mix(c, vec3(0.0), wet);
	EMISSION = pool * wet;
	ROUGHNESS = mix(1.0, 0.35, damp);
	SPECULAR = 0.25 * damp;
	ALPHA = smoothstep(0.19, 0.07, d + (noise(p * 9.0 + 3.0) - 0.5) * 0.12) ;
}
