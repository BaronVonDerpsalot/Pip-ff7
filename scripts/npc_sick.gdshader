shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// Laid over a villager who has caught one of Pip's farts (NpcSick): sickly green, deepest at the head.
uniform vec4 colour : source_color = vec4(0.36, 0.72, 0.16, 1.0);
uniform float amount = 0.0;
uniform float feet_y = 0.0;
uniform float tall = 1.0;
varying float up;

void vertex() {
	up = clamp(((MODEL_MATRIX * vec4(VERTEX, 1.0)).y - feet_y) / tall, 0.0, 1.0);
}

void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = amount * mix(0.25, 0.78, smoothstep(0.2, 0.75, up));
}
