// The danger ring, lying on the water: a faint full circle and an arc that fills clockwise
// from the top. Lengths are play world pixels, the mesh's own units.
shader_type spatial;
// Ignores fog: a ship in danger must always read.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 fill_color : source_color;
uniform vec4 track_color : source_color;
uniform float radius;
uniform float fill_width;
uniform float track_width;
uniform float fill;
uniform float ripple;
uniform float wave_count;
uniform float drift;
uniform float alpha;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

float band(float distance_to_line, float width) {
	float soft = fwidth(distance_to_line);
	return 1.0 - smoothstep(width * 0.5 - soft, width * 0.5 + soft, distance_to_line);
}

void fragment() {
	float angle = mod(atan(at.x, -at.y), TAU);
	float from_centre = length(at);
	float wave = sin((angle - PI * 0.5) * wave_count - drift) * ripple;
	float track = band(abs(from_centre - radius), track_width) * track_color.a;
	float arc = band(abs(from_centre - radius - wave), fill_width) * step(angle, fill * TAU);
	ALBEDO = mix(track_color.rgb, fill_color.rgb, step(0.001, arc));
	ALPHA = max(track, arc * fill_color.a) * alpha;
}
