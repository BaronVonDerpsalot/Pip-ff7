shader_type canvas_item;
// What a fart does to the light (fart_ripple.gd): hot air that wavers where the cloud is, and a round wave of bent light that rolls out from
// it, hard and split into colours for a big one. It bends the finished 3D picture, so water, haze and the cloud itself bend too.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform mat3 eye;                 // the camera's basis
uniform vec2 lens;                // how far a ray at the picture's edge leans over, per metre ahead (x, y)
uniform vec3 from_eye;            // from the camera to where it went off, in metres
uniform float clock = 0.0;
uniform float haze = 0.0;         // how far the hot air bends the light, in metres where it hangs
uniform float haze_wide = 1.5;    // metres
uniform vec4 waves[2];            // per wave: how far out it is, how wide, how far it bends the light (metres all), how much it shines
uniform float split = 0.0;        // how far apart the colours go in a wave, as a share of the bend
uniform vec4 him = vec4(0.0);     // Pip, when he stands in front of the hot air: middle (share of the view) and half his size; 0 wide for not

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// where this spot's line of sight passes the middle, seen flat on: metres right and up of it
	vec2 flat_ = (SCREEN_UV * 2.0 - 1.0) * vec2(1.0, -1.0) * lens;
	vec3 mid = from_eye * eye;    // in the camera's own axes
	float ahead = -mid.z;
	vec3 ray = normalize(vec3(flat_, -1.0));
	vec3 off = ray * dot(ray, mid) - mid;
	float d = length(off);
	vec2 away = off.xy / max(length(off.xy), 0.001);

	vec2 bend = vec2(0.0);        // in metres at the middle's distance
	float shine = 0.0;
	float in_wave = 0.0;
	for (int i = 0; i < 2; i++) {
		float x = (d - waves[i].x) / max(waves[i].y, 0.01);
		float hump = exp(-x * x);
		bend -= away * hump * waves[i].z;
		in_wave = max(in_wave, hump);
		shine += waves[i].w * hump * (0.35 - x);   // lit in front of the crest, dark behind it
	}
	if (haze > 0.0) {
		vec2 p = off.xy - vec2(0.0, haze_wide * 0.25);
		float ragged = 0.75 + 0.25 * noise(vec2(atan(p.y, p.x) * 1.5, clock * 0.5));
		float body = 1.0 - smoothstep(0.3, 1.0, length(p * vec2(1.0, 0.85)) / (haze_wide * ragged));
		vec2 gone = (SCREEN_UV - him.xy) / max(him.zw, vec2(0.0001));
		body *= him.z > 0.0 ? smoothstep(0.7, 1.3, length(gone)) : 1.0;
		vec2 big = off.xy * 2.6 - vec2(0.0, clock * 2.4);
		vec2 small = off.xy * 6.5 - vec2(0.0, clock * 5.0);
		bend += (vec2(noise(big) - 0.5, noise(big + 9.2) - 0.5) * 1.5 + vec2(noise(small) - 0.5, noise(small + 4.7) - 0.5) * 0.7) * body * haze;
	}
	vec2 to_uv = vec2(0.5, -0.5) / (lens * max(ahead, 0.5));
	vec2 uv = SCREEN_UV + bend * to_uv;
	vec3 c = texture(screen_tex, uv).rgb;
	if (split > 0.0 && in_wave > 0.01) {
		c.r = texture(screen_tex, SCREEN_UV + bend * (1.0 + split) * to_uv).r;
		c.b = texture(screen_tex, SCREEN_UV + bend * (1.0 - split) * to_uv).b;
	}
	COLOR = vec4(clamp(c * (1.0 + shine), 0.0, 1.0), 1.0);
}
