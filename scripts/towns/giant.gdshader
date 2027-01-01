shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The sleeping giant of the Broken Hills (THE-451, giant.gd). He has been in that hill so long that it has started on him: rock dust and moss
// come up over him from where the land has hold of him (corner colour: red how near that is, green how far it faces up, blue his head's top half),
// and his paint is broken up by the ground's own picture, so that he and the cliff look painted by one hand. His eyes and lids are drawn here,
// on the eyeballs he was modelled with: `paint_him`'s alpha is under a half inside each opening.

uniform sampler2D paint_him : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 stone : source_color = vec3(0.56, 0.52, 0.45);
uniform vec3 moss : source_color = vec3(0.42, 0.47, 0.27);
uniform float age = 0.6;             // how much of all that there is
uniform float big = 13.5;            // metres to a unit of his model
uniform vec2 eye_right = vec2(-0.165, 0.166);   // the middles of his eyes' openings, in his model's units (tools/giant/build.py, EYES)
uniform vec2 eye_left = vec2(0.195, 0.166);
uniform vec2 look = vec2(0.0);       // where he looks: -1 to 1 across and up
uniform float shut = 0.1;            // 0 as open as he gets, 1 asleep
uniform float breath = 0.0;          // 0 out, 1 in
uniform float glad = 0.0;             // how pleased he is: 1 is a slow contented smile, right up to the eyes
uniform vec2 turn = vec2(0.0);       // radians his head is turned to his left, and tipped down
uniform vec3 neck = vec3(0.0, -0.50, -0.10);   // what it turns about, in his own units (giant.gd, NECK)
uniform vec3 back = vec3(0.0);           // metres his head is drawn back into the rock: asleep, all the way (giant.gd)
uniform float caked = 0.0;              // 1 is plastered in earth and moss, which flakes off him in patches
uniform float band_mid = 0.08;
uniform float band_lit = 0.50;
uniform float lamp_gain = 1.0;

varying vec3 own;
varying vec3 held;

float near_to(vec2 p, vec2 mid, vec2 wide) {
	vec2 d = (p - mid) / wide;
	return exp(-dot(d, d));
}

mat3 turned(vec2 a) {
	mat3 tip = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a.y), sin(a.y)), vec3(0.0, -sin(a.y), cos(a.y)));
	return mat3(vec3(cos(a.x), 0.0, -sin(a.x)), vec3(0.0, 1.0, 0.0), vec3(sin(a.x), 0.0, cos(a.x))) * tip;
}

void vertex() {
	own = VERTEX / big;
	held = COLOR.rgb;
	// The smile: the corners of his mouth up and out, his cheeks up under his eyes, his brows a little
	float face = smoothstep(0.15, 0.3, own.z) * glad;
	vec2 half_face = vec2(abs(own.x), own.y);
	vec3 pull = vec3(0.018 * sign(own.x), 0.040, -0.004) * near_to(half_face, vec2(0.205, -0.205), vec2(0.075, 0.065));
	pull += vec3(0.008 * sign(own.x), 0.026, 0.022) * near_to(half_face, vec2(0.235, -0.01), vec2(0.085, 0.075));
	pull += vec3(0.0, 0.018, 0.0) * near_to(half_face, vec2(0.19, 0.33), vec2(0.13, 0.05));
	pull.y -= 0.010 * near_to(own.xy, vec2(0.0, -0.235), vec2(0.09, 0.05));
	VERTEX += pull * big * face;
	// His head turns on his neck. The beard hangs forward over the collar and goes with the head, so how much goes by both height and depth.
	float with_head = smoothstep(-0.70, -0.45, own.y + 0.25 * own.z);
	mat3 round_to = turned(turn * with_head);
	VERTEX = round_to * (VERTEX - neck * big) + neck * big;
	NORMAL = round_to * NORMAL;
	VERTEX += back * with_head;
	// The jumper fills and his head rides up on it, by a hand or two. What the land holds doesn't move.
	float chest = 1.0 - smoothstep(-0.75, -0.55, own.y);
	float loose = 1.0 - smoothstep(0.35, 0.8, held.r);
	VERTEX += (NORMAL * 0.16 * chest + vec3(0.0, 0.17, 0.05) * smoothstep(-0.75, -0.4, own.y)) * breath * loose;
}

// The eye at `p`, in his own units; w is 1 where the lid covers it.
vec4 eye(vec2 p, vec3 lid) {
	float side = sign(p.x);
	vec2 q = p - (side < 0.0 ? eye_right : eye_left);
	vec2 from = q - (vec2(0.0, 0.010) + look * vec2(0.032, 0.015));
	float r = length(from);
	float w = fwidth(r) + 0.0005;
	vec3 c = vec3(0.80, 0.78, 0.68);                                                  // old ivory, not white
	c = mix(c, vec3(0.03, 0.035, 0.025), 1.0 - smoothstep(0.0315 - w, 0.0315 + w, r));   // the iris, ringed
	vec3 green = mix(vec3(0.15, 0.15, 0.12), vec3(0.05, 0.05, 0.045), smoothstep(-0.02, 0.02, from.y));
	c = mix(c, green, 1.0 - smoothstep(0.0290 - w, 0.0290 + w, r));
	c = mix(c, vec3(0.010), 1.0 - smoothstep(0.0125 - w, 0.0125 + w, r));
	c = mix(c, vec3(1.0, 0.97, 0.88), 1.0 - smoothstep(0.0046 - w, 0.0046 + w, length(from - vec2(-0.010, 0.006))));
	// the lid's edge: lower at the outer corner and bowed up when open, bowed down when shut
	float edge = mix(0.040, -0.023, shut) - side * q.x * 0.2 * (1.0 - shut) - q.x * q.x * mix(4.0, -5.5, shut);
	float under = edge - q.y;
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.013, under));                                // the lid's shadow
	float h = fwidth(under) + 0.0006;
	c = mix(vec3(0.10, 0.045, 0.03), c, smoothstep(0.0040 - h, 0.0040 + h, under));    // and its dark rim
	c *= mix(1.0, 0.10, smoothstep(0.8, 1.0, shut));                                     // shut: only the dark between the lashes
	float open = smoothstep(-h, h, under);
	// the lid itself: darker up under the brow, with two soft creases that follow its edge
	lid *= mix(vec3(1.06), vec3(0.66, 0.58, 0.56), smoothstep(-0.012, 0.036, q.y));
	float crease = min(abs(-under - 0.013 + q.x * q.x * 2.0), abs(-under - 0.025 + q.x * q.x * 4.0));
	lid *= mix(vec3(0.62, 0.48, 0.44), vec3(1.0), smoothstep(0.0004, 0.0022 + fwidth(crease), crease));
	// the lower lid, pushed up by his cheeks when he smiles
	float rise = q.y - (mix(-0.060, -0.022, glad) - q.x * q.x * 5.0);
	float low_h = fwidth(rise) + 0.0006;
	c = mix(vec3(0.10, 0.045, 0.03), c, smoothstep(0.0022 - low_h, 0.0022 + low_h, rise));
	open *= smoothstep(-low_h, low_h, rise);
	return vec4(mix(lid, c, open), 1.0 - open);
}

void fragment() {
	vec4 t = texture(paint_him, UV);
	vec3 c = t.rgb;
	vec3 lid = vec3(0.74, 0.40, 0.27);
	vec3 shine = vec3(0.0);
	float w = fwidth(t.a) * 0.7 + 0.01;
	float skin = smoothstep(0.5 - w, 0.5 + w, t.a);
	float lidded = 0.0;
	if (skin < 1.0) {
		vec4 e = eye(own.xy, lid);
		lidded = e.w;
		shine = e.rgb * (1.0 - e.w) * (1.0 - skin) * smoothstep(0.0, 0.5, caked) * 0.9;       // two eyes in a dark hole still catch the light
		c = mix(e.rgb, c, skin);
		// the eyeballs were modelled with hollows for pupils, which would show through a lid as shadows: light them as round
		vec2 q = own.xy - (own.x < 0.0 ? eye_right : eye_left);
		vec3 bulge = normalize(vec3(q.x * 5.0, q.y * 7.0 + 0.1, 1.0));
		NORMAL = normalize(mix((VIEW_MATRIX * MODEL_MATRIX * vec4(turned(turn) * bulge, 0.0)).xyz, NORMAL, skin));
	}
	vec3 at = own * big;
	float brush = texture(paint, vec2(at.x + at.z, at.y) * 0.11).g;
	float blot = texture(paint, vec2(at.x - at.z * 0.6, at.y * 0.8) * 0.031).r;
	float grain = texture(paint, vec2(at.x + at.z, at.y) * 0.37).g;
	// one hand: the same brush over skin, straw and wool as over the rock, and a little of the hill's colour in all of it
	vec3 dull = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.92);
	vec3 aged = mix(dull, dull * stone * 2.1, 0.12) * mix(0.90, 1.10, smoothstep(0.35, 0.65, brush)) * mix(0.96, 1.10, blot);
	// lichen in blots, dust in the folds, and the hill coming up from below
	float ragged = (brush - 0.5) * 0.55 + (blot - 0.5) * 0.7 + (grain - 0.5) * 0.3;
	float low = 1.0 - smoothstep(-0.64, -0.56, own.y);                                 // the jumper: wool takes moss, skin doesn't
	float dust = smoothstep(0.62, 1.05, held.r + ragged * 0.7);
	aged = mix(aged, stone * mix(0.75, 1.15, brush), dust * 0.7 * (1.0 - 0.65 * low));
	float green = smoothstep(0.78, 1.0, held.g * max(held.b * 0.85, low * 0.75) + ragged * 0.7 + held.r * 0.35 * max(low, held.b));
	aged = mix(aged, moss * mix(0.7, 1.15, grain), green * 0.65);
	c = mix(c, aged, age * max(skin, lidded));
	if (caked > 0.0) {
		float flake = smoothstep(-0.03, 0.03, caked * 1.3 - 0.15 - (0.5 + (blot - 0.5) * 1.1 + (brush - 0.5) * 0.9));
		vec3 cake = mix(stone * 0.42, moss * 0.7, smoothstep(0.45, 0.6, grain + held.g * 0.35));
		c = mix(c, cake * mix(0.75, 1.15, brush), flake * max(skin, lidded));
	}
	ALBEDO = c;
	EMISSION = shine;
	ROUGHNESS = 1.0;
}

#include "res://scripts/toon_light.gdshaderinc"
