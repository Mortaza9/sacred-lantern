// The visible shaft of light: a soft additive wedge drawn over everything under it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never,
		shadows_disabled;

uniform vec4 color : source_color;
uniform float alpha;

void fragment() {
	float side = smoothstep(0.0, 0.3, 1.0 - abs(UV.y * 2.0 - 1.0));
	float end = 1.0 - smoothstep(0.78, 1.0, UV.x);
	float fade = mix(1.0, 0.45, UV.x);
	float shimmer = 0.9 + 0.1 * sin(UV.x * 23.0 - TIME * 2.2 + UV.y * 5.0);
	ALBEDO = color.rgb;
	ALPHA = side * end * fade * shimmer * alpha;
}
