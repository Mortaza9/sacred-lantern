// Slow rolling sea. Lit, so the moon glints on it and the beam and lamp colour it.
shader_type spatial;

uniform vec4 deep_color : source_color;
uniform vec4 crest_color : source_color;
// In play world pixels, which are the mesh's own units.
uniform float wave_height;
uniform float wave_length;
uniform float wave_speed;

varying float crest;
varying vec2 at;

void add_wave(vec2 point, vec2 direction, float scale, float time, inout float height,
		inout vec2 slope) {
	float k = TAU / (wave_length * scale);
	float phase = dot(point, direction) * k + time * wave_speed / sqrt(scale);
	height += sin(phase) * scale;
	slope += cos(phase) * scale * k * direction;
}

void vertex() {
	float height = 0.0;
	vec2 slope = vec2(0.0);
	add_wave(VERTEX.xz, vec2(0.8, 0.6), 1.0, TIME, height, slope);
	add_wave(VERTEX.xz, vec2(-0.45, 0.89), 0.62, TIME, height, slope);
	add_wave(VERTEX.xz, vec2(0.97, -0.24), 0.37, TIME, height, slope);
	VERTEX.y += height * wave_height * 0.5;
	// Steeper in the lighting than in the shape, so the waves read from above.
	slope *= wave_height * 1.4;
	NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));
	crest = height * 0.5;
	at = VERTEX.xz;
}

void fragment() {
	float ripple = sin(at.x * 0.045 + TIME * 0.9 + sin(at.y * 0.021) * 3.0)
			* sin(at.y * 0.062 - TIME * 0.7 + sin(at.x * 0.017) * 3.0);
	float tone = smoothstep(-0.5, 1.0, crest + ripple * 0.25);
	ALBEDO = mix(deep_color.rgb, crest_color.rgb, tone);
	EMISSION = crest_color.rgb * smoothstep(0.72, 0.98, ripple) * 0.1;
	ROUGHNESS = 0.42;
	SPECULAR = 0.55;
}
