shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Hanging willow leaves (TitleWillow): each strand swings from its top, the tip furthest, and the low sun shines through.

uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;

varying vec4 tone;

void vertex() {
	float down = UV.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	float gust = sin(TIME * 0.9 + root.x * 0.7 + root.z * 0.5) + 0.45 * sin(TIME * 2.1 + COLOR.a * 6.28 + down * 2.0);
	vec4 at = MODEL_MATRIX * vec4(VERTEX, 1.0);
	at.xz += vec2(0.16, 0.07) * gust * down * down;
	VERTEX = (inverse(MODEL_MATRIX) * at).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	tone = COLOR;
}

void fragment() {
	vec4 t = texture(leaves, UV);
	if (t.a < 0.45) {
		discard;
	}
	ALBEDO = t.rgb * tone.rgb * mix(1.15, 0.92, UV.y);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(0.4, 1.0, ATTENUATION) * 0.27;
}
