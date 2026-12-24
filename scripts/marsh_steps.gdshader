shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_back;
// What Pip's feet leave in the marsh (MarshSteps): small prints pressed into damp ground that dry out and fade, and where he
// wades, a ring that spreads and goes. Every one is a quad of one MultiMesh, so all of them are one draw.
// INSTANCE_CUSTOM: x = how old, 0 to 1. y = how plain it shows. z = 1 for a ring on the water.

uniform vec3 mud : source_color = vec3(0.22, 0.14, 0.08);
uniform vec3 damp : source_color = vec3(0.36, 0.50, 0.55);

varying flat vec3 me;

float oval(vec2 p, vec2 at, vec2 r) {
	return (length((p - at) / r) - 1.0) * min(r.x, r.y);
}

void vertex() {
	me = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	vec2 p = UV - 0.5;
	if (me.z > 0.5) {
		float r = length(p);
		float at = mix(0.06, 0.44, sqrt(me.x));
		float ring = smoothstep(0.045, 0.0, abs(r - at)) + 0.55 * smoothstep(0.03, 0.0, abs(r - at * 0.55));
		ALBEDO = vec3(0.0);
		EMISSION = vec3(0.86, 0.95, 0.98);
		ALPHA = clamp(ring, 0.0, 1.0) * (1.0 - me.x * me.x) * 0.9 * me.y;
	} else {
		// A pad and three toes, toes to -y: the same foot as the big print in the story (marsh_footprint.gdshader).
		float pad = min(oval(p, vec2(0.0, 0.10), vec2(0.17, 0.17)), oval(p, vec2(0.01, 0.24), vec2(0.115, 0.12)));
		float toes = min(oval(p, vec2(-0.165, -0.14), vec2(0.056, 0.080)), min(oval(p, vec2(0.0, -0.20), vec2(0.062, 0.088)),
				oval(p, vec2(0.165, -0.14), vec2(0.056, 0.080))));
		float d = min(pad, toes);
		float in_ = smoothstep(0.012, -0.02, d);
		float lip = smoothstep(0.05, 0.0, abs(d - 0.03)) * (1.0 - in_);
		// the far wall of the dent is in shade, the near floor holds a little wet
		float wet = in_ * smoothstep(-0.05, 0.30, p.y) * (1.0 - me.x);
		ALBEDO = mix(mud * (1.0 + lip * 1.6), damp, wet * 0.55);
		ROUGHNESS = mix(1.0, 0.3, wet);
		SPECULAR = 0.3 * wet;
		ALPHA = (in_ * 0.8 + lip * 0.35) * me.y * (1.0 - smoothstep(0.55, 1.0, me.x));
	}
}
