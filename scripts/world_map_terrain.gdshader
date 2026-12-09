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

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = VERTEX;
	world_normal = NORMAL;
	vec2 d = VERTEX.xz - curve_centre.xz;
	VERTEX.y -= dot(d, d) * curve;
}

void fragment() {
	vec2 uv = world_pos.xz / map_size + 0.5;
	vec3 col = texture(biome_tex, uv).rgb;
	vec3 n = normalize(world_normal);
	float high = smoothstep(fell_height * 0.6, fell_height * 1.3, world_pos.y);
	col = mix(col, fell, high * 0.6);
	float steep = smoothstep(0.62, 0.45, n.y);
	col = mix(col, rock, steep);
	// Valleys a touch deeper and cooler, tops a touch lighter, so the relief reads from above.
	col *= mix(0.82, 1.1, smoothstep(0.0, fell_height * 1.4, world_pos.y));
	float ndl = dot(n, -normalize(light_dir));
	col *= ndl > 0.55 ? vec3(1.06) : (ndl > 0.3 ? vec3(0.94) : (ndl > 0.05 ? tone_mid : tone_dark));
	ALBEDO = col;
}
