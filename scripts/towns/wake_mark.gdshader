shader_type canvas_item;
render_mode unshaded, blend_add;
// One step in the shallows, drawn from above into TownTracks' picture of the water: r a ring that spreads, g the light it wakes at night, which
// hangs about in the water and breaks up. INSTANCE_CUSTOM: x when, y how long the light lasts, z how big, w how strong.
uniform float now = 0.0;
const float RING = 1.5;      // seconds a ring spreads

varying vec2 at;
varying flat vec4 me;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	me = INSTANCE_CUSTOM;
	at = VERTEX * 2.0;
	if (now > me.x + me.y) {
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	float age = now - me.x;
	float seed = fract(me.x * 3.7) * 40.0;
	float r = length(at);
	float t = clamp(age / (RING * sqrt(me.z)), 0.0, 1.0);
	float wide = 0.055 / sqrt(me.z);
	float out_ = mix(0.10, 0.92, sqrt(t));
	float ring = smoothstep(wide, 0.0, abs(r - out_)) + 0.55 * smoothstep(wide * 0.8, 0.0, abs(r - out_ * 0.58));
	ring *= (1.0 - t) * (1.0 - t * t);
	// the glow: bright where the foot went in, then a slow curl of it that thins to specks
	float old = clamp(age / me.y, 0.0, 1.0);
	float turn = (1.0 - r) * old * 2.5;
	vec2 q = vec2(at.x * cos(turn) - at.y * sin(turn), at.x * sin(turn) + at.y * cos(turn));
	float curl = noise(q * 4.0 + seed) * 0.6 + noise(q * 9.0 - seed + age * 0.15) * 0.4;
	float body = smoothstep(mix(0.55, 0.95, sqrt(old)), 0.0, r);
	float left = body * mix(1.0, smoothstep(0.40, 0.72, curl), smoothstep(0.0, 0.18, old)) * pow(1.0 - old, 1.25);
	float flash = exp(-age * 5.0) * smoothstep(0.4, 0.0, r);
	COLOR = vec4(ring * me.w, clamp((left * 1.05 + ring * 0.9 + flash * 0.8) * me.w, 0.0, 1.0), 0.0, 1.0);
}
