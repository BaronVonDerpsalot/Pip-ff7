shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Birds, butterflies, dragonflies and a leaping fish (THE-316), many to a draw call. The colours are the mesh's own, tinted
// from `palette` where the mesh says so (vertex alpha), and the shade is painted in, so no light has to be worked out.
//
// UV2.y is 1 on a wing and UV2.x is how far along it, from the hinge. Each creature's INSTANCE_CUSTOM: x how far its wings are
// raised (radians), y how far they are folded back, z how fast they buzz, w its row of `palette`.

uniform vec3 palette[10] : source_color;
uniform vec3 tone = vec3(1.0);

varying vec3 shown;

void vertex() {
	if (UV2.y > 0.5) {
		float raised = INSTANCE_CUSTOM.x + sin(TIME * 75.0 + INSTANCE_CUSTOM.w * 9.0 + VERTEX.z * 40.0) * INSTANCE_CUSTOM.z;
		float along = UV2.x;
		float hinge = VERTEX.x - along;
		vec3 open = vec3(hinge + cos(raised) * along, VERTEX.y + sin(raised) * abs(along), VERTEX.z);
		vec3 folded = vec3(hinge * 1.35 - along * 0.12, VERTEX.y - (VERTEX.z + 0.065) * 0.55 - abs(along) * 0.05, VERTEX.z * 0.4 + abs(along) * 0.75);   // flat to its side
		VERTEX = mix(open, folded, INSTANCE_CUSTOM.y);
	}
	vec3 mine = pow(COLOR.rgb, vec3(2.2));
	shown = mine * mix(vec3(1.0), palette[int(INSTANCE_CUSTOM.w + 0.5)], COLOR.a) * tone;
}

void fragment() {
	ALBEDO = shown;
}
