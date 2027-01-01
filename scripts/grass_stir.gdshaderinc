// Plants that lean out of Pip's way and lie down behind a fart (THE-323, scripts/grass_stir.gd). `stir` rings everything that moves
// now, so a plant outside it, which is nearly all of them, costs one comparison.
const int STIR_STEPS = 10;
const int STIR_BLASTS = 3;

uniform float bends = 0.0;                 // 1: this plant bends. Stones and trees don't.
uniform vec3 stir = vec3(0.0, 0.0, -1.0);  // x, z and radius
uniform vec4 stir_steps[STIR_STEPS];       // where he is and has been: x, z, how hard it still pushes, radius
uniform int stir_step_count = 0;
uniform vec4 stir_blasts[STIR_BLASTS];     // x, z, age in seconds, power
uniform vec4 stir_ways[STIR_BLASTS];       // the way each blows (x, z; 0, 0 for a ring all round), its reach, how long the grass stays down
uniform int stir_blast_count = 0;

// A ring's grass: flat as the front goes over, then up again in its own time. It gets half way, thinks about it, stands, and shakes itself.
// x is how flat it is, 1 to 0, and y the shake.
vec2 stir_sulk(vec2 root, float t, float still) {
	float own = fract(sin(dot(root, vec2(12.9898, 78.233))) * 43758.5453);
	float up = max(t - still - 0.9 * own, 0.0);
	float risen = 0.45 * smoothstep(0.0, 0.8, up) + 0.55 * smoothstep(1.3, 2.5, up);
	float shake = smoothstep(2.3, 2.5, up) * (1.0 - smoothstep(2.6, 3.1, up));
	return vec2(smoothstep(0.0, 0.16, t) * (1.0 - risen), 0.22 * shake * sin(up * 30.0));
}

// How a plant rooted at `root` leans: the way it goes (x, z), as long as the lean in radians, and how blown it is, 0 to 1.
vec3 stir_lean(vec2 root) {
	if (bends < 0.5 || distance(root, stir.xy) > stir.z) {
		return vec3(0.0);
	}
	vec2 push = vec2(0.0);
	for (int i = 0; i < stir_step_count; i++) {
		vec2 from = root - stir_steps[i].xy;
		float d = length(from);
		push += from / max(d, 0.05) * stir_steps[i].z * (1.0 - smoothstep(0.25, 1.0, d / stir_steps[i].w));
	}
	push *= min(1.0, 1.15 / max(length(push), 0.001));
	float blown = 0.0;
	for (int i = 0; i < stir_blast_count; i++) {
		vec4 b = stir_blasts[i];
		vec4 way = stir_ways[i];
		vec2 from = root - b.xy;
		float d = length(from);
		vec2 out_ = from / max(d, 0.05);
		// a wide fan behind him, and a small ring all round
		bool ring = dot(way.xy, way.xy) < 0.25;
		float reach = ring ? way.z : way.z * mix(0.2, 1.0, smoothstep(0.1, 0.8, dot(out_, way.xy)));
		float hard = b.w * (1.0 - smoothstep(0.6, 1.0, d / reach));
		float t = b.z - d / 14.0;              // the front rolls out at 14 m a second
		float up = max(t - way.w - 0.5 * (1.0 - d / way.z), 0.0);   // the far end stands up first
		float down = smoothstep(0.0, 0.16, t) * exp(-3.2 * up) * cos(5.5 * up);   // and it springs past upright on its way
		float shiver = 0.10 * sin(b.z * 34.0 + root.x * 5.0 + root.y * 3.0) * exp(-2.5 * max(t, 0.0)) * step(0.0, t);
		if (ring) {
			vec2 sulk = stir_sulk(root, t, way.w + 0.6 * (1.0 - d / way.z));
			down = sulk.x;
			shiver = shiver * sulk.x + sulk.y;
		}
		push += normalize(ring ? out_ + vec2(0.0001) : mix(out_, way.xy, 0.45) + vec2(0.0001)) * hard * (1.38 * down + shiver);
		blown = max(blown, clamp(hard * down, 0.0, 1.0));
	}
	push *= min(1.0, 1.38 / max(length(push), 0.001));
	return vec3(push, blown);
}

// How far a point `rise` above its plant's root moves (world metres) when the plant leans like that. It keeps its length.
vec3 stir_move(vec3 lean, vec3 rise) {
	float a = length(lean.xy);
	if (a < 0.001) {
		return vec3(0.0);
	}
	return vec3(lean.x / a * sin(a), cos(a) - 1.0, lean.y / a * sin(a)) * max(rise.y, 0.0);
}

// How trodden or blown flat the turf at `p` is, 0 to 1: it lies darker there, so the parting shows from the game's camera.
float stir_press(vec2 p) {
	if (distance(p, stir.xy) > stir.z) {
		return 0.0;
	}
	float pressed = 0.0;
	for (int i = 0; i < stir_step_count; i++) {
		pressed = max(pressed, stir_steps[i].z * (1.0 - smoothstep(0.35, 0.85, distance(p, stir_steps[i].xy) / stir_steps[i].w)));
	}
	for (int i = 0; i < stir_blast_count; i++) {
		vec4 way = stir_ways[i];
		vec2 from = p - stir_blasts[i].xy;
		float d = length(from);
		vec2 out_ = from / max(d, 0.05);
		float reach = way.z * mix(0.2, 1.0, smoothstep(0.1, 0.8, dot(out_, way.xy)));
		float t = stir_blasts[i].z - d / 14.0;
		float up = max(t - way.w - 0.5 * (1.0 - d / way.z), 0.0);
		// uneven streaks that run out from him, none close in where they would look like a sunburst
		float turn = atan(out_.y, out_.x);
		float streak = 0.8 + 0.2 * smoothstep(0.8, 2.6, d) * sin(turn * 23.0 + 2.0 * sin(turn * 9.0) + 1.3 * sin(d * 1.9));
		pressed = max(pressed, stir_blasts[i].w * (1.0 - smoothstep(0.5, 1.0, d / reach)) * smoothstep(0.0, 0.16, t) * exp(-2.2 * up) * streak);
	}
	return clamp(pressed, 0.0, 1.0);
}
