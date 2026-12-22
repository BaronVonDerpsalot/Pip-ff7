shader_type canvas_item;
render_mode unshaded;
uniform sampler2D src : filter_nearest, repeat_disable;
void fragment() {
	// A viewport not yet drawn can hold garbage on Vulkan (Forward+). One NaN here would go round the feedback loop for
	// ever, so anything that isn't a sane number starts again at zero.
	vec4 c = texture(src, UV);
	bool bad = any(isnan(c)) || any(isinf(c)) || any(greaterThan(abs(c), vec4(10000.0)));
	COLOR = bad ? vec4(0.0, 0.0, 0.0, 1.0) : c;
}
