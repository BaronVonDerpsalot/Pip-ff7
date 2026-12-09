// Shared by the screen effects (scripts/screen_fx.gd): noise, the depth map's nearness, and a rough
// position on the ground worked out from it, so a pattern laid "on the ground" shrinks into the distance.
uniform sampler2D depth_map : filter_nearest, hint_default_black;  // nearest: blending two packed depths makes a wrong third one
uniform vec2 painting_size = vec2(1920.0, 1080.0);
uniform sampler2D painting : filter_linear, hint_default_black;  // the screen's painting, for its colours

float fx_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float fx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fx_hash(i), fx_hash(i + vec2(1, 0)), f.x), mix(fx_hash(i + vec2(0, 1)), fx_hash(i + vec2(1, 1)), f.x), f.y);
}

float fx_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * fx_noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// Nearness at painting pixel p: 0 far .. 1 near, 16 bits packed in red and green (tools/depth/depth.py).
// The depth model flattens everything past a point (the marsh's sky and far fields all read 0.122), so there
// it is faked from the height on screen: the higher up, the further away.
const float FX_FLAT = 0.126;
float fx_near(vec2 p) {
	vec2 rg = texture(depth_map, p / painting_size).rg;
	float n = rg.r + rg.g / 255.0;
	if (n < FX_FLAT) {
		n = 0.122 * clamp(p.y / (0.17 * painting_size.y), 0.3, 1.0);
	}
	return n;
}

// A heavily blurred nearness (screen_fx.gd makes it from the depth map, small and smooth): thin things standing
// up (fronds, blades) melt into the ground behind them, so an effect laid on the ground doesn't trace their
// outline when they sway away from where the depth map has them.
uniform sampler2D soft_near : filter_linear, hint_default_black;
float fx_near_soft(vec2 p) {
	return texture(soft_near, p / painting_size).r;
}

// 1 on the sky, 0 on the ground: past the depth model's flat distance and blue or white, not green.
float fx_sky(vec2 p) {
	vec2 rg = texture(depth_map, p / painting_size).rg;
	vec3 c = texture(painting, p / painting_size).rgb;
	float far_flat = step(rg.r + rg.g / 255.0, FX_FLAT);
	return far_flat * smoothstep(-0.03, 0.03, c.b - c.g);
}

// A rough ground position for painting pixel p: x spreads out and y stretches with distance, the way a flat
// field does in perspective. Units are about one "near-screen width".
vec2 fx_ground(vec2 p, float near) {
	float dist = 1.0 / (near + 0.12);
	return vec2((p.x / painting_size.x - 0.5) * dist, dist);
}
