shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Light falling into a cave (THE-358, town_shafts.gd): cards, no fog. INSTANCE_CUSTOM.x is what each is: 0 a beam, which turns about its own length to face
// the camera; 1 the patch it makes on the floor; 2 the crack it comes in by. y is a seed, z how strong.
uniform float shafts = 0.0;
uniform vec3 sun_now = vec3(1.0);
uniform vec3 gold : source_color = vec3(1.0, 0.86, 0.60);
varying flat vec3 own;
varying float off;
varying vec2 size;

void vertex() {
	own = INSTANCE_CUSTOM.xyz;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	if (own.x < 0.5) {   // UV.y runs down the beam, which widens a little
		vec3 top = MODEL_MATRIX[3].xyz;
		vec3 way = MODEL_MATRIX[1].xyz;
		vec3 at = top + way * UV.y;
		vec3 side = normalize(cross(way, CAMERA_POSITION_WORLD - at));
		at += side * (UV.x - 0.5) * size.x * mix(0.6, 1.25, UV.y);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
	off = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

float speck(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 q = UV - 0.5;
	float a = 0.0;
	if (own.x < 0.5) {
		a = pow(max(1.0 - abs(q.x) * 2.0, 0.0), 1.4);
		a *= smoothstep(0.0, 0.06, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y) * 0.85);
		a *= 0.80 + 0.20 * sin(TIME * 0.35 + own.y * 40.0);          // a cloud goes over
		vec2 g = vec2(UV.x * size.x + 0.10 * sin(TIME * 0.4 + UV.y * 5.0 + own.y * 9.0), UV.y * size.y - TIME * 0.05) * 5.0;   // dust, sinking
		vec2 r = vec2(speck(floor(g) + own.y), speck(floor(g).yx + own.y * 3.0));
		float mote = 1.0 - smoothstep(0.04, 0.09, distance(fract(g), 0.2 + 0.6 * r));
		a += a * 3.0 * mote * step(0.72, r.x) * (0.5 + 0.5 * sin(TIME * 1.3 + r.y * 30.0));
	} else if (own.x < 1.5) {
		float ragged = length(q * 2.0) + 0.10 * sin(atan(q.y, q.x) * 5.0 + own.y * 20.0);
		a = 1.0 - smoothstep(0.55, 1.0, ragged);
	} else {
		float torn = 0.30 * sin(UV.x * 17.0 + own.y * 20.0) + 0.18 * sin(UV.x * 41.0 + own.y * 7.0);
		a = 1.0 - smoothstep(0.30, 0.42, abs(q.y + torn * 0.35) + pow(abs(q.x) * 2.0, 3.0) * 0.42);
	}
	ALBEDO = gold * sun_now * a * own.z * shafts * smoothstep(0.7, 2.2, off);
}
