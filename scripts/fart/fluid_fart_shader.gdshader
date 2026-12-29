shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Shows FluidSim's dye as a cloud on a quad that always faces the camera (fluid_fart_cloud.gd).
uniform sampler2D dye : filter_linear, repeat_disable;
uniform vec2 texel;
uniform float fade = 1.0;
uniform float floor_y = -1000.0;   // a fight's: it thins out towards the ground here, so the ground doesn't cut it off in a line
uniform float big = 1.0;   // beside the everyday fart
uniform vec3 rim_tint = vec3(0.35, 0.45, 0.15);   // on the curls: the murk's is purple

varying float world_y;

void vertex() {
	VERTEX *= big;   // facing the camera drops the node's own scale
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	world_y = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 c = texture(dye, UV).rgb;
	float d = max(c.r, max(c.g, c.b));
	float gx = texture(dye, UV + vec2(texel.x, 0.0)).g - texture(dye, UV - vec2(texel.x, 0.0)).g;
	float gy = texture(dye, UV + vec2(0.0, texel.y)).g - texture(dye, UV - vec2(0.0, texel.y)).g;
	float rim = clamp(length(vec2(gx, gy)) * 4.0, 0.0, 1.0);
	vec3 hue = c / max(d, 0.001);
	// soft body, brighter curling edges
	vec3 col = hue * mix(0.55, 1.0, clamp(d, 0.0, 1.0)) + rim * rim_tint;
	float edge = 1.0 - smoothstep(0.32, 0.5, distance(UV, vec2(0.5)));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(1.6));   // the dye is picture colour; ALBEDO is linear
	ALPHA = clamp(sqrt(smoothstep(0.0, 0.5, d)) * 0.8 + rim * 0.3, 0.0, 0.9) * edge * fade * smoothstep(floor_y, floor_y + 0.55, world_y);
}
