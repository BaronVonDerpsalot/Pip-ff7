shader_type spatial;
// The red velvet curtain behind the night piano (NightFilm): two halves that gather to the sides as `open` goes to 1.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "film_colour.gdshaderinc"

uniform float open = 0.0;
uniform float side = 1.0;      // which way it is drawn
uniform float now = 0.0;
uniform float lit = 0.0;       // the footlights
uniform vec2 size = vec2(6.0, 8.0);

varying vec2 cloth;

void vertex() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);          // x 0 at the middle, y 0 at the hem
	if (side < 0.0) {
		u.x = 1.0 - u.x;
	}
	cloth = u;
	float gather = mix(1.0, 0.16, open * (0.75 + 0.25 * u.y));
	float x = size.x * (1.0 - (1.0 - u.x) * gather) + open * 1.6;
	x -= open * (1.0 - open) * 1.6 * (1.0 - u.y) * (1.0 - u.x);   // the hem lags
	float deep = mix(0.2, 0.34, open);
	float fold = sin(u.x * 46.0 + 1.5 * sin(u.y * 2.0)) + 0.4 * sin(u.x * 97.0 + u.y * 3.0);
	fold += 0.35 * sin(u.x * 20.0 + now * 0.9) * (1.0 - u.y);
	VERTEX = vec3(side * x, u.y * size.y + 0.12 * open * sin(u.x * 9.0), fold * deep * (0.45 + 0.55 * (1.0 - u.y)));
}

void fragment() {
	float a = cloth.x * 46.0 + 1.5 * sin(cloth.y * 2.0);
	float fold = 0.5 + 0.5 * (sin(a) * 0.75 + 0.3 * sin(cloth.x * 97.0 + cloth.y * 3.0));
	float sheen = pow(clamp(0.5 + 0.5 * sin(a + 1.1), 0.0, 1.0), 6.0);
	float from_below = exp(-cloth.y * 3.4) * lit;
	vec3 velvet = mix(vec3(0.07, 0.003, 0.018), vec3(0.46, 0.015, 0.045), fold);
	vec3 c = velvet * (0.3 + 1.5 * from_below) + vec3(1.0, 0.28, 0.2) * sheen * (0.05 + 0.4 * from_below);
	float hem = smoothstep(0.052, 0.048, cloth.y);
	float strands = 0.6 + 0.4 * sin(cloth.x * 700.0);
	c = mix(c, vec3(0.95, 0.62, 0.2) * strands * (0.3 + 0.9 * lit) * (0.5 + 0.5 * fold), hem);
	ALBEDO = as_seen(c, OUTPUT_IS_SRGB);
}
