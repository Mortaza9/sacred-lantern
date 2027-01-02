// An island and its rocks on a foggy night. Lit and coloured by its vertices like every
// painted model, but it sinks into the fog by its own reveal (0 hidden, 1 shown), which each
// island sets: it takes the sea's colour and lies flat to the light, so it looks like the
// water around it. Opaque, so hiding it costs no blending.
shader_type spatial;
render_mode cull_back, shadows_disabled;

// The sea's colour, which a hidden island turns into.
uniform vec4 hidden_color : source_color;

instance uniform float reveal = 1.0;

void fragment() {
	// Vertex colours are written in sRGB.
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = mix(hidden_color.rgb, own, reveal);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(up, NORMAL, reveal));
	ROUGHNESS = mix(0.5, 0.82, reveal);
	SPECULAR = 0.5;
}
