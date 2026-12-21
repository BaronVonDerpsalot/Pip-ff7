shader_type canvas_item;
// The fakeout's retro look, over a low-resolution picture: a fixed palette (or plain colour steps) with ordered
// dither, glitch tears with a red/blue split, scanlines, a CRT's curve and glow, and a `heal` that lets the true
// colours bleed back in from the middle.
uniform vec3 palette[16];
uniform int palette_size = 0;      // 0: no palette, use `levels`
uniform float levels = 256.0;
uniform float dither : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float scan : hint_range(0.0, 1.0) = 0.0;
uniform float curve : hint_range(0.0, 1.0) = 0.0;
uniform float heal : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float bayer(ivec2 p) {
	const float M[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return M[(p.y & 3) * 4 + (p.x & 3)] / 16.0 - 0.47;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 mid = UV - 0.5;
	vec2 uv = UV + mid * dot(mid.yx, mid.yx) * 0.22 * curve;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float row = floor(uv.y * 60.0);
	float tick = floor(TIME * 9.0);
	float tear = step(1.0 - glitch * 0.3, hash(row + tick * 7.0));
	uv.x += tear * glitch * 0.1 * (hash(row * 3.1 + tick) - 0.5);
	uv = clamp(uv, vec2(0.0), vec2(0.9999));
	vec3 raw;
	raw.r = texture(TEXTURE, uv + vec2(glitch * 0.01, 0.0)).r;
	raw.g = texture(TEXTURE, uv).g;
	raw.b = texture(TEXTURE, uv - vec2(glitch * 0.01, 0.0)).b;
	float d = bayer(ivec2(floor(uv * size))) * dither;
	vec3 c = raw;
	if (palette_size > 0) {
		vec3 want = raw + d * 0.34;
		float best = 1e9;
		for (int i = 0; i < palette_size; i++) {
			vec3 e = (want - palette[i]) * vec3(0.9, 1.2, 0.7);
			float q = dot(e, e);
			if (q < best) {
				best = q;
				c = palette[i];
			}
		}
	} else {
		c = clamp(floor(raw * levels + 0.5 + d) / levels, 0.0, 1.0);
	}
	float spread = heal * 1.5 - length(mid * vec2(1.6, 0.9)) + d * 0.25;
	c = mix(c, raw, smoothstep(0.0, 0.06, spread) * step(0.001, heal));
	c *= 1.0 - scan * 0.28 * step(0.5, fract(uv.y * size.y));
	c *= mix(1.0, clamp(1.25 - dot(mid, mid) * 1.5, 0.0, 1.0), curve);
	COLOR = vec4(c * inside, 1.0);
}
