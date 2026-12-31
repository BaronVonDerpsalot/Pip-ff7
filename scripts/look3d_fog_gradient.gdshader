// SOURCE: https://godotshaders.com/shader/distance-gradient-fog-4-3/ (used by scripts/look3d_atmosphere.gd; see docs/research/godotshaders-shortlist.md)
shader_type spatial;
// depth_draw_never: the quad sits at the far plane; writing that depth would make later (transparent) draws, such as
// labels and door beams, fail against it or show through walls.
render_mode unshaded, cull_disabled, depth_draw_never;
// PORT (Compatibility): GL depth is 0..1 and NDC z is depth*2-1, where Forward+ uses depth as NDC z directly.
float gl_ndc_z(float d) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return d * 2.0 - 1.0;
#else
	return d;
#endif
}

// The haze is mixed in display (sRGB) space in both renderers. Compatibility hands this shader the picture that way and shows
// what it returns; Forward+ works in linear light, where the same mix comes out far paler (THE-240), so convert there and back.
vec3 to_display(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	c = max(c, vec3(0.0));
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
#endif
}

vec3 from_display(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_linear;
// repeat_disable: with the default repeat, a lookup at 0 (everything nearer than fog_near) blends in the far, opaque
// end of the gradient and hazed the whole picture grey-white at close range (Pip's camera pulled in).
uniform sampler2D gradient : filter_linear, repeat_disable;

uniform float fog_strength : hint_range(0.0, 1.0) = 1.0;
uniform float fog_amount : hint_range(0.0, 1.0) = 0.15;
uniform float fog_near = 1.0;
uniform float fog_far = 150.0;
uniform float clear_sky : hint_range(0.0, 1.0) = 0.0; // 1 keeps the haze off the sky but for its foot, so Tidesend's stars aren't veiled (town_dusk.gd)

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    vec4 original = texture(SCREEN_TEXTURE, SCREEN_UV);
    float raw_depth = texture(DEPTH_TEXTURE, SCREEN_UV).x;

    vec4 clip = vec4(SCREEN_UV * 2.0 - 1.0, gl_ndc_z(raw_depth), 1.0);
    vec4 view = INV_PROJECTION_MATRIX * clip;
    view /= view.w;
    float linear_depth = -view.z;

   
    float fog_factor = clamp((linear_depth - fog_near) / (fog_far - fog_near), 0.0, 1.0);
    fog_factor *= fog_amount;
    if (clear_sky > 0.0 && raw_depth < 0.0000001) { // nothing there but sky
        float high = normalize(mat3(INV_VIEW_MATRIX) * view.xyz).y;
        fog_factor *= 1.0 - clear_sky * smoothstep(0.0, 0.16, high);
    }

   
    vec4 fog_color = texture(gradient, vec2(fog_factor, 0.0));

    
    vec3 final_color = mix(to_display(original.rgb), fog_color.rgb, fog_color.a * fog_strength);
    ALBEDO = from_display(final_color);
}
