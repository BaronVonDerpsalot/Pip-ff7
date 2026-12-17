shader_type canvas_item;

// Rings spreading over the water round a fountain's base, for scripts/fountain_water.gd (the fallback that
// needs no Flow clip). The rings only show where the painting itself is water: it reads the painting's blue, so
// the stone ring, the market stall and the lily pads stay untouched. The sprite covers the ripples' outer ellipse.

uniform sampler2D painting : filter_linear;
uniform vec2 center_px;      // middle of the ripples, in the painting's pixels
uniform vec2 bounds_px;      // the outer ellipse's full width and height
uniform vec2 painting_px;    // the painting's size
uniform float inner = 0.55;  // where the rings start, as a fraction of the outer ellipse (the fountain's own foot)
uniform float rings = 3.0;
uniform float speed = 0.28;  // rings per second
uniform float width = 0.05;
uniform float strength : hint_range(0.0, 1.0) = 0.7;
uniform vec3 tint : source_color = vec3(0.86, 0.95, 1.0);
uniform float clock = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	vec2 paint_uv = (center_px + (UV - 0.5) * bounds_px) / painting_px;
	vec3 c = texture(painting, paint_uv).rgb;
	float water = smoothstep(0.02, 0.14, c.b - max(c.r, c.g * 0.92));
	float a = 0.0;
	for (int i = 0; i < 6; i++) {
		if (float(i) >= rings) { break; }
		float ph = fract(clock * speed + float(i) / rings);
		float radius = mix(inner, 1.0, ph);
		float ring = exp(-pow((d - radius) / (width * (0.6 + ph)), 2.0));
		a += ring * pow(1.0 - ph, 1.3);
	}
	// a slow wobble so the rings don't read as perfect ellipses
	a *= 0.8 + 0.2 * sin(atan(p.y, p.x) * 5.0 + clock * 1.7);
	a *= smoothstep(inner - 0.04, inner + 0.03, d) * (1.0 - smoothstep(0.92, 1.0, d));
	COLOR = vec4(tint, clamp(a * 2.2 * water * strength, 0.0, 1.0));
}
