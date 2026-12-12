shader_type spatial;
// World-map test terrain: ground colours from the land-cover map (assets/world_map/biome.png), rock on steep
// slopes, Pip's three hard tone bands for light, and FF7's curved horizon: the ground drops away with the
// square of its distance from Pip, so the far map rolls over the edge of the world.
render_mode unshaded, cull_back, world_vertex_coords;

uniform sampler2D biome_tex : source_color, filter_linear_mipmap, repeat_disable;
// The map's size in world units, centred on the origin.
uniform float map_size = 512.0;
// Drop per square unit of distance from curve_centre (0: flat).
uniform float curve = 0.0012;
uniform vec3 curve_centre = vec3(0.0);
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);
uniform vec3 rock : source_color = vec3(0.52, 0.48, 0.44);
uniform vec3 tone_dark : source_color = vec3(0.62, 0.60, 0.72);
uniform vec3 tone_mid : source_color = vec3(0.84, 0.83, 0.88);
// Height (world units) above which the fells fade toward bare grass and stone.
uniform float fell_height = 14.0;
uniform vec3 fell : source_color = vec3(0.62, 0.62, 0.42);

// Look levers (scripts/world_map_look.gd). All off (0) by default, so the map looks as it did.
// paint: painted ground texture: brushy streaks, mottled meadow, tufts, rock strata, edges that dissolve.
uniform float paint : hint_range(0.0, 1.0) = 0.0;
// soft_light: warm sun and cool shadow in smooth steps instead of three hard bands.
uniform float soft_light : hint_range(0.0, 1.0) = 0.0;
// cloud: slow cloud shadows drifting over the ground.
uniform float cloud : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_warm : source_color = vec3(1.08, 1.0, 0.86);
uniform vec3 shade_cool : source_color = vec3(0.66, 0.72, 0.92);

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Fractal noise from one baked tileable texture (made by world_map_look.gd), one lookup instead of four octaves.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
float fbm(vec2 p) {
	return texture(noise_tex, p * 0.0625).r;
}
// Noise stretched along a direction: a brush stroke.
float stroke(vec2 p, float angle, vec2 stretch) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 q = vec2(c * p.x + s * p.y, -s * p.x + c * p.y) * stretch;
	return fbm(q);
}

void vertex() {
	world_pos = VERTEX;
	world_normal = NORMAL;
	vec2 d = VERTEX.xz - curve_centre.xz;
	VERTEX.y -= dot(d, d) * curve;
}

void fragment() {
	vec2 uv = world_pos.xz / map_size + 0.5;
	vec2 wp = world_pos.xz;
	// Detail fades with distance so the far hills don't shimmer.
	float near = 1.0 - smoothstep(50.0, 150.0, length(world_pos - CAMERA_POSITION_WORLD));
	if (paint > 0.0) {
		// Warp where the biome map is read, so the borders between meadow, wood and rock wobble like a brush edge.
		vec2 warp = vec2(fbm(wp * 0.45), fbm(wp * 0.45 + 17.0)) - 0.5;
		uv += warp * 0.014 * paint;
	}
	vec3 col = texture(biome_tex, uv).rgb;
	vec3 n = normalize(world_normal);
	float grass = step(col.r * 1.08, col.g) * step(col.b * 1.15, col.g);
	float high = smoothstep(fell_height * 0.6, fell_height * 1.3, world_pos.y);
	col = mix(col, fell, high * 0.6);
	float steep = smoothstep(0.62, 0.45, n.y);
	col = mix(col, rock, steep);
	// Valleys a touch deeper and cooler, tops a touch lighter, so the relief reads from above.
	col *= mix(0.82, 1.1, smoothstep(0.0, fell_height * 1.4, world_pos.y));
	float ndl = dot(n, -normalize(light_dir));
	if (paint > 0.0) {
		vec3 base = col;
		float big = stroke(wp, 0.55, vec2(0.05, 0.22));              // long soft strokes
		float mid = stroke(wp, -0.35, vec2(0.16, 0.55));             // shorter ones across them
		float patch = fbm(wp * 0.05 + 3.0);                         // meadow-sized colour drift
		vec3 p = base;
		p *= 1.0 + (big - 0.5) * 0.20 + (mid - 0.5) * 0.14;
		// Meadows drift between a yellow-warm and a blue-cool green.
		p = mix(p, p * vec3(1.12, 1.04, 0.72), grass * smoothstep(0.45, 0.7, patch) * 0.8);
		p = mix(p, p * vec3(0.80, 0.98, 1.08), grass * smoothstep(0.45, 0.2, patch) * 0.8);
		// Grass tufts: short upright dashes, light on top, dark underneath.
		float tuft = vnoise(wp * vec2(5.0, 2.2));
		p += grass * near * (smoothstep(0.72, 0.9, tuft) * 0.10 - smoothstep(0.28, 0.1, tuft) * 0.07);
		// Rock: strata and cracks following the slope.
		float strata = vnoise(vec2(wp.x * 0.5 + wp.y * 0.3, world_pos.y * 2.2) + fbm(wp * 0.6) * 2.0);
		float rocky = steep + (1.0 - grass) * 0.3;
		p *= 1.0 + rocky * (smoothstep(0.45, 0.6, strata) - 0.5) * 0.28;
		col = mix(col, p, paint * mix(0.6, 1.0, near));
	}
	if (cloud > 0.0) {
		float c = fbm(wp * 0.018 + vec2(TIME * 0.012, TIME * 0.006));
		col *= 1.0 - smoothstep(0.50, 0.66, c) * 0.28 * cloud;
	}
	vec3 banded = col * (ndl > 0.55 ? vec3(1.06) : (ndl > 0.3 ? vec3(0.94) : (ndl > 0.05 ? tone_mid : tone_dark)));
	vec3 soft = col * mix(shade_cool, sun_warm, smoothstep(0.0, 0.7, ndl));
	ALBEDO = mix(banded, soft, soft_light);
}
