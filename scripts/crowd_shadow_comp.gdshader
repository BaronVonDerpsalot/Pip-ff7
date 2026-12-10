shader_type canvas_item;
// The market crowd's shadows laid on the painting (market_crowd_test.gd): the shadow layer is a mask (its
// alpha), drawn between the painting and the crowd as a see-through cool dark, so the cobbles' own strokes
// show through, and a small blur softens its edges. (blend_mul drew nothing in the Compatibility renderer.)

// How dark the shadow gets (0 none, 1 the full tint).
uniform float strength : hint_range(0.0, 1.0) = 0.55;
// The shadow's colour: a deep blue-violet, as shade under a warm sun.
uniform vec3 tint : source_color = vec3(0.10, 0.09, 0.17);
// Blur radius in layer pixels.
uniform float soft_px = 1.5;

void fragment() {
	float a = 0.0;
	float w = 0.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			float k = 1.0 / (1.0 + float(i * i + j * j));
			a += texture(TEXTURE, UV + vec2(float(i), float(j)) * TEXTURE_PIXEL_SIZE * soft_px).a * k;
			w += k;
		}
	}
	a /= w;
	COLOR = vec4(tint, clamp(a, 0.0, 1.0) * strength);
}
