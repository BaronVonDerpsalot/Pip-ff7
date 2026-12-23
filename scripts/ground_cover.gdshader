shader_type spatial;
// The nature kit's plants (district_3d.gd, `_nature_warm`): the kit's own picture, plain and matt. They thin out far away, so
// nothing pops, and thin out where they stand between the camera and Pip or right against the lens, so a flower never hides him.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://scripts/grass_stir.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform float cut = 0.0;            // see-through below this much alpha
uniform float vertex_tint = 0.0;    // 1: the petals' colour is in the mesh
uniform vec2 far_fade = vec2(18.0, 34.0);
uniform vec3 pip_at = vec3(0.0, -1000.0, 0.0);   // the middle of Pip, in the world
uniform float window_m = 1.0;       // how much round him stays clear, in metres

void vertex() {
	vec3 lean = stir_lean(MODEL_MATRIX[3].xz);
	if (lean.xy != vec2(0.0)) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * stir_move(lean, mat3(MODEL_MATRIX) * VERTEX);
	}
}

void fragment() {
	vec4 c = texture(picture, UV);
	c.rgb *= mix(vec3(1.0), COLOR.rgb, vertex_tint);
	float d = length(VERTEX);
	float keep = 1.0 - smoothstep(far_fade.x, far_fade.y, d);
	keep *= smoothstep(1.2, 3.0, d);
	vec3 pip = (VIEW_MATRIX * vec4(pip_at, 1.0)).xyz;
	if (pip.z < -1.0 && VERTEX.z > pip.z + 0.5) {
		float off = length(VERTEX.xy / -VERTEX.z - pip.xy / -pip.z) * -pip.z;
		keep *= mix(0.12, 1.0, smoothstep(window_m, window_m * 1.9, off));
	}
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (c.a < cut || keep <= grain) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
}
