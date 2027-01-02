shader_type spatial;
// A butterfly that spends the day being a leaf (ButterflyTree). Where it sits is its instance; `fly` is how far gone the whole tree is, and each one goes a little
// after the last. INSTANCE_CUSTOM: when it goes, how wide it circles, how high, how fast. UV2.x: -1 its left wing, 1 its right; UV across and along it.
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform float fly = 0.0;
uniform float night = 0.0;
uniform vec3 mid = vec3(0.0);       // the trunk, at the height of the boughs
uniform float clock = 0.0;
varying vec3 tint;
varying float away;
varying float hind;

void vertex() {
	tint = COLOR.rgb;
	hind = UV2.y;
	away = smoothstep(INSTANCE_CUSTOM.x * 0.55, INSTANCE_CUSTOM.x * 0.55 + 0.45, fly);
	vec3 rest = MODEL_MATRIX[3].xyz;
	float turn = atan(rest.z - mid.z, rest.x - mid.x) + clock * (0.35 + 0.5 * INSTANCE_CUSTOM.w) + away * 1.5;
	float wide = mix(length(rest.xz - mid.xz), 5.0 + 11.0 * INSTANCE_CUSTOM.y, away);
	float up = mid.y - 6.0 + 13.0 * INSTANCE_CUSTOM.z + 1.3 * sin(clock * (0.8 + INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.y * 30.0);
	vec3 there = vec3(mid.x + cos(turn) * wide, up, mid.z + sin(turn) * wide);
	vec3 at = mix(rest, there, away);
	// its wings: shut over its back while it is a leaf, with a stretch now and then, and going like anything in the air
	float beat = sin(clock * (11.0 + 6.0 * INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.x * 60.0);
	float idle = 0.22 + 0.5 * pow(max(0.0, sin(clock * (0.5 + INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.y * 50.0)), 12.0);
	float open = mix(idle, 0.85 + 0.65 * beat, away);
	vec3 v = vec3(UV2.x * UV.x * sin(open), UV.x * cos(open), (UV.y - 0.5) * 1.1);
	vec3 ahead = normalize(vec3(-sin(turn), 0.25 * cos(clock + INSTANCE_CUSTOM.y * 20.0), cos(turn)));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
	float big = length(MODEL_MATRIX[0].xyz);
	vec3 sit = mat3(MODEL_MATRIX) * v;
	vec3 wing = (side * v.x + cross(ahead, side) * v.y + ahead * v.z) * big;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + mix(sit, wing, away), 1.0);
}

void fragment() {
	// a dark hem with pale beads in it, a hot middle, and veins: front and hind wings in two colours that go together
	vec2 root = vec2(0.0, 0.45);
	float out_ = distance(UV, root) / (hind > 0.5 ? 0.78 : 1.02);
	float round_ = atan(UV.y - root.y, UV.x);
	float hem = smoothstep(0.80, 0.86, out_);
	float bead = smoothstep(0.055, 0.03, abs(out_ - 0.95)) * step(0.45, fract(round_ * 4.5));
	vec3 other = tint.brg * 0.55 + tint * 0.45;
	vec3 base = mix(tint, other, hind);
	vec3 wing = mix(mix(vec3(1.0, 0.95, 0.70), base, 0.55), base, smoothstep(0.10, 0.55, out_));
	float vein = smoothstep(0.10, 0.04, abs(fract(round_ * 3.2) - 0.5)) * smoothstep(0.35, 0.8, out_) * 0.35;
	wing = mix(wing, vec3(0.20, 0.10, 0.28), max(hem, vein));      // no spots: two of them on a pair of wings is a face
	wing = mix(wing, vec3(1.0, 0.96, 0.84), bead * hem);
	vec3 lit = wing * (1.05 + 0.25 * away) + base * 0.18;
	ALBEDO = mix(wing, lit, night);
}
