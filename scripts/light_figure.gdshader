shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha, shadows_disabled;
// The woman in the bluebells: shape made of light. `shown` 0 is nothing, 1 as much of her as Pip ever sees: never a face.
uniform vec4 tint : source_color = vec4(1.0);
uniform float shown = 0.0;
// The modelled figure brings its own colours. Her face is still kept from us: around `face` (model space) there is only light.
uniform bool painted = false;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec3 face = vec3(0.0);
uniform float face_size = 0.1;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.0);
	vec3 up = (VIEW_MATRIX * vec4(0.35, 0.85, 0.4, 0.0)).xyz;
	float lit = smoothstep(-0.25, 0.75, dot(n, normalize(up)));
	vec3 light = vec3(1.0, 0.97, 0.88);
	vec3 skin = painted ? texture(paint, UV).rgb * 1.12 : tint.rgb;
	vec3 own = skin * mix(vec3(0.72, 0.68, 0.86), vec3(1.0), lit);
	ALBEDO = mix(light, own, smoothstep(0.35, 1.0, shown) * 0.88) + light * rim * 0.45;
	if (painted) {
		ALBEDO = mix(vec3(1.0, 0.96, 0.88), ALBEDO, smoothstep(face_size * 0.55, face_size * 1.25, distance(at, face)));
	}
	ALPHA = clamp(shown * 1.5, 0.0, 1.0);
}
