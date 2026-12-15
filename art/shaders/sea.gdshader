// A calm, slow swell. Lit, so the moon glints on it and the beam and lamp colour it.
shader_type spatial;

#include "res://art/shaders/swell.gdshaderinc"

uniform vec4 deep_color : source_color;
uniform vec4 crest_color : source_color;
// In play world pixels, which are the mesh's own units.
uniform float wave_height;

varying float crest;
varying vec2 at;

vec2 turned(vec2 direction, float angle) {
	return vec2(
			direction.x * cos(angle) - direction.y * sin(angle),
			direction.x * sin(angle) + direction.y * cos(angle));
}

// A wave travelling along direction. Smaller waves turn faster, as on real water.
void add_wave(vec2 point, vec2 direction, float scale, float time, inout float height,
		inout vec2 slope) {
	float k = TAU / (wave_length * scale);
	float phase = dot(point, direction) * k - time * wave_speed / sqrt(scale);
	height += sin(phase) * scale;
	slope += cos(phase) * scale * k * direction;
}

void vertex() {
	vec2 px = sea_px((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float height = 0.0;
	vec2 slope = vec2(0.0);
	add_wave(px, wave_direction, 1.0, TIME, height, slope);
	add_wave(px, turned(wave_direction, 0.45), 0.55, TIME, height, slope);
	add_wave(px, turned(wave_direction, -0.7), 0.3, TIME, height, slope);
	VERTEX.y += height * wave_height * 0.5;
	// Steeper in the lighting than in the shape, so the swell reads from above.
	slope *= wave_height * 1.2;
	NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));
	crest = height * 0.5;
	at = px;
}

void fragment() {
	// A faint, slow shimmer, much larger than the old ripple, so the sea stays quiet.
	float shimmer = sin(at.x * 0.013 + TIME * 0.25 + sin(at.y * 0.009) * 2.0)
			* sin(at.y * 0.017 - TIME * 0.2 + sin(at.x * 0.007) * 2.0);
	float tone = smoothstep(-0.6, 0.9, crest + shimmer * 0.12);
	ALBEDO = mix(deep_color.rgb, crest_color.rgb, tone);
	ROUGHNESS = 0.5;
	SPECULAR = 0.5;
}
