// Rain in front of the camera: two layers of thin slanted streaks falling down the screen.
// One pass, no textures and no loops, as it covers the whole screen of a phone every frame.
// UV.y is 0 at the top and 1 at the bottom of the screen.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled,
		shadows_disabled;

uniform vec4 color : source_color;
// Share of columns that carry streaks, from 0 to 1.
uniform float amount = 0.5;
// Screen heights a second.
uniform float speed = 1.6;
// Sideways drift for each screen height of fall (tan of the lean).
uniform float slant = 0.2;
// Streak length, as a share of the screen height.
uniform float streak_length = 0.05;
// Screen width over height, so streaks keep their shape on any phone.
uniform float aspect = 0.5625;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// One layer of streaks: columns across the screen, each with its own spacing and timing.
float streaks(vec2 uv, float columns, float fall, float seed) {
	vec2 p = vec2(uv.x * aspect - uv.y * slant, uv.y);
	float col = floor(p.x * columns);
	float shown = step(1.0 - amount, hash(col * 1.7 + seed + 3.1));
	float offset = (hash(col + seed) - 0.5) * 0.6;
	float line = 1.0 - smoothstep(0.03, 0.1, abs(fract(p.x * columns) - 0.5 - offset * 0.5));
	float spacing = 0.25 + 0.5 * hash(col + seed + 7.0);
	float phase = fract((p.y - TIME * fall) / spacing + hash(col + seed + 13.0) * 13.0);
	float tail = streak_length / spacing;
	// Brightest at the head (the lowest end), fading up the tail.
	float drop = step(phase, tail) * (phase / tail);
	return shown * line * drop;
}

void fragment() {
	float near_layer = streaks(UV, 55.0, speed, 0.0);
	float far_layer = streaks(UV, 110.0, speed * 0.7, 51.0);
	ALBEDO = color.rgb;
	float alpha = color.a * max(near_layer, far_layer * 0.55);
	// Most of the screen is between streaks: skipping it saves blending on phone GPUs.
	if (alpha < 0.004) {
		discard;
	}
	ALPHA = alpha;
}
