shader_type spatial;
// All the small lights of the night piano's film, as soft discs that face the camera. `part` 0: the music itself, notes in a ribbon that
// winds up out of the strings. 1: the lanterns' halos. 2: sparks of fireworks. 3: the footlights and the island's bells, where they are put.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "film_colour.gdshaderinc"
#include "film_lantern.gdshaderinc"

uniform int part = 0;
uniform float amount = 0.0;
uniform vec3 heart = vec3(0.0, 0.9, 0.0);
uniform float reach = 3.0;
uniform float height = 4.0;
uniform vec3 trail = vec3(0.0);
uniform float turns = 2.0;
uniform float beat = 0.0;
uniform vec4 burst[14];          // where, and when
uniform vec4 burst_colour[14];   // and how far it opens

varying vec3 tint;

void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 p = vec3(0.0);
	float size = 0.0;
	tint = vec3(1.0);
	if (part == 0) {
		float u = fract(s.y + now * 0.055 * (0.8 + 0.4 * s.w));
		float strand = floor(s.x * 3.0);
		float a = strand * TAU / 3.0 + u * turns * TAU - now * 0.35;
		float r = 0.12 + reach * pow(u, 0.8);
		p = heart + vec3(sin(a) * r, height * u * (0.75 + 0.25 * u) + 0.12 * sin(u * 30.0 + now * 2.0 + strand), cos(a) * r);
		p += (vec3(fract(s.x * 37.0), fract(s.w * 53.0), fract(s.z * 71.0)) - 0.5) * (0.1 + 0.55 * u * reach * 0.3) + trail * u * u;
		float shy = smoothstep(0.35, 0.8, length(p - vec3(-0.6, 1.0, -0.1)));   // none on his face
		float twinkle = 0.45 + 0.55 * sin(now * (3.0 + 5.0 * s.w) + s.z * 50.0);
		size = (0.024 + 0.075 * pow(s.z, 3.0)) * mix(0.55, 1.0, smoothstep(0.0, 0.3, u)) * (0.5 + 0.8 * twinkle + 0.5 * beat) * smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.7, 1.0, u)) * (1.0 + 0.09 * reach);
		size *= smoothstep(0.0, 0.05, amount - s.w * 0.95) * shy;
		tint = mix(vec3(1.0, 0.76, 0.34), mix(vec3(1.0, 0.45, 0.62), vec3(0.45, 0.72, 1.0), smoothstep(0.45, 1.0, u)), smoothstep(0.1, 0.55, u));
	} else if (part == 1) {
		vec4 at = lantern(s, float(INSTANCE_ID));
		p = at.xyz + vec3(0.0, 0.1, 0.0);
		size = at.w * mix(1.5, 2.1, rings);
		tint = vec3(1.0, 0.47, 0.16) * mix(0.62, 0.2, rings) * (0.9 + 0.1 * sin(now * 9.0 + s.y * 60.0) + 0.35 * beat);
	} else if (part == 2) {
		int k = INSTANCE_ID / 80;
		float t = now - burst[k].w;
		float life = 2.6 + 0.9 * s.w;
		if (t >= 0.0 && t < life) {
			float z = s.x * 2.0 - 1.0;
			float a = s.y * TAU;
			vec3 dir = vec3(sqrt(1.0 - z * z) * cos(a), z, sqrt(1.0 - z * z) * sin(a));
			p = burst[k].xyz + dir * burst_colour[k].w * (0.8 + 0.2 * s.z) * (1.0 - exp(-2.6 * t)) - vec3(0.0, 0.5 * t * t, 0.0);
			float left = 1.0 - t / life;
			size = burst_colour[k].w * 0.075 * left * (0.6 + 0.7 * step(0.3, fract(s.w * 9.0 + t * 7.0)));
			tint = mix(burst_colour[k].rgb, vec3(1.0, 0.95, 0.8), exp(-3.5 * t)) * 1.3;
		}
	} else {
		p = MODEL_MATRIX[3].xyz;
		size = length(MODEL_MATRIX[0].xyz);
		tint = COLOR.rgb * (0.85 + 0.15 * sin(now * 7.0 + s.x * 40.0));
	}
	vec3 v = part == 3 ? (VIEW_MATRIX * vec4(p, 1.0)).xyz : (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz;
	if (part == 0) {
		size *= smoothstep(0.7, 2.2, -v.z);   // none against the lens
	}
	if (size > 0.0) {
		size = max(size, -v.z * 0.0028);
	}
	VERTEX = v + vec3(VERTEX.xy * 2.0 * size, 0.0);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = pow(max(0.0, 1.0 - d), 2.2) + 0.9 * smoothstep(0.24, 0.1, d) * (part == 1 ? 0.0 : 1.0);
	ALBEDO = as_added(tint * a, OUTPUT_IS_SRGB);
}
