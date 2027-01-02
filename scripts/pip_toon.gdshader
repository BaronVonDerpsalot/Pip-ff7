shader_type spatial;
// Live 3D Pip's fill (trial): the sprite look's toon shading, rebuilt from pip_sketchtest.blend's
// sketch_body material. One sun, three hard tone bands, multiplied over his base colour (which has the
// lighter belly oval baked in). The watercolour blotch and paper grain are added later, in screen space
// (pip_ink.gdshader).
render_mode unshaded, cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 base_colour : source_color = vec4(1.0);
uniform bool use_texture = true;
// Props on the creature kit: their textures carry far finer detail than the painted bodies, so they read as cut out
// and pasted on. tex_soften reads a blurrier mip (0 = as is), and tex_levels steps the brightness into that many
// flat levels, as the bodies' paint does (0 = off).
uniform float tex_soften = 0.0;
uniform float tex_levels = 0.0;
// Contact shadows from props (KitCreature): each occluder is a sphere in world space (xyz centre, w radius).
// Where the way to the sun passes through one, the body takes its dark tone, softened at the sphere's edge.
uniform vec4 occluders[4];
// Each occluder's half size along the world axes: the seam's contact band hugs this box.
uniform vec3 occluder_half[4];
uniform int occluder_count = 0;
uniform float occluder_strength = 0.85;
// The contact band: how far out from a prop's box the body darkens (a share of its size), and how dark.
uniform float contact_reach = 0.35;
uniform float contact_strength = 0.9;
// Direction the sun's light travels, in world space (Blender's ToonSun, converted to Godot's axes).
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);
// Band edges on N·L and the bands' tints (Blender's constant colour ramp; edges set lower than its 0.22 and 0.55 by eye, since Blender's world light lifts its shading).
uniform float edge_mid = 0.0;
uniform float edge_lit = 0.3;
uniform vec3 tone_dark : source_color = vec3(0.58, 0.50, 0.55);
uniform vec3 tone_mid : source_color = vec3(0.80, 0.76, 0.78);
// Flat parts (the eyes) skip the bands.
uniform bool flat_tone = false;
// Creature kit states (KitCreature), all off by default so Pip is unchanged. inflate pushes the surface out
// along its normals in model units (the Clog bloated, or drained when negative; the hull takes the same value).
uniform float inflate = 0.0;
// A glow (the firefly's tail-light, Mistle): 0 = none, 1 = full. It lifts the bands and lightens toward
// glow_colour, over the whole body when glow_radius is 0, or fading out round glow_centre (model units).
uniform float glow = 0.0;
uniform vec3 glow_colour : source_color = vec3(0.85, 1.0, 0.45);
uniform vec3 glow_centre = vec3(0.0);
uniform float glow_radius = 0.0;
// Tint by area (creature kit, VillagerLook.tint_areas): the base texture's fur, belly and markings each take a
// colour of their own, carrying the texture's own light and dark. 0 = off, 1 = areas keyed from the texture
// (texels near fur_key are fur, pale low-saturation ones are belly, as the market crowd's recolour), 2 = areas
// from a mask painted on the model's UVs (red fur, green belly, blue markings).
uniform int area_mode = 0;
// 3 = as 2, for the clothes kit: every area's light and dark is read against fur_key, so a colour comes out the same in both renderers.
uniform sampler2D area_mask : hint_default_black, filter_linear;
uniform vec3 fur_key : source_color = vec3(0.44, 0.50, 0.44);
uniform float fur_reach = 0.22;
uniform float belly_luma = 0.72;
// Texels darker than this (eyes, nostrils, mouths) keep their own colour when keyed.
uniform float keep_dark = 0.14;
// The areas' colours; alpha is how far each goes (0 leaves the area as it is).
uniform vec4 fur_colour : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 belly_colour : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 marking_colour : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Shot silk (ClothesKit): the areas catch the light in pale gold, green and blue as they turn, with a few slow glints like a nebula pool's
// by day, only softer. 0 = off. Few are lit at once and they swing slowly: no fast flashing (docs/recipes/nebula-pools.md, "Flashing").
uniform float silk = 0.0;
// The eyes (KitEyes): centres in the model's rest pose, the way each looks, and their width. Each vertex
// carries its rest position in CUSTOM0 (KitEyes.bake), so the eyes are found on the surface whatever the
// bones do. Tint by area leaves them alone. Unused (eye_count 0) on Pip.
uniform int eye_count = 0;
uniform vec3 eye_at[2];
uniform vec3 eye_facing[2];
uniform float eye_size = 0.08;
// How far round each eye's centre counts as the eye, in eye widths.
uniform float eye_guard = 0.62;
// Hypnotised: a turning two-armed spiral drawn on each eye's surface (it used to float on cards in front of
// the eyes). 1 = full size, 0 = none; the swirl pops out by shrinking to 0.
uniform float swirl = 0.0;
uniform vec3 swirl_ink : source_color = vec3(0.52, 0.16, 0.82);
uniform vec3 swirl_paper : source_color = vec3(0.93, 0.88, 0.85);
// How soft the swirl's bands are (0 hard, about 0.5 a haze).
uniform float swirl_blur = 0.22;
// Whole turns a second, and how often the drawing updates (the line boil steps at about 8).
uniform float swirl_turns = 1.0;
uniform float swirl_steps = 12.0;
uniform float swirl_windings = 1.3;
// The swirl's width compared with the eye's.
uniform float swirl_width = 1.0;

// Anything below this height (world units, the ground is 0) isn't drawn: Pip sinking into the marsh
// (pip_live3d.gd's escalating idles). Far below the ground unless he's sinking.
uniform float ground_cut = -1000.0;

// Just above the cut he's wet with marsh water: darker and muddier.
uniform float wet_band = 0.09;
uniform vec3 wet_tint : source_color = vec3(0.45, 0.40, 0.30);

// The painting's light, for characters drawn straight into a shared 3D layer over the painting (the market crowd
// test), where there is no sprite for pip_light.gdshader to work on. Both 0 by default, so Pip is unchanged.
// light_map is Pip.make_light_map's blurred painting; the layer covers the painting, so SCREEN_UV is a UV on it.
uniform sampler2D light_map : filter_linear, repeat_disable, hint_default_white;
// How far toward the light (as pip_light's strength), and how much it changes from the feet up (its spread).
uniform float light_strength = 0.0;
uniform float light_spread = 0.35;
// Where this character's feet are, as a UV on the light map (set every frame by the crowd).
uniform vec2 feet_uv = vec2(0.5);
// The ground's colour reflected up onto the lower part of the body (pip_light's bounce), over body_height.
uniform float bounce = 0.0;
uniform float body_height = 1.0;

// NPC graphics levers (debug menu, Debug > NPC graphics; all off by default, so Pip and the existing NPCs are unchanged).
// Softness of the band edges (0 = hard, as Pip), texture saturation, normals blended toward the body's own rounded
// shape around flat_centre (model units), a soft rim light, a tint of the painting's light over everything, and
// a final grade (saturation, lift).
uniform float band_soft = 0.0;
uniform float tex_sat = 1.0;
// Hue turn in turns (0 to 1) and a brightness multiplier on the base texture, for variants of one body (creature kit).
uniform float hue_turn = 0.0;
uniform float tex_bright = 1.0;
uniform float flatten = 0.0;
uniform vec3 flat_centre = vec3(0.0, 0.5, 0.0);
uniform float rim = 0.0;
uniform float rim_power = 2.5;
// Above 0 the rim is a drawn edge instead of a soft one: it starts this far round the side (0 facing us, 1 edge on). TownEffects.
uniform float rim_step = 0.0;
uniform vec3 rim_colour : source_color = vec3(1.0, 0.92, 0.8);
uniform vec3 ambient_tint : source_color = vec3(1.0);
// Nearby coloured lights (fairy lights, lamps; scripts/fairy_lights.gd): Pip is unshaded, so the scene's real lights
// don't reach him. Up to 8 lights are passed in instead: xyz world position, w range in metres; colour rgb times energy.
// Each adds its colour over his painted colour where his surface faces it, with a soft toon edge (point_soft).
uniform int point_count = 0;
uniform vec4 point_pos[8];
uniform vec4 point_col[8];
uniform float point_soft = 0.18;
uniform float point_share = 1.0;   // how much of them this part takes: less on dark eyes, which they turn grey
uniform float ambient_mix = 0.0;
uniform float grade_sat = 1.0;
uniform float grade_lift = 0.0;

varying vec3 local_pos;
varying vec3 rest_pos;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// A colour carrying the texture's own light and dark (its luma against the key's), as the recolour does.
vec3 shade_to(vec3 c, float tex_l, float key_l) {
	return c * clamp(tex_l / max(key_l, 0.05), 0.55, 1.35);
}

// Whether this point is on an eye: within its radius, on the side it looks out of.
bool on_eye() {
	for (int i = 0; i < eye_count; i++) {
		vec3 d = rest_pos - eye_at[i];
		if (length(d) < eye_size * eye_guard && dot(d, eye_facing[i]) > -eye_size * 0.25) {
			return true;
		}
	}
	return false;
}

// The spiral on an eye, if this point is on one: alpha 1 where it's drawn. The point is put flat on the
// eye's face (seen straight on from where the eye looks), so the spiral wraps the eye like a decal.
// `under` is the paint beneath it: where that is a dark eyeball showing round the spiral, it goes violet too.
vec4 swirl_at(vec3 p, vec3 under) {
	for (int i = 0; i < eye_count; i++) {
		vec3 n = normalize(eye_facing[i]);
		vec3 d = p - eye_at[i];
		if (dot(d, n) < -eye_size * 0.25) {
			continue;
		}
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), n));
		vec3 up = cross(n, side);
		vec2 q = vec2(dot(d, side), dot(d, up)) / (eye_size * 0.5 * swirl_width * max(swirl, 0.001));
		q.x *= 1.08;   // an eye is a little taller than it is wide
		float turn = atan(q.y, q.x);
		// Its edge is drawn by hand, not with a compass, and it fades into the eye it is on.
		float r = length(q) * (1.0 + 0.045 * sin(turn * 3.0 + 0.7 + float(i) * 2.0) + 0.03 * sin(turn * 5.0 + 2.0));
		float ball_shows = (1.0 - smoothstep(0.26, 0.36, luma(under))) * (1.0 - smoothstep(1.9, 2.4, r));
		if (r > 1.0) {
			if (ball_shows > 0.0) {
				return vec4(swirl_ink * 0.34, ball_shows * 0.85 * step(0.999, swirl));
			}
			continue;
		}
		float t = floor(TIME * swirl_steps) / swirl_steps;
		float a = turn / TAU;
		float wound = pow(r, 0.8);   // the arms open out as they leave the middle
		float x = a * 2.0 - wound * swirl_windings * 2.0 + t * swirl_turns * 2.0;
		// A cosine wave sharpened by smoothstep: hard bands at swirl_blur 0, softer as it rises, and cheap.
		float wave = 0.5 + 0.5 * cos(TAU * x);
		float ink = smoothstep(0.42 - swirl_blur, 0.42 + swirl_blur, wave);
		ink = max(ink, 1.0 - smoothstep(0.10, 0.24, r));   // it all goes down a hole in the middle
		// The white of an eye, not paper: round, so it darkens to its edge, and in the shade of the lid at the top.
		float ball = smoothstep(0.35, 1.0, r);
		float lid = smoothstep(0.05, 0.95, q.y);
		vec3 white = swirl_paper * mix(vec3(1.0), swirl_ink * 0.75 + 0.30, clamp(ball * 0.75 + lid * 0.45, 0.0, 1.0));
		vec3 dark = swirl_ink * (1.0 - 0.45 * ball) * mix(0.55, 1.0, smoothstep(0.0, 0.45, r));
		vec3 col = mix(white, dark, ink);
		// One wet glint, which stays where it is while the rest goes round.
		float glint = 1.0 - smoothstep(0.10, 0.17, length((q - vec2(-0.30, 0.38)) * vec2(1.0, 1.25)));
		col = mix(col, vec3(1.0, 0.97, 0.94), glint * 0.9);
		float solid = 1.0 - smoothstep(0.80, 1.0, r);
		return vec4(mix(swirl_ink * 0.34, col, solid), max(solid, ball_shows * 0.85 * step(0.999, swirl)));
	}
	return vec4(0.0);
}

vec3 tint_areas(vec3 tex, vec2 uv) {
	float l = luma(tex);
	vec3 areas;
	if (area_mode >= 2) {
		areas = texture(area_mask, uv).rgb;
	} else {
		if (l < keep_dark) {
			return tex;
		}
		float sat = max(max(tex.r, tex.g), tex.b) - min(min(tex.r, tex.g), tex.b);
		float belly = smoothstep(belly_luma - 0.06, belly_luma + 0.04, l) * (1.0 - smoothstep(0.12, 0.25, sat));
		vec2 ch = tex.rg / max(tex.r + tex.g + tex.b, 0.001);
		vec2 key = fur_key.rg / max(fur_key.r + fur_key.g + fur_key.b, 0.001);
		float fur = (1.0 - smoothstep(fur_reach * 0.5, fur_reach, distance(ch, key) * 4.0)) * (1.0 - belly);
		areas = vec3(fur, belly, 0.0);
	}
	vec3 col = tex;
	col = mix(col, shade_to(fur_colour.rgb, l, luma(fur_key)), areas.r * fur_colour.a);
	float key = luma(fur_key);
	col = mix(col, shade_to(belly_colour.rgb, l, area_mode == 3 ? key : 0.85), areas.g * belly_colour.a);
	col = mix(col, shade_to(marking_colour.rgb, l, area_mode == 3 ? key : 0.5), areas.b * marking_colour.a);
	return col;
}
varying float world_y;
varying vec3 world_pos;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// One small four-pointed glint to a square of cloth, lit only while the view of it is right.
float glint(vec2 p, vec3 look) {
	vec2 cell = floor(p);
	float a = hash21(cell);
	float swing = sin(dot(look.xz, vec2(cos(a * 6.283), sin(a * 6.283))) * 3.2 + look.y * 3.0 * a + TIME * (0.35 + 0.4 * fract(a * 7.0)) + a * 400.0);
	vec2 d = abs(fract(p) - 0.3 - 0.4 * vec2(fract(a * 31.0), fract(a * 57.0)));
	float star = max(1.0 - length(d) * 7.0, 0.0) + 0.7 * max(1.0 - d.x * 30.0 - d.y * 3.6, 0.0) + 0.7 * max(1.0 - d.y * 30.0 - d.x * 3.6, 0.0);
	return smoothstep(0.90, 1.0, swing) * min(star, 1.0);
}

// What silk adds to cloth of colour c: a pale sheen that slides over it as it or you turn, and the glints. No purple: that is the murk's.
vec3 shot_silk(vec3 c, vec2 uv, vec3 wn, vec3 look, vec3 lit_by) {
	float face = clamp(dot(wn, -look), 0.0, 1.0);
	float slide = face * 2.2 + dot(wn.xz, vec2(0.9, 0.5)) + world_pos.y * 0.7 + TIME * 0.05;
	float w = fract(slide) * 3.0;
	const vec3 GOLD = vec3(1.0, 0.86, 0.52);
	const vec3 GREEN = vec3(0.56, 1.0, 0.78);
	const vec3 SKY = vec3(0.60, 0.88, 1.0);
	vec3 film = w < 1.0 ? mix(GOLD, GREEN, smoothstep(0.2, 0.8, w)) : (w < 2.0 ? mix(GREEN, SKY, smoothstep(0.2, 0.8, w - 1.0)) : mix(SKY, GOLD, smoothstep(0.2, 0.8, w - 2.0)));
	vec3 h = normalize(-normalize(light_dir) - look);
	float fold = pow(clamp(dot(wn, h), 0.0, 1.0), 9.0);            // the long soft light down a fold
	float edge = pow(1.0 - face, 2.0);
	vec3 more = (c * 0.55 + 0.16) * film * (fold * 0.75 + edge * 0.45);
	vec2 split = look.xz * 0.10;                                    // red, green and blue part a little, as the pools' do
	vec2 p = uv * 44.0;
	more += vec3(glint(p - split, look), glint(p, look), glint(p + split, look)) * 0.6;
	return more * lit_by;
}

void vertex() {
	VERTEX += normalize(NORMAL) * inflate;
	local_pos = VERTEX;
	rest_pos = eye_count > 0 ? CUSTOM0.xyz : vec3(0.0);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_y = world_pos.y;
}

// How much of the sun the props block at a point (0 none, 1 fully).
float prop_shadow(vec3 p) {
	float shade = 0.0;
	vec3 to_sun = -normalize(light_dir);
	for (int i = 0; i < occluder_count; i++) {
		vec3 v = occluders[i].xyz - p;
		float t = dot(v, to_sun);
		if (t <= 0.0) {
			continue;
		}
		float d = length(v - to_sun * t);
		float r = occluders[i].w;
		shade = max(shade, 1.0 - smoothstep(r * 0.55, r * 1.05, d));
	}
	return shade;
}

// How much a point sits right against a prop (1 touching, 0 clear): a tight dark band along the seam, whatever
// the light, which is what makes a prop look as if it rests on the body.
float prop_contact(vec3 p) {
	float touch = 0.0;
	for (int i = 0; i < occluder_count; i++) {
		vec3 q = (p - occluders[i].xyz) / max(occluder_half[i], vec3(0.001));
		float e = length(q);
		touch = max(touch, 1.0 - smoothstep(1.0, 1.0 + contact_reach, e));
	}
	return touch;
}

void fragment() {
	if (world_y < ground_cut) {
		discard;
	}
	vec3 col = base_colour.rgb;
	if (use_texture) {
		vec3 tex = tex_soften > 0.0 ? texture(base_tex, UV, tex_soften).rgb : texture(base_tex, UV).rgb;
		if (tex_levels > 0.0) {
			float l = max(luma(tex), 0.001);
			tex *= (floor(l * tex_levels + 0.5) / tex_levels) / l;
		}
		if (tex_sat != 1.0) {
			tex = mix(vec3(luma(tex)), tex, tex_sat);
		}
		if (hue_turn != 0.0) {
			// Rotate the colour round the grey axis (keeps brightness roughly, moves the hue).
			float a = hue_turn * 6.2831853;
			float c = cos(a);
			float sn = sin(a);
			vec3 k = vec3(0.57735);
			tex = tex * c + cross(k, tex) * sn + k * dot(k, tex) * (1.0 - c);
			tex = max(tex, vec3(0.0));
		}
		tex *= tex_bright;
		col *= area_mode > 0 && !on_eye() ? tint_areas(tex, UV) : tex;
	}
	vec3 albedo_in = col;
	vec3 lit = vec3(1.0);
	vec3 shade_n = normalize(NORMAL);
	if (flatten > 0.0) {
		vec3 round_n = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * normalize(local_pos - flat_centre));
		shade_n = normalize(mix(shade_n, round_n, flatten));
	}
	if (!flat_tone) {
		vec3 l = normalize((VIEW_MATRIX * vec4(-light_dir, 0.0)).xyz);
		float ndl = dot(shade_n, l);
		vec3 tone;
		if (band_soft > 0.0) {
			tone = mix(tone_dark, tone_mid, smoothstep(edge_mid - band_soft, edge_mid + band_soft, ndl));
			tone = mix(tone, vec3(1.0), smoothstep(edge_lit - band_soft, edge_lit + band_soft, ndl));
		} else {
			tone = ndl > edge_lit ? vec3(1.0) : (ndl > edge_mid ? tone_mid : tone_dark);
		}
		col *= tone;
		lit = tone;
		if (rim > 0.0) {
			float f = pow(1.0 - clamp(dot(shade_n, vec3(0.0, 0.0, 1.0)), 0.0, 1.0), rim_power);
			if (rim_step > 0.0) {
				float round_side = 1.0 - clamp(shade_n.z, 0.0, 1.0);
				f = smoothstep(rim_step - 0.05, rim_step + 0.05, round_side);
			}
			f *= smoothstep(-0.3, 0.4, ndl);
			col = mix(col, col + rim_colour * 0.35, f * rim);
		}
	}
	if (silk > 0.0) {
		vec3 on = texture(area_mask, UV).rgb;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(shade_n, 0.0)).xyz);
		col += shot_silk(albedo_in, UV, wn, normalize(world_pos - CAMERA_POSITION_WORLD), lit) * silk * max(on.r, max(on.g, on.b));
	}
	if (occluder_count > 0) {
		float dark = max(prop_shadow(world_pos) * occluder_strength, prop_contact(world_pos) * contact_strength);
		col *= mix(vec3(1.0), tone_dark * tone_dark, dark);
	}
	if (glow > 0.0) {
		float g = glow;
		if (glow_radius > 0.0) {
			g *= 1.0 - smoothstep(glow_radius * 0.35, glow_radius, distance(local_pos, glow_centre));
		}
		col = mix(col, glow_colour + col * 0.35, g);
	}
	if (swirl > 0.0 && eye_count > 0) {
		// Half in the light the rest of him is in, so that it belongs to him and still shows in the shade.
		vec4 sw = swirl_at(rest_pos, albedo_in);
		sw.rgb *= mix(vec3(1.0), lit, 0.5);
		col = mix(col, sw.rgb, sw.a);
	}
	if (world_y < ground_cut + wet_band) {
		col *= wet_tint;
	}
	if (light_strength > 0.0 || bounce > 0.0) {
		vec3 at_feet = texture(light_map, feet_uv).rgb;
		vec3 light = mix(at_feet, texture(light_map, SCREEN_UV).rgb, light_spread);
		col *= mix(vec3(1.0), light, light_strength);
		vec3 ground = at_feet / max(dot(at_feet, vec3(0.333)), 0.001);
		float low = 1.0 - smoothstep(0.1, 0.55, world_y / body_height);
		col *= mix(vec3(1.0), ground, bounce * low * 0.6);
	}
	if (ambient_mix > 0.0) {
		col *= mix(vec3(1.0), ambient_tint, ambient_mix);
	}
	if (point_count > 0) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(shade_n, 0.0)).xyz);
		vec3 add = vec3(0.0);
		for (int i = 0; i < point_count; i++) {
			vec3 d = point_pos[i].xyz - world_pos;
			float dist = length(d);
			float fall = clamp(1.0 - dist / max(point_pos[i].w, 0.01), 0.0, 1.0);
			float face = smoothstep(-point_soft, point_soft, dot(wn, d / max(dist, 0.001)));
			add += point_col[i].rgb * fall * fall * face;
		}
		// half his own colour, half a pale grey, so a blue light still reads blue on his warm fur
		col += mix(albedo_in, vec3(0.62), 0.5) * add * point_share;
	}
	if (grade_sat != 1.0 || grade_lift != 0.0) {
		col = mix(vec3(luma(col)), col, grade_sat) + grade_lift;
	}
	ALBEDO = col;
}
