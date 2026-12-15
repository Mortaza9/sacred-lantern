// The swell, shared by the sea and the surf so that waves break on the rocks just as their
// crests arrive. Points are in play world pixels.

// Turns 3D x and z into play world pixels.
uniform vec2 px_per_unit;
// Where the swell travels, in play world pixels (y down). Unit length.
uniform vec2 wave_direction;
uniform float wave_length;
// How fast the main swell's phase turns, in radians a second.
uniform float wave_speed;

vec2 sea_px(vec3 world) {
	return world.xz * px_per_unit;
}

// The main swell's crest passes a point when sin of this is 1.
float swell_phase(vec2 px, float time) {
	return dot(px, wave_direction) * TAU / wave_length - time * wave_speed;
}

// How much of a swell period has gone by since the last crest passed, from 0 to 1.
float since_crest(vec2 px, float time) {
	return fract((PI * 0.5 - swell_phase(px, time)) / TAU);
}
