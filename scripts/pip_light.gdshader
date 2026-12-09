shader_type canvas_item;
// Tints Pip toward the screen's light where he stands. light_map is a tiny, heavily
// blurred copy of the painting (made by pip.gd), divided by its own average brightness,
// so a pixel of 1.0 is the screen's average light: Pip is warmer and brighter in sun,
// darker and greener in shade, and takes on the screen's colour cast.

uniform sampler2D light_map : filter_linear, repeat_disable;
// Turns a canvas position into light-map UV: uv = (pos - origin) / size.
uniform vec2 map_origin = vec2(0.0);
uniform vec2 map_size = vec2(1920.0, 1080.0);
// Pip's feet, in canvas pixels: the light there sets his overall tint.
uniform vec2 feet = vec2(960.0, 540.0);
// How far toward the light he goes (0 = untouched, 1 = fully lit by it).
uniform float strength : hint_range(0.0, 1.0) = 0.5;
// How much the light changes across his own body, from feet to head (0 = one tint).
uniform float spread : hint_range(0.0, 1.0) = 0.35;

// Trial effects (scripts/screen_fx.gd, "Characters in the painting"); all 0 leaves the shader as it was.
// sun_rim: a thin bright edge on the side facing the painting's sun, in the light's colour there.
uniform float sun_rim : hint_range(0.0, 1.0) = 0.0;
uniform vec2 sun_dir = vec2(0.15, -0.4);       // screen direction toward the sun (against the shadow)
// bounce: the ground's colour reflected up onto the lower half of the body.
uniform float bounce : hint_range(0.0, 1.0) = 0.0;
// painterly: a Kuwahara filter, radius in pixels, that flattens the model into brush-like patches (0 = off).
uniform int painterly : hint_range(0, 6) = 0;

varying vec2 canvas_pos;

void vertex() {
	canvas_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Kuwahara: of the four squares around the pixel, the mean colour of the one that varies least.
vec4 kuwahara(sampler2D tex, vec2 uv, vec2 px, int r) {
	vec3 best = vec3(0.0);
	float best_var = 1e9;
	float alpha = texture(tex, uv).a;
	for (int q = 0; q < 4; q++) {
		vec2 dir = vec2(q % 2 == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
		vec3 sum = vec3(0.0);
		vec3 sum2 = vec3(0.0);
		float n = 0.0;
		for (int j = 0; j <= r; j++) {
			for (int i = 0; i <= r; i++) {
				vec4 c = texture(tex, uv + dir * vec2(float(i), float(j)) * px);
				if (c.a < 0.5) {
					continue;  // the transparent surround isn't part of him
				}
				sum += c.rgb;
				sum2 += c.rgb * c.rgb;
				n += 1.0;
			}
		}
		if (n > 0.0) {
			vec3 m = sum / n;
			vec3 v = sum2 / n - m * m;
			float var = v.r + v.g + v.b;
			if (var < best_var) {
				best_var = var;
				best = m;
			}
		}
	}
	return vec4(best, alpha);
}

void fragment() {
	// COLOR already holds the frame's pixel times modulate (the gait flash).
	vec4 col = COLOR;
	if (painterly > 0 && col.a > 0.0) {
		vec4 k = kuwahara(TEXTURE, UV, TEXTURE_PIXEL_SIZE, painterly);
		vec3 modulate = clamp(COLOR.rgb / max(texture(TEXTURE, UV).rgb, vec3(0.02)), vec3(0.0), vec3(2.0));
		col.rgb = k.rgb * modulate;  // keeps the gait flash
	}
	vec3 at_feet = texture(light_map, (feet - map_origin) / map_size).rgb;
	vec3 here = texture(light_map, (canvas_pos - map_origin) / map_size).rgb;
	vec3 light = mix(at_feet, here, spread);
	col.rgb *= mix(vec3(1.0), light, strength);
	if (bounce > 0.0) {
		// The ground's own hue (its light, with the brightness taken out), strongest at the feet.
		vec3 ground = at_feet / max(dot(at_feet, vec3(0.333)), 0.001);
		float low = smoothstep(0.45, 0.9, UV.y);
		col.rgb *= mix(vec3(1.0), ground, bounce * low * 0.6);
	}
	if (sun_rim > 0.0 && col.a > 0.5) {
		// Lit edge: this pixel is solid, the one a few pixels toward the sun isn't.
		vec2 d = normalize(sun_dir) * TEXTURE_PIXEL_SIZE * 3.0;
		float open = 1.0 - texture(TEXTURE, UV + d).a;
		float open2 = 1.0 - texture(TEXTURE, UV + d * 0.5).a;
		float edge = max(open, open2 * 0.6);
		vec3 sun = max(light, vec3(1.0)) * vec3(1.0, 0.93, 0.78);
		col.rgb = mix(col.rgb, sun * 1.15, edge * sun_rim * 0.8);
	}
	COLOR = col;
}
