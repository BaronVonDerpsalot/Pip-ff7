shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// THE-182: painted foliage cards. A FLUX concept cut out on transparency, stood up as one quad (2 triangles).
// billboard = true turns the card to face the camera round the Y axis (trees, bushes, tufts); false keeps it as placed (hedges).
uniform sampler2D card : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool billboard = true;
uniform float cutoff = 0.5;
// How much the card darkens in the shade of dusk: it takes the sun colour, not the shadow map.
uniform float light_floor = 0.62;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	vec4 t = texture(card, UV);
	if (t.a < cutoff) {
		discard;
	}
	ALBEDO = t.rgb * tint.rgb;
}

void light() {
	// flat painted tone: same on both faces, scaled by the light's colour (energy times PI, so divide it back out)
	float k = mix(light_floor, 1.0, clamp(dot(vec3(0.0, 1.0, 0.0), LIGHT) * 0.5 + 0.5, 0.0, 1.0));
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.318 * 0.9;
}
