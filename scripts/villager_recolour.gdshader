shader_type spatial;
// Villager variation kit: Pip's toon fill (pip_toon.gdshader's bands) with the colours swapped per villager.
// A live 3D model can't use a mask sheet in screen space, so the regions come from two places instead:
//   fur and belly: keyed from the body's own texture (texels near `fur_key` are fur, pale low-saturation
//     ones are belly), so any Meshy texture works with no mask painted;
//   clothes: vertex colours that VillagerLook bakes once per body from the bone weights (torso, upper arm,
//     thigh, a height from hips to neck, and front or back), cut per villager by the outfit settings below.
// The colours come from palette textures (one row per colourway), picked per villager with instance
// uniforms, so every villager of a family shares one material.
render_mode unshaded, cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, hint_default_white;
// Rows of [fur, belly] for this family, and rows of [cloth main, cloth trim, hat] shared by everyone.
uniform sampler2D skin_palettes : source_color, filter_nearest;
uniform sampler2D cloth_palettes : source_color, filter_nearest;
// The body's own fur colour, and how far from it (in chroma) a texel still counts as fur.
uniform vec3 fur_key : source_color = vec3(0.44, 0.50, 0.44);
uniform float fur_reach = 0.22;
// Belly: texels brighter than this, with little colour. Texels darker than `keep_dark` (eyes, nostrils)
// keep their own colour.
uniform float belly_luma = 0.72;
uniform float keep_dark = 0.14;
// Same toon bands as pip_toon.gdshader.
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);
uniform float edge_mid = 0.0;
uniform float edge_lit = 0.3;
uniform vec3 tone_dark : source_color = vec3(0.58, 0.50, 0.55);
uniform vec3 tone_mid : source_color = vec3(0.80, 0.76, 0.78);
// Props (no baked regions): the whole prop takes one palette slot (2 cloth main, 3 trim, 4 hat).
uniform bool is_prop = false;
uniform int prop_slot = 4;
uniform float prop_amount = 0.85;
// The prop texture's middle brightness: texels this bright take the palette colour as it is.
uniform float prop_key = 0.35;

// Per villager. Rows < 0 leave the body's own colours.
instance uniform int skin_row = -1;
instance uniform int cloth_row = -1;
// Outfit: the band of the body it covers, from hips (0) to neck (1); below 0 runs down the thighs.
instance uniform float cloth_lo = 2.0;
instance uniform float cloth_hi = 2.0;
// 1 = covers the upper arms too. Front only: 1 = an apron or bib (the front half only).
instance uniform float sleeves = 0.0;
instance uniform float front_only = 0.0;
// Trim: a band this wide at the outfit's edges; a belt at this height (below -1 = none).
instance uniform float trim_width = 0.06;
instance uniform float belt_at = -2.0;

varying vec4 regions;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec2 chroma(vec3 c) {
	return c.rg / max(c.r + c.g + c.b, 0.001);
}

// A palette colour, carrying the texture's own light and dark (its luma against the key's).
vec3 shade_to(vec3 pal, float tex_l, float key_l) {
	return pal * clamp(tex_l / max(key_l, 0.05), 0.55, 1.35);
}

void vertex() {
	regions = COLOR;
}

void fragment() {
	vec3 tex = texture(base_tex, UV).rgb;
	vec3 col = tex;
	float l = luma(tex);
	if (is_prop) {
		if (cloth_row >= 0) {
			vec3 pal = texelFetch(cloth_palettes, ivec2(prop_slot - 2, cloth_row), 0).rgb;
			col = mix(tex, shade_to(pal, l, prop_key), prop_amount);
		}
	} else {
		if (skin_row >= 0 && l > keep_dark) {
			float sat = max(max(tex.r, tex.g), tex.b) - min(min(tex.r, tex.g), tex.b);
			float belly = smoothstep(belly_luma - 0.06, belly_luma + 0.04, l) * (1.0 - smoothstep(0.12, 0.25, sat));
			float fur = (1.0 - smoothstep(fur_reach * 0.5, fur_reach, distance(chroma(tex), chroma(fur_key)) * 4.0)) * (1.0 - belly);
			vec3 fur_pal = texelFetch(skin_palettes, ivec2(0, skin_row), 0).rgb;
			vec3 belly_pal = texelFetch(skin_palettes, ivec2(1, skin_row), 0).rgb;
			col = mix(col, shade_to(fur_pal, l, luma(fur_key)), fur);
			col = mix(col, shade_to(belly_pal, l, 0.85), belly);
		}
		if (cloth_row >= 0) {
			// regions: r torso and thighs, g upper arms, b height (hips 0, neck 1, stored as (h + 1) / 3), a front.
			float h = regions.b * 3.0 - 1.0;
			float body = clamp(regions.r + regions.g * sleeves, 0.0, 1.0);
			float band = smoothstep(cloth_lo - 0.02, cloth_lo + 0.02, h) * (1.0 - smoothstep(cloth_hi - 0.02, cloth_hi + 0.02, h));
			float front = mix(1.0, smoothstep(0.45, 0.6, regions.a), front_only);
			float cover = smoothstep(0.35, 0.6, body) * band * front;
			float edge = min(abs(h - cloth_lo), abs(h - cloth_hi));
			float trim = max(1.0 - smoothstep(trim_width * 0.8, trim_width, edge), 1.0 - smoothstep(trim_width * 0.4, trim_width * 0.6, abs(h - belt_at)));
			vec3 main_pal = texelFetch(cloth_palettes, ivec2(0, cloth_row), 0).rgb;
			vec3 trim_pal = texelFetch(cloth_palettes, ivec2(1, cloth_row), 0).rgb;
			// Cloth keeps a little of the fur's texture so it isn't flat.
			vec3 cloth = mix(main_pal, trim_pal, trim) * mix(1.0, clamp(l / 0.45, 0.8, 1.15), 0.5);
			col = mix(col, cloth, cover);
		}
	}
	vec3 lt = normalize((VIEW_MATRIX * vec4(-light_dir, 0.0)).xyz);
	float ndl = dot(normalize(NORMAL), lt);
	col *= ndl > edge_lit ? vec3(1.0) : (ndl > edge_mid ? tone_mid : tone_dark);
	ALBEDO = col;
}
