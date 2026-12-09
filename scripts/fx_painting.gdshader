shader_type canvas_item;
// Effects painted into the moving painting itself (scripts/screen_fx.gd adds this layer on top of the Loop's
// plate and sway pieces), so the Occ_ and depth shapes that draw the painting over Pip carry them too:
//   gust sheen   a brighter wave rolling through the grass with the wind gust that bends the reeds
//   sparkle      sharp twinkles where the sun catches the ponds
//   mist         a low mist lying over the far water and hollows, drifting slowly
#include "res://scripts/fx_common.gdshaderinc"

uniform sampler2D water_mask : filter_linear, hint_default_black;  // the ponds (the Loop's pond_mask)

uniform float sparkle = 0.0;            // 0 = off
uniform float sparkle_cell = 16.0;      // pixels between possible sparkles
uniform float sparkle_rate = 1.4;       // twinkles per sparkle spot per second, roughly

uniform float rain = 0.0;               // 0 = off: rain rings on the water
uniform float mist = 0.0;               // 0 = off, 1 = thick
uniform vec3 mist_colour : source_color = vec3(0.9, 0.95, 1.0);
uniform float mist_far = 0.5;           // mist starts thinning out from here toward the viewer (nearness)

// The wind gust (screen_fx.gd sets the same values on every sway piece, so they bend as it passes).
uniform float gust = 0.0;               // 0 = off
uniform float gust_period = 9.0;        // seconds between gusts
uniform float gust_speed = 520.0;       // pixels per second the gust front travels
uniform float gust_width = 260.0;       // pixels: how wide the front is
uniform vec2 gust_dir = vec2(1.0, 0.25);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// How much of the gust front is at screen pixel p now (0..1). Shared formula with motion_sway.gdshader.
float gust_at(vec2 p) {
	vec2 d = normalize(gust_dir);
	float along = dot(p, d);
	float span = dot(painting_size, abs(d)) + gust_width * 4.0;
	float front = mod(TIME, gust_period) * gust_speed - gust_width * 2.0;
	return exp(-pow((along - front) / gust_width, 2.0)) * step(front, span);
}

void fragment() {
	vec2 p = world;
	vec2 uv = p / painting_size;
	vec3 base = texture(painting, uv).rgb;
	float near = fx_near(p);
	float ground = 1.0 - fx_sky(p);
	vec4 o = vec4(0.0);

	if (gust > 0.0) {
		// Grass: greener than it is red or blue, and on the ground (not sky).
		float green = smoothstep(0.02, 0.12, base.g - max(base.r, base.b) * 0.9) * ground;
		float streak = fx_noise(vec2(p.x * 0.02, p.y * 0.25));
		float g = gust_at(p) * green * (0.5 + streak) * gust;
		o = vec4(vec3(1.0, 1.0, 0.8), g * 0.22);
	}

	float w = texture(water_mask, uv).r;
	if (sparkle > 0.0 && w > 0.0) {
		vec2 cell = floor(p / sparkle_cell);
		vec2 centre = (cell + 0.2 + 0.6 * vec2(fx_hash(cell), fx_hash(cell + 7.1))) * sparkle_cell;
		float phase = TIME * sparkle_rate * (0.6 + fx_hash(cell + 3.3)) + fx_hash(cell + 9.9) * 10.0;
		float life = fract(phase);
		float on = step(0.7, fx_hash(cell + floor(phase)));   // only some spots each time
		vec2 d = abs(p - centre);
		float star = max(exp(-d.x * 1.1) * exp(-d.y * 0.45), exp(-d.y * 1.1) * exp(-d.x * 0.45)) + exp(-length(d) * 0.6);  // a 4-point glint
		float bright = smoothstep(0.35, 0.75, dot(base, vec3(0.3, 0.5, 0.2)));  // where the water is lit
		float s = star * sin(life * 3.1416) * on * bright * w * sparkle;
		s = smoothstep(0.06, 0.5, s);  // drops the faint tails of the arms, which read as streaks
		o.rgb = mix(o.rgb, vec3(1.0, 0.97, 0.86), s);
		o.a = max(o.a, s);
	}

	if (rain > 0.0 && w > 0.0) {
		// Many small rings, each spot hit over and over at its own moment.
		float rings = 0.0;
		float cellsz = 22.0;
		vec2 cell = floor(p / cellsz);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = cell + vec2(float(i), float(j));
				vec2 centre = (c + vec2(fx_hash(c), fx_hash(c + 5.1))) * cellsz;
				float life = fract(TIME * 1.3 + fx_hash(c + 2.7));
				vec2 dd = (p - centre) * vec2(1.0, 2.4);  // squashed: lying on the water
				float crest = exp(-pow((length(dd) - life * 14.0) / 1.2, 2.0)) * (1.0 - life);
				rings += crest;
			}
		}
		float r = clamp(rings * w * rain, 0.0, 1.0) * 0.6;
		o.rgb = mix(o.rgb, vec3(0.92, 0.95, 1.0), r / max(o.a + r, 0.001));
		o.a = o.a + r * (1.0 - o.a);
	}

	if (mist > 0.0) {
		near = fx_near_soft(p);
		vec2 g = fx_ground(p, near);
		float n = fx_fbm(g * vec2(3.0, 5.0) + vec2(TIME * 0.035, TIME * 0.01));
		float band = ground * (1.0 - smoothstep(mist_far * 0.4, mist_far, near));
		float low = 0.55 + 0.9 * w;  // it settles thicker over the water
		float m = clamp(band * low * smoothstep(0.3, 0.7, n) * mist, 0.0, 0.85);
		o.rgb = mix(o.rgb, mist_colour, m / max(o.a + m, 0.001));
		o.a = o.a + m * (1.0 - o.a);
	}
	COLOR = o;
}
