// Godot Combat VFX Mega Pack - marks on the ground (flat PlaneMesh, 2 x 2 m at scale 1, lift it 1-2 cm above the floor):
// glowing cracks that run out from the centre and cool, scorch / burn marks, soft light pools and frost patches.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms mark;
uniform int mode : hint_enum("Cracks", "Scorch", "Pool", "Frost") = 0;
uniform float cell_scale = 2.2;
// Share of the life it takes the cracks / mark to reach the full radius.
uniform float grow : hint_range(0.01, 1.0) = 0.12;
uniform float crack_width : hint_range(0.01, 0.5) = 0.12;
// Darkness of a scorch (alpha-blended part, 0..1).
uniform float darkness : hint_range(0.0, 1.0) = 0.7;
uniform float edge_noise : hint_range(0.0, 1.0) = 0.35;
group_uniforms;

group_uniforms life;
uniform float hold : hint_range(0.0, 1.0) = 0.5;
uniform float heat_cool : hint_range(0.0, 1.0) = 0.8;
group_uniforms;

void vertex() {
	CFX_VERTEX
}

void fragment() {
	float t = v_age;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec4 n = cfx_noise(UV * 0.9 + vec2(v_seed * 0.37, v_seed * 0.71));
	float rr = r + (n.r - 0.5) * edge_noise * 0.5;
	float front = smoothstep(0.0, 1.0, clamp(t / max(grow, 0.001), 0.0, 1.0));
	front = 1.0 - pow(1.0 - front, 3.0);
	float outside_fade = 1.0 - smoothstep(0.75, 1.0, rr);
	float life_fade = 1.0 - smoothstep(hold, 1.0, t);
	float a = 0.0;
	float h = 0.0;
	if (mode == 0) {
		// polar-warped cell edges: cracks run outward
		float ang = atan(p.y, p.x) / CFX_TAU;
		vec2 cuv = vec2(ang * cell_scale * 3.0, pow(r, 0.6) * cell_scale) + vec2(v_seed * 3.0, 0.0);
		vec4 c = cfx_noise(cuv * 0.25);
		float line = smoothstep(1.0 - crack_width, 1.0 - crack_width * 0.35, c.a);
		float reach = 1.0 - smoothstep(front * 0.9, front, rr);
		float centre = 1.0 - smoothstep(0.0, 0.35, rr);
		a = clamp(line * reach * outside_fade + centre * 0.5 * reach, 0.0, 1.0);
		h = (0.55 + 0.45 * (1.0 - rr)) * (1.0 - heat_cool * t) + centre * 0.3;
	} else if (mode == 1) {
		float burn = (1.0 - smoothstep(front * 0.55, front * 0.95, rr)) * (0.65 + 0.35 * n.g);
		a = burn * darkness;
		h = 0.0;
		ALBEDO = vec3(0.0);
	} else if (mode == 2) {
		float pool = pow(clamp(1.0 - rr / max(front, 0.001), 0.0, 1.0), 1.6) * (0.75 + 0.25 * n.g);
		a = pool;
		h = 0.35 + 0.65 * pool;
	} else {
		float patch = 1.0 - smoothstep(front * 0.6, front * 0.95, rr);
		vec4 c = cfx_noise(UV * cell_scale * 0.5);
		float facets = smoothstep(0.7, 0.95, c.a);
		float rim_glow = smoothstep(front * 0.45, front * 0.9, rr) * patch;
		a = patch * (0.12 + 0.55 * facets) + rim_glow * 0.25;
		h = 0.4 + 0.6 * facets;
	}
	a *= life_fade * v_alpha;
	if (mode == 1) {
		// dark burn: alpha blended, ignores the palette
		ALBEDO = col_edge.rgb * 0.05 * a;
		ALPHA = clamp(a * opacity, 0.0, 1.0);
	} else {
		vec3 albedo_out;
		float alpha_out;
		cfx_out(cfx_heat(h), a, albedo_out, alpha_out);
		ALBEDO = albedo_out;
		ALPHA = alpha_out;
	}
}
