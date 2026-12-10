shader_type canvas_item;

// A cut-out that sways in the breeze (reeds, grass, fronds), pinned at its bottom edge.
// The sprite's texture is padded by a few pixels on each side so the sway never runs off its edge.
// Motion is three slow waves at unrelated speeds (so it never visibly repeats) under a gust strength that
// rises and falls on its own. Set by tools/motion_to_game.gd; tune per piece in the inspector.
uniform float amp = 5.0;        // pixels the tips move at most
uniform float speed = 0.22;     // main sway cycles per second
uniform float stiffness = 1.8;  // higher keeps more of the stem still; motion grows as height^stiffness
uniform float phase = 0.0;      // offsets this piece so neighbours don't move in step
uniform float lean = 0.3;       // share of amp the piece leans downwind on average
uniform float gustiness = 0.6;  // 0 = steady breeze, 1 = gusts from near calm to full
uniform bool hang = false;      // pinned at the top edge instead (willow fronds, vines)
uniform float glint = 0.0;      // leaves catching the light as they turn: brightness flicker, 0 = none, 0.08 = clear
// Depth mode (scripts/depth_occluder.gd): draws the screen's depth map through the swaying shape instead of
// the piece's own colours, so the depth moves with it. piece_pos is the piece's position on the screen.
uniform bool depth_mode = false;
uniform sampler2D depth_map : filter_nearest;
uniform vec2 piece_pos = vec2(0.0);
// Leaning away from someone walking past (scripts/lean_away.gd sets these; push_amp 0 = off, as by default).
// push_at is their feet on the screen. A stem leans away from them when they are beside its root, most at
// about push_radius from them, and not at all right under them or far off.
uniform float push_amp = 0.0;
uniform vec2 push_at = vec2(-10000.0);
uniform float push_radius = 90.0;
// A wind gust rolling across the whole screen (scripts/screen_fx.gd sets these on every piece, with piece_pos,
// and draws the same front as a sheen through the grass): each piece bends further downwind as it passes.
// gust 0 (the default) leaves the sway exactly as it was.
uniform float gust = 0.0;
uniform float gust_period = 9.0;
uniform float gust_speed = 520.0;
uniform float gust_width = 260.0;
uniform vec2 gust_dir = vec2(1.0, 0.25);
uniform vec2 gust_screen = vec2(1920.0, 1080.0);

float hash(float n) { return fract(sin(n) * 43758.5453); }

// Smooth 1D value noise, 0..1.
float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

// How much of the gust front is at screen pixel p now (0..1). Same formula as fx_painting.gdshader's gust_at.
float gust_front(vec2 p) {
	vec2 d = normalize(gust_dir);
	float along = dot(p, d);
	float span = dot(gust_screen, abs(d)) + gust_width * 4.0;
	float front = mod(TIME, gust_period) * gust_speed - gust_width * 2.0;
	return exp(-pow((along - front) / gust_width, 2.0)) * step(front, span);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float h = clamp(hang ? UV.y : 1.0 - UV.y, 0.0, 1.0);  // 0 at the root, 1 at the free end
	float w = pow(h, stiffness);
	float x = UV.x / px.x;                   // pixels across the piece
	float t = TIME * speed * 6.2832;
	// Columns further right lag a little, so a clump moves as a wave rather than a block.
	float lag = x * 0.003;
	float s = 0.55 * sin(t + phase - lag)
		+ 0.30 * sin(t * 0.61 + phase * 1.9 - lag * 1.4)
		+ 0.15 * sin(t * 1.73 + phase * 0.7 - lag * 3.0);
	float breeze = mix(1.0, noise(TIME * 0.12 + phase * 3.1) * 1.4, gustiness);
	float dx = amp * w * (lean + (1.0 - lean) * s) * breeze;
	if (push_amp > 0.0 && !hang) {
		vec2 size = 1.0 / px;
		float col = piece_pos.x + x - push_at.x;            // this column's distance from their feet, across
		// Up and down: full strength while their feet are level with the lower half of the piece (where its
		// roots are), falling off above and below that.
		float dy = max(max(piece_pos.y + size.y * 0.5 - push_at.y, push_at.y - piece_pos.y - size.y - 10.0), 0.0);
		float across = col / push_radius;
		float near = exp(-dy * dy / (push_radius * push_radius * 0.5));
		// Zero right at them, most a little to each side, gone further out: a parting.
		dx += push_amp * w * across * 1.65 * exp(-across * across) * near;
	}
	if (gust > 0.0) {
		// Hanging fronds get less: pushed far, they uncover the plate's guess at what's behind them.
		dx += amp * w * (hang ? 0.3 : 0.6) * sign(gust_dir.x) * gust_front(piece_pos + UV / px) * gust;
		dx = clamp(dx, -1.1 * amp, 1.1 * amp);  // the pieces are padded by about 1.3 x amp
	}
	vec2 uv = UV - vec2(dx * px.x, 0.0);
	if (depth_mode) {
		// Hard edge: blending two packed depths would make a third, wrong one.
		float a = step(0.5, texture(TEXTURE, uv).a);
		COLOR = vec4(texture(depth_map, (piece_pos + uv / px) / vec2(textureSize(depth_map, 0))).rgb, a);
	} else {
		COLOR = texture(TEXTURE, uv);
		if (glint > 0.0) {
			// Patches about 30 px across brighten and dim slowly, faster in a gust, like leaves turning over.
			vec2 p = uv / px / 30.0 + vec2(phase * 7.0, phase * 3.0);
			float n = mix(noise(p.x + TIME * 0.35 * gust + floor(p.y) * 17.0), noise(p.x + TIME * 0.35 * gust + floor(p.y + 1.0) * 17.0), smoothstep(0.0, 1.0, fract(p.y)));
			COLOR.rgb *= 1.0 + glint * (n - 0.5) * 2.0;
		}
	}
}
