// A ship from beyond: pale and see-through, brightest at its edges, shimmering softly.
// It fades in and out by its own reveal (0 hidden, 1 shown), which each ship sets.
// One shared material draws the whole model, painted parts and lanterns alike.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 color : source_color;
// How much of the model's own colours shows through the pale tint.
uniform float own_color = 0.3;
// The shimmer: how fast it runs, how many ripples a world unit, and how deep they go.
uniform float shimmer_speed = 1.8;
uniform float shimmer_density = 9.0;
uniform float shimmer_depth = 0.18;

instance uniform float reveal = 0.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Vertex colours are written in sRGB.
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float wave = sin(TIME * shimmer_speed + (world_position.y * 1.7 + world_position.x)
			* shimmer_density);
	float shimmer = 1.0 - shimmer_depth * (0.5 + 0.5 * wave);
	ALBEDO = mix(color.rgb, own, own_color) + color.rgb * rim * 0.5;
	ALPHA = clamp(color.a * (0.6 + rim * 0.4) * shimmer, 0.0, 1.0) * reveal;
}
