shader_type canvas_item;
// The newest save's small picture, blown up behind the title while the real place builds: a nine-point blur hides
// its pixels and the little on-screen marks in it, and it is dimmed a touch so the menu reads.

void fragment() {
	vec2 step = TEXTURE_PIXEL_SIZE * 1.4;
	vec3 sum = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += texture(TEXTURE, UV + vec2(float(x), float(y)) * step).rgb;
		}
	}
	COLOR = vec4(sum / 9.0 * 0.85, COLOR.a);
}
