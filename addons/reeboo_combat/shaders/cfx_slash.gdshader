// Godot Combat VFX Mega Pack - sword swing arc drawn in polar coordinates on a flat 2 x 2 m plane (local XZ, arc around +Y).
// The head sweeps from arc_start over arc_degrees (fast ease-out), the tail follows and catches up, then the crescent erodes.
// Heat runs from the tail (edge colour) to the head and the outer rim (core colour). Rotate / tilt the layer node to aim the swing.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms arc;
uniform float arc_start : hint_range(-360.0, 360.0) = -80.0;
uniform float arc_degrees : hint_range(10.0, 350.0) = 160.0;
// Outer radius (0..1 of the plane half-size) and the widest thickness of the crescent.
uniform float radius : hint_range(0.1, 1.0) = 0.95;
uniform float thickness : hint_range(0.01, 0.9) = 0.32;
// Share of the life used by the sweep, and how long the tail is (fraction of the arc).
uniform float sweep : hint_range(0.02, 1.0) = 0.28;
uniform float tail : hint_range(0.05, 1.0) = 0.85;
// Bright blade line along the outer rim.
uniform float rim : hint_range(0.0, 2.0) = 1.0;
uniform float rim_width : hint_range(0.005, 0.3) = 0.06;
// Streaks scrolled along the swing.
uniform float streaks : hint_range(0.0, 1.0) = 0.55;
uniform float streak_scale = 2.0;
group_uniforms;

group_uniforms life;
uniform float erode_from : hint_range(0.0, 1.0) = 0.0;
uniform float erode_to : hint_range(0.0, 1.2) = 1.05;
uniform float erode_soft : hint_range(0.001, 0.5) = 0.1;
uniform float erode_start : hint_range(0.0, 1.0) = 0.35;
uniform float heat_start : hint_range(0.0, 1.5) = 1.0;
uniform float heat_cool : hint_range(0.0, 1.0) = 0.55;
group_uniforms;

void vertex() {
	CFX_VERTEX
}

void fragment() {
	// plane space: x = local +X, y = local +Z
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = v_age;
	float ang = atan(p.y, p.x);
	float a0 = radians(arc_start);
	float span = radians(arc_degrees);
	float rel = mod(ang - a0 + CFX_TAU * 4.0, CFX_TAU);
	// sweep: head eases out fast, tail catches up after the sweep
	float st = clamp(t / max(sweep, 0.001), 0.0, 1.0);
	float head = span * (1.0 - pow(1.0 - st, 3.0));
	float rt = clamp((t - sweep) / max(1.0 - sweep, 0.001), 0.0, 1.0);
	float tl = span * tail;
	float tail_pos = max(head - tl, 0.0);
	tail_pos = mix(tail_pos, head, rt * rt * (3.0 - 2.0 * rt) * 0.85);
	float s = (rel - tail_pos) / max(head - tail_pos, 0.0001);
	float inside = step(0.0, s) * step(s, 1.0) * step(rel, span + 0.0001);
	s = clamp(s, 0.0, 1.0);
	// crescent: thin tail, full body, sharp head
	float w = thickness * pow(s, 0.65) * (1.0 - pow(s, 7.0) * 0.85);
	float inner_r = radius - w;
	float v = (r - inner_r) / max(w, 0.0001);
	float aa = fwidth(r) * 1.5;
	float outer = 1.0 - smoothstep(radius - aa, radius + aa, r);
	float band = smoothstep(0.0, 0.55, v) * outer * step(0.0, v);
	// streaks along the swing
	vec2 suv = vec2(rel / CFX_TAU * streak_scale * 3.0 - TIME * 0.6 + v_seed * 5.0, r * streak_scale * 1.5);
	vec4 n = cfx_noise(suv * vec2(1.0, 0.35));
	float str = mix(1.0, smoothstep(0.25, 0.75, n.r) * 0.8 + 0.35, streaks * (1.0 - v * 0.7));
	float blade = exp(-pow((radius - r) / max(rim_width * max(w, 0.02) * 3.0, 0.002), 2.0)) * rim;
	float a = clamp(band * str + blade * outer, 0.0, 1.0) * inside;
	float h = (0.12 + 0.5 * v * v + 0.28 * s) * str + blade * 0.75;
	float er_t = clamp((t - erode_start) / max(1.0 - erode_start, 0.001), 0.0, 1.0);
	float threshold = mix(erode_from, erode_to, er_t);
	float er = cfx_erode(n.g * 0.75 + s * 0.25, threshold, erode_soft);
	a *= er * v_alpha;
	h *= mix(heat_start, heat_start * (1.0 - heat_cool), t);
	vec3 albedo_out;
	float alpha_out;
	cfx_out(cfx_heat(h), a, albedo_out, alpha_out);
	ALBEDO = albedo_out;
	ALPHA = alpha_out;
}
