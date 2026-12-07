// Godot Combat VFX Mega Pack - shared palette, noise, erosion and output helpers (included by every cfx_*.gdshader).
// Colour model: every layer works with a "heat" value 0..1. heat 1 = core colour, 0.5 = main colour, 0 = edge colour.
// The root node ReebooCombatFX3D writes col_core / col_main / col_edge / intensity into every layer material,
// so one effect recolours from three colours. Output is premultiplied: additive 1 = pure glow, 0 = normal alpha blend.

uniform vec4 col_core : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform vec4 col_main : source_color = vec4(1.0, 0.52, 0.12, 1.0);
uniform vec4 col_edge : source_color = vec4(0.55, 0.08, 0.03, 1.0);
// Written by the root node (its intensity) - do not animate by hand.
uniform float intensity : hint_range(0.0, 8.0) = 1.0;
// Brightness of this layer (part of the effect design).
uniform float glow : hint_range(0.0, 8.0) = 1.0;
// 1 = additive glow, 0 = alpha blended (smoke, dust, dark magic).
uniform float additive : hint_range(0.0, 1.0) = 1.0;
uniform float opacity : hint_range(0.0, 4.0) = 1.0;
// R, G = two fbm octave sets, B = cell (voronoi) distance, A = cell edges. Tileable 256 px.
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

const float CFX_TAU = 6.28318530718;

float cfx_hash(float n) {
	return fract(sin(n * 12.9898 + 78.233) * 43758.5453);
}

vec3 cfx_heat(float h) {
	h = clamp(h, 0.0, 1.0);
	vec3 c = mix(col_edge.rgb, col_main.rgb, smoothstep(0.0, 0.5, h));
	return mix(c, col_core.rgb, smoothstep(0.5, 1.0, h));
}

vec4 cfx_noise(vec2 uv) {
	return texture(noise_tex, uv);
}

// Alpha erosion: returns 0..1 coverage. threshold 0 = untouched, 1 = gone. softness = edge width.
float cfx_erode(float value, float threshold, float softness) {
	return smoothstep(threshold - softness, threshold + softness, value);
}

// Premultiplied output. Brighter than 1 blooms when the scene has glow, but the look does not depend on it.
void cfx_out(vec3 col, float a, out vec3 albedo, out float alpha) {
	a = clamp(a * opacity, 0.0, 1.0);
	albedo = col * a * intensity * glow;
	alpha = a * (1.0 - additive);
}
