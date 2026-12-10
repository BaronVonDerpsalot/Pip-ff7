shader_type canvas_item;
// Wind through the plants of a still painting (scripts/marsh_life.gd), for screens without shader motion: a
// copy of the painting drawn over its plant areas, its pixels pushed sideways by a gentle sway and by gusts
// that roll across the screen. The same gust front as the ShaderLab's (fx_painting.gdshader), so a screen that
// later gets sway pieces moves the same way.

uniform sampler2D plant_mask : filter_linear, hint_default_black;  // 1 on reeds, rushes and grass
uniform vec2 size = vec2(1920.0, 1080.0);  // the painting in screen pixels
uniform float strength = 1.0;              // follows the wind: 0.4 calm .. 1.6 blustery
uniform float amp = 2.6;                   // pixels the plants move at full strength, before gusts
uniform float gust_period = 9.0;
uniform float gust_speed = 520.0;
uniform float gust_width = 260.0;
uniform vec2 gust_dir = vec2(1.0, 0.25);

void fragment() {
	float m = texture(plant_mask, UV).r;
	if (m < 0.02) {
		discard;
	}
	vec2 px = UV * size;
	vec2 dir = normalize(gust_dir);
	float span = dot(size, abs(dir)) + 2.0 * gust_width;
	float front = mod(TIME, gust_period) / gust_period * span - gust_width;
	float along = dot(px, dir);
	float g = exp(-pow((along - front) / gust_width, 2.0));
	// A slow sway everywhere, a ripple in the blades, and the gust pushing downwind as it passes.
	float sway = 0.45 * sin(TIME * 1.1 + px.x * 0.011 + px.y * 0.004)
		+ 0.25 * sin(TIME * 2.7 + px.x * 0.05 - px.y * 0.02)
		+ 1.6 * g;
	vec2 off = dir * sway * amp * strength * m / size;
	vec4 c = texture(TEXTURE, UV - off);
	// The gust shows the paler undersides of the blades as it passes.
	c.rgb = mix(c.rgb, c.rgb * 1.08 + 0.02, g * m * 0.6);
	COLOR = vec4(c.rgb, c.a * smoothstep(0.02, 0.35, m));
}
