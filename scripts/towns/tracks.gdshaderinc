// What TownTracks has written down about the ground, read back as a shape: dents with depth, so that the near wall hides the floor and the sun
// catches the far one. `tracks` is fine and close to Pip, `tracks_far` coarse and wide. r dent, g lip, b how near and how fresh, a trodden.
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform sampler2D tracks_far : filter_linear, repeat_disable;
uniform vec3 tracks_at = vec3(0.0);       // the fine one's corner, and metres a side; 0 for none
uniform vec3 tracks_far_at = vec3(0.0);
uniform int tracks_steps = 0;             // how finely a slanted look into a hole is followed; 0 on slow machines
uniform vec3 tracks_sun = vec3(0.0, 1.0, 0.0);
const float DENT = 0.17;                  // metres at 1
const float LIP = 0.06;

vec4 track(vec2 p) {
	return textureLod(tracks, (p - tracks_at.xy) / tracks_at.z, 0.0);
}

float track_height(vec2 p) {
	vec4 t = track(p);
	return t.g * LIP - t.r * DENT;
}

// How much the fine picture counts here: not at its edges, nor too far off to be seen.
float track_fine(vec2 p, float off) {
	vec2 in_ = (p - tracks_at.xy) / max(tracks_at.z, 0.01);
	vec2 edge = min(in_, 1.0 - in_) * tracks_at.z;
	return tracks_at.z > 0.0 ? smoothstep(0.0, 1.5, min(edge.x, edge.y)) * (1.0 - smoothstep(26.0, 34.0, off)) : 0.0;
}

vec4 track_far(vec2 p) {
	vec2 in_ = (p - tracks_far_at.xy) / max(tracks_far_at.z, 0.01);
	vec2 edge = min(in_, 1.0 - in_) * tracks_far_at.z;
	return tracks_far_at.z > 0.0 ? textureLod(tracks_far, in_, 0.0) * smoothstep(0.0, 6.0, min(edge.x, edge.y)) : vec4(0.0);
}

// Where a look that meets flat ground at `p` really ends, over its dents and lips. `to_eye` points at the camera.
vec2 track_hit(vec2 p, vec3 to_eye, float shake) {
	vec2 slant = -to_eye.xz / max(to_eye.y, 0.16);     // metres along for each metre down
	if (tracks_steps == 0) {
		return p;
	}
	float down = (LIP + DENT) / float(tracks_steps);
	float y = LIP - down * shake;
	float over = y;
	for (int i = 0; i < tracks_steps; i++) {
		float h = track_height(p - slant * y);
		if (h >= y) {
			break;
		}
		over = y;
		y -= down;
	}
	for (int i = 0; i < 4; i++) {
		float mid = (over + y) * 0.5;
		if (track_height(p - slant * mid) >= mid) {
			y = mid;
		} else {
			over = mid;
		}
	}
	return p - slant * y;
}

// How much sun gets down to `p`, 0 to 1.
float track_sun(vec2 p, float h) {
	if (tracks_steps == 0) {
		return 1.0;
	}
	vec2 way = tracks_sun.xz / max(tracks_sun.y, 0.2);
	float shut = 0.0;
	for (int i = 1; i <= 5; i++) {
		float up = (LIP - h) * float(i) / 5.0;
		shut = max(shut, track_height(p + way * up) - h - up);
	}
	return 1.0 - smoothstep(0.0, 0.018, shut);
}
