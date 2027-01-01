shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// One mark in sand or mud, drawn from above into TownTracks' picture of the ground (docs/recipes/tracks.md). The ground's own shader
// (tracks.gdshaderinc) reads that picture as a height, so nothing here is seen by itself.
// INSTANCE_CUSTOM: x when it was made, y how long it lasts, z its kind (0 Pip's foot, 1 a trench, 2 all of Pip, 3 somebody's shoe), w how wet the ground is.
// Instance colour: r, g how wide and long the quad is, in units of SPAN metres; b how deep, a how far the foot dragged.
// Out: r dent, g lip, b how fresh (and, round about a mark, only "there is one near"), a how much this takes the place of what was there.

const float SPAN = 4.0;
uniform float now = 0.0;

varying vec2 at;            // metres from the mark's middle; he was going to -y
varying flat vec4 me;
varying flat vec2 half_size;
varying flat float deep;
varying flat float drag;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float oval(vec2 p, vec2 c, vec2 r, float turn) {
	p -= c;
	p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float rod(vec2 p, vec2 a, vec2 b, float r) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)) - r;
}

float join(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// Pip's foot: a deep heel, three toes, and a web between them that hardly marks. x: metres outside it, y: how much of the depth this part has.
vec2 foot(vec2 p) {
	float heel = join(oval(p, vec2(0.0, 0.110), vec2(0.064, 0.066), 0.0), oval(p, vec2(0.0, 0.030), vec2(0.086, 0.066), 0.0), 0.04);
	float toes = min(oval(p, vec2(-0.112, -0.108), vec2(0.037, 0.064), -0.50), min(oval(p, vec2(0.0, -0.150), vec2(0.039, 0.068), 0.0), oval(p, vec2(0.112, -0.108), vec2(0.037, 0.064), 0.50)));
	float web = join(oval(p, vec2(0.0, -0.062), vec2(0.112, 0.062), 0.0), heel, 0.02);
	float d = min(min(heel, toes), web);
	float depth = max(max(0.26 * smoothstep(0.008, -0.008, web), 0.95 * smoothstep(0.012, -0.010, toes)), mix(0.72, 1.0, smoothstep(-0.02, 0.10, p.y)) * smoothstep(0.014, -0.014, heel));
	return vec2(d, depth);
}

// The whole of him, face down with his arms out.
float flat_out(vec2 p) {
	p.x = abs(p.x);
	float d = join(oval(p, vec2(0.0, 0.14), vec2(0.27, 0.34), 0.0), oval(p, vec2(0.0, -0.33), vec2(0.23, 0.20), 0.0), 0.08);
	d = join(d, rod(p, vec2(0.18, -0.06), vec2(0.50, -0.30), 0.055), 0.05);
	d = join(d, oval(p, vec2(0.26, -0.46), vec2(0.075, 0.15), 0.5), 0.04);
	return join(d, rod(p, vec2(0.13, 0.42), vec2(0.17, 0.60), 0.075), 0.05);
}

void vertex() {
	me = INSTANCE_CUSTOM;
	half_size = COLOR.rg * SPAN * 0.5;
	deep = COLOR.b;
	drag = COLOR.a;
	at = VERTEX * half_size * 2.0;
	if (now > me.x + me.y) {
		VERTEX = vec2(0.0);      // gone: nothing to fill
	}
}

void fragment() {
	float old = clamp((now - me.x) / me.y, 0.0, 1.0);
	float worn = smoothstep(0.35, 1.0, old);
	float wet = me.w;
	float seed = fract(me.x * 7.31) * 50.0;
	float grain = noise(at * 34.0 + seed) - 0.5;
	float crumb = noise(at * 13.0 + seed) - 0.5;
	// dry sand runs back into the hole from the first, wet sand keeps an edge
	float soft = mix(0.017, 0.008, wet) + 0.05 * worn;
	vec2 p = at + vec2(crumb, noise(at.yx * 13.0 + seed + 9.0) - 0.5) * mix(0.012, 0.005, wet);
	float d;
	float depth = 1.0;
	float ends = 1.0;
	float lip_wide = mix(0.050, 0.032, wet);
	if (me.z < 0.5) {
		vec2 f = foot(p);
		d = f.x;
		depth = f.y;
		// where the foot came in low: a groove behind the heel, shallower the further back
		float back = clamp((p.y - 0.08) / max(0.28 * drag, 0.01), 0.0, 1.0);
		float groove = rod(p, vec2(0.0, 0.09), vec2(0.0, 0.09 + 0.28 * drag), mix(0.050, 0.020, back));
		float g = smoothstep(soft, -soft, groove) * mix(0.42, 0.06, back) * step(0.05, drag);
		depth = mix(max(g, 0.0), depth, smoothstep(soft, -soft, d));
		d = min(d, mix(1.0, groove, step(0.05, drag)));
	} else if (me.z < 1.5) {
		d = abs(p.x) - 0.17;   // no ends of its own: the pieces run into one another
		ends = 1.0 - smoothstep(half_size.y - 0.58, half_size.y - 0.46, abs(at.y));
		depth = (0.86 + 0.5 * crumb) * mix(1.0, 0.72, smoothstep(0.0, 0.17, abs(p.x)));
		lip_wide = 0.075;
	} else if (me.z < 2.5) {
		d = flat_out(p);
		depth = smoothstep(0.03, -0.16, d) * 0.5 + 0.5;
		lip_wide = 0.065;
	} else {
		d = join(oval(p, vec2(0.0, -0.05), vec2(0.062, 0.088), 0.0), oval(p, vec2(0.0, 0.10), vec2(0.048, 0.052), 0.0), 0.03);
		depth = 0.8;
	}
	float in_ = smoothstep(soft, -soft, d);
	float lip = exp(-pow((d - lip_wide * 0.75) / (lip_wide * 0.6), 2.0)) * (0.62 + 1.1 * crumb + 0.35 * grain);
	// a foot pushes back: more is thrown up behind it than in front
	lip *= 0.75 + 0.45 * smoothstep(-0.12, 0.2, at.y);
	float hold = clamp(max(in_, smoothstep(lip_wide * 1.9, lip_wide * 0.6, d) * 0.8), 0.0, 1.0);
	float keeps = 1.0 - worn;
	float dent = in_ * depth * deep * keeps * (1.0 + 0.16 * grain);
	float rise = max(lip, 0.0) * (1.0 - in_) * deep * mix(1.0, 0.7, wet) * keeps * keeps;
	float fresh = 1.0 - clamp((now - me.x) / 6.0, 0.0, 1.0);
	hold *= keeps * ends;
	dent *= ends;
	rise *= ends;
	// Seen at a slant, a hole shows some way off from where it is: that far round every mark the ground has to look for it.
	vec2 rim = half_size - abs(at);
	float near = smoothstep(0.0, 0.06, min(rim.x, rim.y)) * 0.4;
	COLOR = vec4(clamp(dent, 0.0, 1.0), clamp(rise, 0.0, 1.0), max(near, hold * (0.4 + 0.6 * fresh)), hold);
}
