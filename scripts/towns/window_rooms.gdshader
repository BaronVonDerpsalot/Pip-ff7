shader_type spatial;
// A room behind a flat pane (scripts/towns/window_rooms.gd, docs/recipes/window-rooms.md). Nothing is built behind the glass: for each dot of the
// pane this follows the eye's line on into a room that was painted from just outside its window, until it meets what is there. `depth` says how far
// in each place of the painting is. In the middle of the room stand two flat cards: the things there, and now and then a person.
// INSTANCE_CUSTOM: x the room (8 more: seen in a mirror), y a seed, z 1 for a round pane, w nobody (0) or a person (1 and up) + how far they have turned to look.
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2DArray rooms : source_color, filter_linear_mipmap, repeat_disable;    // three a room: day, dusk, lamp
uniform sampler2DArray things : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray people : source_color, filter_linear_mipmap, repeat_disable;   // seven a person, 20 degrees apart
uniform sampler2DArray depth : filter_linear, repeat_disable;
uniform vec3 hour = vec3(1.0, 0.0, 0.0);      // how much it is day, dusk and night (TownDusk)
uniform int steps = 18;                       // of the walk into the room; 0: bare walls with the furniture painted on (the Low tier)
uniform float shown = 1.0;                    // 0: plain dark glass, as it was

const vec3 ROOM = vec3(3.2, 2.4, 2.6);        // metres, as in tools/plank_kit/rooms.py
const float EYE = 2.6;                        // how far outside the painter's eye was
const float SILL = 1.15;                      // the pane's middle over the floor
const float MID = 1.25;                       // how far in the things stand
const vec2 FOLK = vec2(1.32, 1.98);           // metres in a person's picture: they are a little big for their rooms, or only their hats would show
const float SMALL = 0.72;                     // the rooms are drawn smaller than life, as the houses are: more of one fits in its window

varying flat vec4 own;
varying flat vec2 size;                       // the pane's, in metres
varying flat vec3 eye;                        // from the pane's middle, in the room's metres: right, up, out of the wall
varying vec2 spot;                            // this dot of the pane, the same way

void vertex() {
	own = INSTANCE_CUSTOM;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	// the room stands level, however its window hangs
	vec3 out_ = normalize(MODEL_MATRIX[2].xyz);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), out_));
	vec3 up = cross(out_, right);
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	eye = vec3(dot(to, right), dot(to, up), dot(to, out_)) / SMALL;
	vec3 off = mat3(MODEL_MATRIX) * VERTEX;
	spot = vec2(dot(off, right), dot(off, up)) / SMALL;
}

// Colours here are as one sees them. Forward+ works in light instead, where the same numbers come out milky.
vec3 seen(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return pow(c, vec3(2.2));
#endif
}

float chance(float seed, float n) {
	return fract(sin(seed * 91.7 + n * 37.3) * 4375.85);
}

// Where on the painting a place in the room is: x right, y up from the floor, z in.
vec2 on_paint(vec3 at) {
	vec2 q = vec2(at.x, at.y - ROOM.y * 0.5) * EYE / (EYE + at.z);
	return vec2(q.x / ROOM.x + 0.5, 0.5 - q.y / ROOM.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	p.y = -p.y;                                   // on the pane, in real metres
	if (own.z > 0.5 && length(p / size) > 0.5) {
		discard;
	}
	float mirror = own.x > 7.5 ? -1.0 : 1.0;
	float room = mod(floor(own.x + 0.5), 8.0);
	float seed = own.y;
	vec3 ray = vec3(spot, 0.0) - eye;
	float facing = -normalize(ray).z;
	ray = vec3(ray.xy, max(-ray.z, 0.02));
	ray = vec3(ray.xy / ray.z, 1.0);              // for each metre in
	ray.x *= mirror;
	vec3 from = vec3(spot.x * mirror, spot.y + SILL, 0.0);

	// one size of picture for all of it, taken where nothing jumps
	vec2 near_by = on_paint(vec3(from.xy + ray.xy * 1.6, 1.6));
	vec2 dx = dFdx(near_by);
	vec2 dy = dFdy(near_by);

	// out of the box by a side, the floor or the ceiling, or at its back
	vec3 box = ROOM * vec3(0.499, 0.999, 0.999);
	float side = (ray.x > 0.0 ? box.x - from.x : -box.x - from.x) / (abs(ray.x) < 1e-4 ? 1e-4 : ray.x);
	float lid = (ray.y > 0.0 ? box.y - from.y : 0.004 - from.y) / (abs(ray.y) < 1e-4 ? 1e-4 : ray.y);
	float far = min(box.z, min(abs(side), abs(lid)));
	float deep = far;
	if (steps > 0) {
		float a = 0.0;
		float b = far;
		for (int i = 1; i <= steps; i++) {
			float z = far * float(i) / float(steps);
			if (z >= textureLod(depth, vec3(on_paint(from + ray * z), room), 0.0).r * ROOM.z) {
				b = z;
				break;
			}
			a = z;
		}
		for (int i = 0; i < 5; i++) {
			float z = (a + b) * 0.5;
			if (z >= textureLod(depth, vec3(on_paint(from + ray * z), room), 0.0).r * ROOM.z) {
				b = z;
			} else {
				a = z;
			}
		}
		deep = b;
	}

	// Each window's lamp comes on in its own time. Some never do: those rooms keep the day's picture, gone dark.
	float lit = smoothstep(0.0, 0.12, hour.y * 0.75 + hour.z * 0.72 - chance(seed, 1.0));
	vec3 mix_of = vec3(hour.x + (1.0 - hour.x) * (1.0 - lit), hour.y * lit, hour.z * lit);
	vec3 gloom = (hour.x * vec3(1.0) + hour.y * vec3(0.62, 0.42, 0.46) + hour.z * vec3(0.10, 0.14, 0.30)) / max(hour.x + hour.y + hour.z, 0.001);
	gloom = seen(gloom);
	vec3 much = seen(vec3(1.0, 1.12, 1.22));

	vec2 uv = on_paint(from + ray * deep);
	vec2 mid = on_paint(from + ray * MID);
	bool on_mid = MID < deep && MID < far;
	vec3 c = vec3(0.0);
	vec4 card = vec4(0.0);
	for (int i = 0; i < 3; i++) {
		if (mix_of[i] > 0.003) {
			vec3 tint = (i == 0 ? gloom : vec3(1.0)) * much[i] * mix_of[i];
			c += textureGrad(rooms, vec3(uv, room * 3.0 + float(i)), dx, dy).rgb * tint;
			if (on_mid) {
				vec4 t = textureGrad(things, vec3(mid, room * 3.0 + float(i)), dx, dy);
				card += vec4(t.rgb * tint, t.a * mix_of[i]);
			}
		}
	}
	card.a = clamp(card.a / max(mix_of.x + mix_of.y + mix_of.z, 0.001), 0.0, 1.0);

	// Somebody. Their card always turns its flat side to the eye, and its picture is the side of them one would see from there.
	vec4 who = vec4(0.0);
	float stood = 0.38 + 0.25 * chance(seed, 2.0);
	if (own.w > 0.5) {
		float row = floor(own.w) - 1.0;
		float look = fract(own.w) * 1.02;             // 0 minds their own business, 1 has turned to the window
		vec2 c2 = vec2((chance(seed, 3.0) - 0.5) * 0.4, stood);
		vec2 to_eye = normalize(vec2(eye.x * mirror, -max(eye.z, 0.02)) - c2);
		float reach = dot(c2 - from.xz, to_eye) / min(dot(ray.xz, to_eye), -0.02);
		vec3 hit = from + ray * reach;
		float across = dot(hit.xz - c2, vec2(-to_eye.y, to_eye.x));
		vec2 q = vec2(across * mirror / FOLK.x + 0.5, 1.0 - hit.y / FOLK.y);
		if (reach > 0.02 && reach < far && hit.z < deep && q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
			float turn = degrees(atan(to_eye.x * mirror, -to_eye.y)) * (1.0 - min(look, 1.0));
			float view = clamp(floor(turn / 20.0 + 0.5) + 3.0, 0.0, 6.0);
			vec2 shrink = vec2(ROOM.x / FOLK.x, ROOM.y / FOLK.y) * 1.25;
			who = textureGrad(people, vec3(q, row * 7.0 + view), dx * shrink, dy * shrink);
			vec3 by_lamp = seen(vec3(0.94, 0.72, 0.48));
			who.rgb *= mix_of.x * gloom * seen(vec3(0.66)) + mix_of.y * by_lamp * 0.85 + mix_of.z * by_lamp;
			if (hit.z > MID) {                        // behind the table
				who.a *= 1.0 - card.a;
			}
			stood = hit.z;
		}
	}
	c = mix(c, card.rgb / max(card.a, 0.02), card.a);
	c = mix(c, who.rgb, who.a);

	// Curtains, in some windows, drawn back to the sides; a few have them nearly shut
	float cloth = chance(seed, 4.0);
	if (cloth > 0.62 && own.z < 0.5) {
		vec2 at = from.xy + ray.xy * 0.05;
		float open = size.x / SMALL * (cloth > 0.96 ? 0.09 : 0.33) + 0.02 * sin(at.y * 9.0 + seed * 40.0) + 0.07 * (at.y - SILL);
		float in_ = smoothstep(0.0, 0.006 + fwidth(at.x), abs(at.x) - open);
		vec3 dye = chance(seed, 5.0) < 0.34 ? vec3(0.55, 0.22, 0.17) : chance(seed, 5.0) < 0.67 ? vec3(0.74, 0.63, 0.44) : vec3(0.16, 0.36, 0.36);
		float fold = 0.72 + 0.28 * sin(at.x * 70.0 + sin(at.y * 7.0 + seed * 9.0) * 1.2);
		vec3 light = mix_of.x * gloom * seen(vec3(0.6)) + (mix_of.y * 0.9 + mix_of.z) * seen(vec3(0.95, 0.55, 0.25));
		c = mix(c, seen(dye * fold) * light, in_);
	}

	// The glass itself: the sky in it, more the flatter one looks along it, and a streak that slides as one walks by
	vec3 sky = hour.x * vec3(0.72, 0.86, 0.90) + hour.y * vec3(0.95, 0.52, 0.36) + hour.z * vec3(0.10, 0.14, 0.32);
	float shine = 0.05 + 0.75 * pow(1.0 - clamp(facing, 0.0, 1.0), 3.5);
	float slide = p.x + p.y * 0.55 + eye.x * 0.045 + seed * 3.0;
	float streak = smoothstep(0.03, 0.0, abs(fract(slide * 0.8) - 0.5) - 0.075) * 0.13 + smoothstep(0.02, 0.0, abs(fract(slide * 0.8) - 0.68) - 0.02) * 0.10;
	c = mix(c, seen(sky), clamp(shine + streak * (1.0 - 0.6 * hour.z), 0.0, 0.85));
	// the frame's shade along the top and one side
	vec2 rim = size * 0.5 - abs(p);
	c *= seen(vec3(mix(0.6, 1.0, smoothstep(0.0, 0.10, min(rim.x, size.y * 0.5 - p.y)))));
	ALBEDO = mix(seen(vec3(0.24, 0.35, 0.37)), c, shown);
}
