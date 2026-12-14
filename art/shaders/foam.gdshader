// Surf washing around a rock. UV.x runs from the rock outwards.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float wash = 0.65 + 0.35 * sin(TIME * 1.7 - UV.x * 6.0 + atan(at.y, at.x) * 3.0);
	ALBEDO = color.rgb;
	ALPHA = (1.0 - smoothstep(0.1, 1.0, UV.x)) * wash * color.a;
}
