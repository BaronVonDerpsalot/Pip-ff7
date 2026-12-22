shader_type canvas_item;
render_mode unshaded;
uniform sampler2D src : filter_nearest, repeat_disable;
uniform float keep = 1.0;   // 0 for one step wipes the sim (FluidSim.clear)
void fragment() {
	// A viewport not yet drawn can hold garbage on Vulkan (Forward+). One NaN here would go round the feedback loop for
	// ever, so anything that isn't a sane number starts again at zero.
	vec4 c = texture(src, UV);
	bool bad = any(isnan(c)) || any(isinf(c)) || any(greaterThan(abs(c), vec4(10000.0)));
	COLOR = bad ? vec4(0.0, 0.0, 0.0, 1.0) : vec4(c.rgb * keep, c.a);
}
