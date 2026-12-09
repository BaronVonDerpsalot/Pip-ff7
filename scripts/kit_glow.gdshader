shader_type spatial;
// A creature's light (KitCreature glow): a soft disc that always faces the camera and adds its colour to
// whatever is behind it, round the firefly's tail-light or Mistle's body. Strength is set by the script each
// frame, so a flicker can dip it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.85, 1.0, 0.45);
uniform float strength = 1.0;

void vertex() {
	// Billboard, keeping the node's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = pow(max(0.0, 1.0 - d), 2.0) * strength;
	ALBEDO = colour * a;
}
