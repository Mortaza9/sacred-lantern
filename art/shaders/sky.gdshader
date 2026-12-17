// The night sky above the horizon: a soft gradient, slow moonlit clouds, a few faint stars
// and a light haze where it meets the sea. UV.y is 0 at the top and 1 at the horizon.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 top_color : source_color;
uniform vec4 horizon_color : source_color;
uniform vec4 cloud_color : source_color;
uniform vec4 moon_color : source_color;
// Size of the sky in play world pixels, so clouds keep their shape on any screen.
uniform vec2 size_px;
// Where the moon glows, as a fraction of the sky's width, and its height above the horizon.
uniform vec2 moon_at;
uniform float moon_radius_px;
// Where the moon's dark side sits from its middle, in moon radii (y up): sets how thin the
// crescent is and which way it faces.
uniform vec2 crescent_offset;
uniform float cloud_speed;
uniform float cloud_cover;
uniform float star_amount;
// How much of the moon and its halo show through: lower under rain clouds.
uniform float moon_alpha = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), u.x), u.y);
}

// Few octaves: the sky fills a band of a phone screen every frame, so it must stay cheap.
float fbm(vec2 p, int octaves) {
	float total = 0.0;
	float weight = 0.5;
	for (int i = 0; i < octaves; i++) {
		total += value_noise(p) * weight;
		p = p * 2.03 + vec2(13.1, 7.7);
		weight *= 0.5;
	}
	return total;
}

void fragment() {
	// px from the horizon: x across, y up.
	vec2 px = vec2(UV.x * size_px.x, (1.0 - UV.y) * size_px.y);
	float up = clamp(px.y / 260.0, 0.0, 1.0);
	vec3 sky = mix(horizon_color.rgb, top_color.rgb, smoothstep(0.0, 1.0, up));

	// The moon, its halo, and the light it gives the clouds.
	vec2 moon = vec2(moon_at.x * size_px.x, moon_at.y);
	float to_moon = length(px - moon);
	float halo = exp(-to_moon / (moon_radius_px * 4.0)) * moon_alpha;
	sky += moon_color.rgb * halo * 0.22;

	// Stars: small soft dots, each somewhere in its own cell, only high up and between clouds.
	vec2 star_cell = floor(px / 16.0);
	vec2 star_at = (star_cell + 0.2 + 0.6 * vec2(hash(star_cell + 5.1), hash(star_cell + 9.3)))
			* 16.0;
	float star_size = mix(0.6, 1.4, hash(star_cell + 2.7));
	float star = step(1.0 - star_amount, hash(star_cell))
			* (1.0 - smoothstep(0.0, star_size, length(px - star_at)))
			* smoothstep(0.35, 1.0, up) * (0.6 + 0.4 * sin(TIME * 1.3 + hash(star_cell) * 40.0));

	// Clouds: long, flat and slow, squashed towards the horizon as real ones look.
	vec2 at = vec2(px.x / 240.0 + TIME * cloud_speed, px.y / (60.0 + 90.0 * up));
	float shape = fbm(at, 3) + fbm(at * 0.5 + 3.0, 2) * 0.5;
	float cloud = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.35, shape * 0.67);
	vec3 lit = mix(cloud_color.rgb, moon_color.rgb, clamp((halo * 1.6 + 0.1) * moon_alpha, 0.0, 0.75));
	sky = mix(sky, lit, cloud * 0.9);
	sky += vec3(star) * (1.0 - cloud) * 0.8;

	// A crescent moon: its disc, less a second disc that hides its dark side.
	float disc = 1.0 - smoothstep(moon_radius_px - 1.5, moon_radius_px + 1.5, to_moon);
	vec2 dark_centre = moon + crescent_offset * moon_radius_px;
	float dark = 1.0 - smoothstep(
			moon_radius_px * 0.92 - 1.5, moon_radius_px * 0.92 + 1.5, length(px - dark_centre));
	float crescent = disc * (1.0 - dark);
	sky = mix(sky, moon_color.rgb * 1.15, crescent * (1.0 - cloud * 0.6) * moon_alpha);

	// A light haze where the sky meets the sea.
	sky = mix(sky, horizon_color.rgb * 1.15, (1.0 - smoothstep(0.0, 26.0, px.y)) * 0.6);
	ALBEDO = sky;
}
