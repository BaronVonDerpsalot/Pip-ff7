shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Painted foliage standing up in the Prologue's land (THE-241): a card that turns to face the camera and leans a little
// towards it, sways from the root and catches the sun on its crown. Instance colour tints it, and its alpha sets the
// card's own moment in the wind.

uniform sampler2D card : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 0.05;
uniform float bright = 1.0;
uniform vec3 crown : source_color = vec3(1.0, 0.95, 0.72);

varying vec4 tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.35));
	float gust = sin(TIME * 1.3 + root.x * 0.35 + root.z * 0.22 + COLOR.a * 6.0) + 0.5 * sin(TIME * 2.9 + root.x * 0.9);
	float lean = VERTEX.y * VERTEX.y * gust * sway;
	vec3 at = root + right * (VERTEX.x + lean) * wide + up * VERTEX.y * tall;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	tone = COLOR;
}

void fragment() {
	vec4 t = texture(card, UV);
	// The cut-outs carry a pale fringe from their white paper: drop the thin, washed-out edge.
	float pale = smoothstep(0.62, 0.8, min(t.r, min(t.g, t.b)));
	if (t.a - pale * 0.6 < 0.5) {
		discard;
	}
	vec3 c = t.rgb * tone.rgb * bright;
	ALBEDO = mix(c, c * crown * 1.25, smoothstep(0.55, 0.0, UV.y) * 0.7);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.29;
}
