shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Pip's bedsheet (PipShowPlace): night-blue cloth that stirs, lit by the projector when `lit` is up. `sweep` is the hand of
// the countdown's clock, 0 to 1 round; `film` covers the part of the sheet the picture's own shape needs.

uniform sampler2D film : source_color, filter_linear, repeat_disable;
uniform float film_on = 0.0;
uniform vec2 film_part = vec2(1.0);
uniform float lit = 0.0;
uniform float sweep = -1.0;
uniform float stir = 1.0;
uniform vec3 night : source_color = vec3(0.34, 0.37, 0.56);
uniform vec3 lamp : source_color = vec3(1.0, 0.95, 0.80);
uniform vec3 ink : source_color = vec3(0.17, 0.12, 0.13);
uniform float wide = 1.7778;

varying float fold;

void vertex() {
	// Pegged along the top, so it moves most at the foot.
	float loose = UV.y * UV.y * stir;
	fold = sin(UV.x * 17.0 + TIME * 1.3) * 0.5 + sin(UV.x * 7.0 - TIME * 0.9 + UV.y * 3.0) * 0.5;
	VERTEX.z += fold * 0.05 * loose;
	VERTEX.y += (cos(UV.x * 25.13) - 1.0) * 0.012 * stir * (1.0 - UV.y);
}

void fragment() {
	vec3 cloth = night * (1.0 + fold * 0.10 * stir - 0.10 * UV.y);
	float flicker = 1.0 + 0.025 * sin(TIME * 47.0) + 0.02 * sin(TIME * 31.0);
	vec2 mid = UV - vec2(0.5);
	vec3 light = lamp * flicker * (1.0 + fold * 0.03 * stir) * (1.0 - 0.35 * dot(mid, mid));
	if (sweep >= 0.0) {
		vec2 p = mid * vec2(wide, 1.0);
		float turn = fract(atan(p.x, -p.y) / TAU + 1.0);
		float d = length(p);
		float w = fwidth(d) + 0.001;
		if (turn < sweep) {
			light *= 0.80;
		}
		float rings = max(1.0 - smoothstep(0.006, 0.006 + w, abs(d - 0.36)), 1.0 - smoothstep(0.006, 0.006 + w, abs(d - 0.41)));
		float cross_ = max(1.0 - smoothstep(0.0025, 0.0025 + w, abs(p.x)), 1.0 - smoothstep(0.0025, 0.0025 + w, abs(p.y)));
		light = mix(light, ink, max(rings, cross_ * 0.7));
	}
	vec2 at = mid / film_part + vec2(0.5);
	bool inside = all(greaterThanEqual(at, vec2(0.0))) && all(lessThanEqual(at, vec2(1.0)));
	vec3 picture = inside ? texture(film, at).rgb : vec3(0.0);
	ALBEDO = mix(mix(cloth, light, lit), picture, film_on);
}
