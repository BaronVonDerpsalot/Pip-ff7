shader_type canvas_item;
// The road out of Wickwater at night (scripts/ending.gd): the daytime painting turned to moonlight, with its own colours
// coming back, warm, wherever a lamp is lit. One painting, so the lamps really light what they stand on.

const int LAMPS = 16;
/** x and y on the painting (0 to 1), how far the light reaches (in painting heights), how lit it is (0 to 1). */
uniform vec4 lamps[LAMPS];
uniform float aspect = 1.7778;
/** 1: the whole scene, 0: black. */
uniform float level = 1.0;

void fragment() {
	vec3 day = texture(TEXTURE, UV).rgb;
	float grey = dot(day, vec3(0.299, 0.587, 0.114));
	// Moonlight: deep blue overhead, a last bit of plum along the horizon.
	float horizon = exp(-pow((UV.y - 0.26) / 0.13, 2.0));
	vec3 moon = mix(vec3(0.15, 0.20, 0.46), vec3(0.46, 0.27, 0.50), horizon * 0.75);
	vec3 night = mix(vec3(grey), day, 0.35) * moon;
	float light = 0.0;
	for (int i = 0; i < LAMPS; i++) {
		vec2 d = (UV - lamps[i].xy) * vec2(aspect, 1.0);
		light += lamps[i].w * exp(-dot(d, d) / max(lamps[i].z * lamps[i].z, 0.00001));
	}
	light = 1.0 - exp(-light * 1.3);
	light *= smoothstep(0.25, 0.30, UV.y);  // lamps don't reach the sky
	vec3 lit = day * vec3(1.18, 0.80, 0.44);
	COLOR = vec4((night + lit * light) * level, 1.0);
}
