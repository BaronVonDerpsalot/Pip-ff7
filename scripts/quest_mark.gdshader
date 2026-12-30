shader_type spatial;
// The mark that floats over a quest's person, thing or place in the 3D squares (scripts/quest_guide.gd): the same three
// signs as the map (WorldMapView), drawn here so there is no texture to load. It always faces the camera, never gets
// smaller than min_size of the screen's height, and shows through houses so a giver behind one is still found.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 gold : source_color = vec3(0.95, 0.70, 0.11);
uniform vec3 cream : source_color = vec3(1.0, 0.95, 0.72);
uniform vec3 green : source_color = vec3(0.24, 0.62, 0.27);
uniform vec3 ink : source_color = vec3(0.23, 0.14, 0.07);
uniform float min_size = 0.046;
// 0 somebody has a quest (!), 1 go here or talk to them (a pointer), 2 a thing to find (a star), 3 somebody with something
// new to say (a small cream speech bubble, quieter than the rest), 4 somebody in trouble (a green spotted handkerchief)
instance uniform int kind = 0;
instance uniform float world_size = 0.9;
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	at.y += 0.07 * sin(TIME * 2.4 + at.x);
	float dist = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	float seen = 2.0 * dist / PROJECTION_MATRIX[1][1];
	float size = max(world_size, abs(seen) * min_size * (kind == 3 ? 0.78 : 1.0));
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
}

float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

float star(vec2 p, float r) {
	// four long points with hollow sides
	p = abs(p) / r;
	return (pow(p.x + 0.0001, 0.62) + pow(p.y + 0.0001, 0.62) - 1.0) * r * 0.42;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;
	float body;    // the filled shape
	float inner = 1.0;   // what is drawn on it in ink
	vec3 fill = gold;
	if (kind == 2) {
		body = star(p, 0.82 + 0.08 * sin(TIME * 4.0));
		fill = mix(cream, gold, smoothstep(0.1, 0.6, length(p)));
	} else if (kind == 1) {
		// a fat drop pointing down, with a hole
		body = seg(p, vec2(0.0, 0.2), vec2(0.0, -0.62), 0.52, 0.06);
		inner = length(p - vec2(0.0, 0.2)) - 0.2;
	} else if (kind == 3) {
		// a round bubble with a tail, and three dots in it
		vec2 q = vec2(p.x, (p.y - 0.12) * 1.25);
		body = min(length(q) - 0.66, seg(p, vec2(-0.2, -0.3), vec2(-0.42, -0.74), 0.17, 0.02));
		inner = min(length(p - vec2(0.0, 0.12)), length(vec2(abs(p.x) - 0.32, p.y - 0.12))) - 0.1;
		fill = cream;
	} else if (kind == 4) {
		// a handkerchief hung by one corner, swinging, with spots
		float sway = 0.16 * sin(TIME * 2.6) * (0.75 - p.y);
		vec2 q = vec2(p.x + sway, p.y);
		vec2 r = vec2(q.x + q.y, q.x - q.y) * 0.7071;
		r += 0.035 * sin(r.yx * 7.0 + TIME * 3.0);
		vec2 box = abs(r) - 0.5;
		body = length(max(box, 0.0)) + min(max(box.x, box.y), 0.0) - 0.05;
		inner = length(fract(r * 2.6 + 0.5) - 0.5) / 2.6 - 0.085;
		fill = green;
	} else {
		body = length(p) - 0.7;
		inner = min(seg(p, vec2(0.0, 0.42), vec2(0.0, -0.04), 0.15, 0.08), length(p - vec2(0.0, -0.34)) - 0.125);
	}
	float aa = max(fwidth(p.x), 0.001) * 1.2;
	float rim = 0.09;
	float a = 1.0 - smoothstep(-aa, aa, body - rim);
	// lit from above, as if painted
	vec3 col = fill * mix(0.84, 1.12, smoothstep(-0.7, 0.7, p.y));
	col = mix(ink, col, 1.0 - smoothstep(-aa, aa, body));
	col = mix(kind == 1 || kind == 4 ? cream : ink, col, smoothstep(-aa, aa, inner));
	float glow = (1.0 - smoothstep(0.0, 0.32, body - rim)) * 0.28 * (1.0 - smoothstep(0.8, 1.0, length(p)));
	ALBEDO = mix(cream, col, a);
	ALPHA = max(a, kind == 3 ? 0.0 : glow) * strength;
}
