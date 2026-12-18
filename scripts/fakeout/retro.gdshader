shader_type canvas_item;
// The fakeout's retro look, over a low-resolution picture: fewer colour steps, a green-phosphor mono mode,
// glitch tears with a red/blue split, scanlines, and a CRT power-on line (open: 0 is a line, 1 is the full picture).
uniform float levels = 256.0;
uniform float mono : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float scan : hint_range(0.0, 1.0) = 0.0;
uniform float open : hint_range(0.0, 1.0) = 1.0;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float row = floor(uv.y * 60.0);
	float tick = floor(TIME * 9.0);
	float tear = step(1.0 - glitch * 0.35, hash(row + tick * 7.0));
	uv.x += tear * glitch * 0.12 * (hash(row * 3.1 + tick) - 0.5);
	vec3 c;
	c.r = texture(TEXTURE, uv + vec2(glitch * 0.012, 0.0)).r;
	c.g = texture(TEXTURE, uv).g;
	c.b = texture(TEXTURE, uv - vec2(glitch * 0.012, 0.0)).b;
	c = floor(c * levels + 0.5) / max(levels, 1.0);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(0.12, 1.0, 0.35) * floor(l * levels + 0.5) / max(levels, 1.0), mono);
	c *= 1.0 - scan * 0.3 * step(0.5, fract(UV.y * 180.0));
	float h = abs(UV.y - 0.5) * 2.0;
	if (h > max(open, 0.006)) {
		c = vec3(0.0);
	} else if (open < 0.08) {
		c = vec3(1.0);
	}
	COLOR = vec4(c, 1.0);
}
