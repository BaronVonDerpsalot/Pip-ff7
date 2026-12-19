shader_type spatial;
// A soft coloured pool of light on the ground under a fairy light string (scripts/fairy_lights.gd): an additive disc,
// no real lighting, so it costs only its pixels. level follows the string's chase.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 colour : source_color = vec4(1.0);
uniform float level = 1.0;
uniform float strength = 0.5;

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float f = 1.0 - smoothstep(0.0, 1.0, r);
	ALBEDO = colour.rgb * f * f * strength * level;
}
