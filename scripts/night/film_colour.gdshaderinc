// The film's colours are mixed as they look on the screen, which is how the Compatibility renderer does all its sums. Forward+, the
// PC's, sums in linear light, and the same numbers come out milky there: so finish with this, leave `source_color` off colours and pass them as Vector3 (NightFilm._raw).
vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 as_seen(vec3 c, bool srgb) {
	c = clamp(c, 0.0, 1.0);
	return srgb ? c : to_linear(c);
}

// For light that is added to a picture: as much as it would lift a middling dark one.
vec3 as_added(vec3 c, bool srgb) {
	return srgb ? c : to_linear(c + 0.2) - to_linear(vec3(0.2));
}
