shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// What a fall throws up where it lands (town_fall.gd): drops that leap and come down again, or slow puffs of mist. Each card has its own start in
// time, way to go, strength and size in INSTANCE_CUSTOM, and is always somewhere on its way.

uniform float mist = 0.0;
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 white : source_color = vec3(0.98, 0.99, 0.96);

varying float left;
varying float own;

void vertex() {
	vec4 mine = INSTANCE_CUSTOM;
	float life = mix(mix(0.55, 0.95, mine.b), mix(3.4, 5.6, mine.b), mist);
	float t = fract(TIME / life + mine.r);
	float a = (mine.g - 0.5) * TAU;
	vec2 way = vec2(cos(a), sin(a));
	float s = t * life;
	vec3 at = MODEL_MATRIX[3].xyz;
	float big;
	if (mist > 0.5) {
		at += vec3(way.x * (0.4 + s * 0.28), 0.35 + s * 0.38, way.y * (0.4 + s * 0.28));
		big = mix(1.1, 3.0, t) * mix(0.8, 1.2, mine.a);
		left = sin(t * PI);
	} else {
		float up = 4.9 * life;   // back in the water as its time is up
		at += vec3(way.x * s * mix(0.8, 2.4, mine.a), up * s - 4.9 * s * s, way.y * s * mix(0.8, 2.4, mine.a));
		big = mix(0.05, 0.13, fract(mine.a * 7.0)) * (1.0 - t * 0.5);
		left = 1.0;
	}
	own = mine.a;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 upward = INV_VIEW_MATRIX[1].xyz;
	VERTEX = at + (right * VERTEX.x + upward * VERTEX.y * mix(1.35, 0.8, mist)) * big;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	float off = length(UV - 0.5) * 2.0;
	ALBEDO = white;
	if (mist > 0.5) {
		float n = texture(paint, UV * 0.35 + own).r;
		ALPHA = smoothstep(1.0, 0.25, off + (n - 0.5) * 0.7) * left * 0.20;
	} else {
		ALPHA = (1.0 - smoothstep(0.8, 1.0, off)) * 0.92;
	}
}
