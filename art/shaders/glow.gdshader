// A round halo that always faces the camera.
shader_type spatial;
// Halos ignore fog, so lanterns shine through it: what the keeper steers by.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color;
uniform float alpha = 1.0;

void vertex() {
	// Billboard that keeps the node's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]),
			INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2]),
			MODEL_MATRIX[3]);
}

void fragment() {
	float reach = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = (pow(reach, 2.6) * 0.75 + smoothstep(0.78, 0.95, reach)) * color.a * alpha;
}
