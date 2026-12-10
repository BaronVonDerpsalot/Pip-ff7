shader_type canvas_item;
// The game's window, in the manner of FF7's menus: a rounded box with a diagonal blue gradient and a
// bevelled light edge. Drawn by UIWindow over its whole rect; colours come from UIStyle (the theme).

uniform vec2 rect_size = vec2(400.0, 200.0);
uniform vec4 top_colour : source_color = vec4(0.22, 0.32, 0.72, 0.94);
uniform vec4 bottom_colour : source_color = vec4(0.03, 0.06, 0.25, 0.94);
uniform vec4 edge_colour : source_color = vec4(0.92, 0.93, 0.98, 1.0);
uniform vec4 edge_shade : source_color = vec4(0.45, 0.48, 0.6, 1.0);
uniform float radius = 12.0;
uniform float edge = 4.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 half_size = rect_size * 0.5;
	float d = rounded_box(local - half_size, half_size, radius);
	if (d > 0.5) {
		discard;
	}
	float aa = clamp(0.5 - d, 0.0, 1.0);
	// The fill runs from the top-left corner to the bottom-right, a little faster down than across.
	vec2 t = local / max(rect_size, vec2(1.0));
	float g = clamp(t.y * 0.75 + t.x * 0.25, 0.0, 1.0);
	vec4 fill = mix(top_colour, bottom_colour, g);
	// The edge: a light outer band with a darker inner line, so the window looks raised.
	float inside = -d;
	vec4 col = fill;
	if (inside < edge) {
		float k = smoothstep(edge * 0.45, edge * 0.75, inside);
		col = mix(edge_colour, edge_shade, k);
		col.a = 1.0;
	}
	col.a *= aa;
	COLOR = col;
}
