// What VillageWater (village_water.gd, THE-320) puts on the ponds and the lake: the rings Pip leaves, and after dark the lamps and the
// moon shining on the water. Paint, not light. Both counts are 0 on Low.

uniform vec4 rings[12];      // x, z in world metres, age in seconds, size (1 his feet, 4 a fart)
uniform int ring_count = 0;
uniform vec4 lamps[8];       // where each shines from in world metres, and how wide it is
uniform vec4 lamp_tints[8];  // its colour (linear), and how strong
uniform int lamp_count = 0;

// Light on the crest of each ring and dark in the trough behind it, -1 to 1.
float ring_waves(vec2 at) {
	float sum = 0.0;
	for (int k = 0; k < ring_count; k++) {
		float size = rings[k].w;
		float age = rings[k].z;
		float fade = max(0.0, 1.0 - age / (0.9 + 0.9 * size));
		float width = 0.035 + 0.045 * size;
		float d = length(at - rings[k].xy);
		float front = age * (0.35 + 0.5 * size);
		for (int j = 0; j < 3; j++) {
			float r = front - float(j) * width * 4.5;
			if (r > 0.0) {
				float off = (d - r) / width;
				float behind = off + 2.0;
				sum += (exp(-off * off) - 0.5 * exp(-behind * behind)) * fade * (1.0 - 0.28 * float(j));
			}
		}
	}
	return clamp(sum, -1.0, 1.0);
}

// Each lamp's broken streak toward the eye, and the pool of light under one that stands by the water.
vec3 lamp_shine(vec3 at, vec3 eye, vec2 slope, float chop) {
	vec3 sum = vec3(0.0);
	vec3 view = normalize(at - eye);
	float view_flat = max(length(view.xz), 0.001);
	vec2 way = normalize(view.xz / view_flat + slope * 0.12);
	float up = -view.y / view_flat;
	for (int k = 0; k < lamp_count; k++) {
		vec3 to = lamps[k].xyz - at;
		float flat_far = max(length(to.xz), 0.05);
		vec2 to_way = to.xz / flat_far;
		float aside = (way.x * to_way.y - way.y * to_way.x) / max(0.075, lamps[k].w / flat_far);
		float over = (up - to.y / flat_far) / 0.55;
		float streak = exp(-aside * aside - over * over) * step(0.0, dot(way, to_way)) * smoothstep(0.3, 0.62, chop);
		float pool = 0.15 * exp(-flat_far * flat_far / 9.0);
		sum += lamp_tints[k].rgb * lamp_tints[k].a * (streak + pool);
	}
	return sum;
}
