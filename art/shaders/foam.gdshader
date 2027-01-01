// Surf breaking on a rock. Each swell crest bursts into white water at the waterline, which
// spreads outwards, tears into lacy patches and fades before the next one. The side the
// swell comes from gets more of it than the lee.
// UV.x runs from the rock (0) outwards (1). UV2 is the shore point, from the rock's centre.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://art/shaders/swell.gdshaderinc"

uniform vec4 color : source_color;
// The band's width compared with the rock's size, as the mesh was built.
uniform float width_ratio;

// How much of it shows, from 0 to 1: lower while its island is hidden in fog.
instance uniform float reveal = 1.0;

varying vec2 px;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Bubbly froth, from 0 to 1. Two octaves keep the surf cheap on phones.
float froth(vec2 p) {
	return value_noise(p) * 0.62 + value_noise(p * 2.7 + 17.0) * 0.38;
}

void vertex() {
	px = sea_px((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float reach = UV.x;
	vec2 outward = normalize(UV2 + vec2(0.0001));
	vec2 shore_px = px - UV2 * reach * width_ratio;
	// 1 where the swell hits, low in the lee.
	float exposure = mix(0.3, 1.0, 0.5 + 0.5 * dot(outward, -wave_direction));
	float since = since_crest(shore_px, TIME);
	// Some crests break harder than others.
	float crest_count = floor((PI * 0.5 - swell_phase(shore_px, TIME)) / TAU);
	float strength = mix(0.55, 1.0, hash(vec2(crest_count, 3.7)));

	// The white water rushes out fast, then slows.
	float rush = 1.0 - pow(1.0 - smoothstep(0.0, 0.4, since), 2.0);
	// Froth drifts outwards as it spreads, and tears apart as it ages.
	vec2 drift = outward * since * 6.0 + wave_direction * TIME * 0.4;
	float bubbles = froth(px * 0.09 - drift);
	// A ragged front, never a clean ring.
	float front = rush * exposure * strength * mix(0.7, 1.15, froth(px * 0.05 + 9.0));
	float inside = 1.0 - smoothstep(front - 0.22, front, reach);
	float life = 1.0 - smoothstep(0.12, 0.8, since);
	float lace = smoothstep(mix(0.2, 0.62, since), mix(0.35, 0.72, since), bubbles);
	float lip = smoothstep(front - 0.35, front - 0.1, reach) * inside * bubbles;
	float burst = inside * life * mix(lace, 1.0, lip * (1.0 - since) * 0.7) * strength;

	// A thin wash that never quite leaves the waterline.
	float wash = (1.0 - smoothstep(0.0, 0.16, reach)) * mix(0.3, 0.7, exposure)
			* (0.6 + 0.4 * froth(px * 0.15 + TIME * 0.3));
	float edge = 1.0 - smoothstep(0.85, 1.0, reach);
	ALBEDO = color.rgb;
	ALPHA = clamp(max(burst, wash), 0.0, 1.0) * edge * color.a * reveal;
}
