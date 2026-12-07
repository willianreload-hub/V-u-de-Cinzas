// Godot Combat VFX Mega Pack - open cylinders and cones: pillars of light, flame columns, shockwave walls, tornado and aura shells,
// spike cones. Noise scrolls along and around the wall, both ends fade, the silhouette softens with the view angle (or glows
// at the rim), and the wall erodes with age. Mesh: CylinderMesh without caps, height = mesh_height (centred on the origin).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms wall;
uniform float mesh_height = 1.0;
// Noise tiling (around, along) and scroll speed (around, along) in tiles per second.
uniform vec2 noise_tiling = vec2(2.0, 1.0);
uniform vec2 scroll = vec2(0.0, -0.8);
// Extra spiral: shifts the noise around the wall with height.
uniform float twist = 0.0;
// Softness of the bottom and top ends (0..1 of the height).
uniform float fade_bottom : hint_range(0.0, 1.0) = 0.15;
uniform float fade_top : hint_range(0.0, 1.0) = 0.45;
// > 0: walls facing the camera stay, grazing walls fade (soft volume). < 0: the rim glows instead.
uniform float soft_edge : hint_range(-4.0, 4.0) = 1.2;
// Clears the wall where it faces the camera, so a character inside the shell stays readable. 0 = off, 1 = clear middle.
uniform float center_clear : hint_range(0.0, 1.0) = 0.0;
// Noise contrast: 0 = solid wall, 1 = broken flame tongues.
uniform float breakup : hint_range(0.0, 1.0) = 0.6;
// Heat at the bottom and at the top of the wall.
uniform float heat_bottom : hint_range(0.0, 1.5) = 1.0;
uniform float heat_top : hint_range(0.0, 1.5) = 0.3;
group_uniforms;

group_uniforms life;
uniform float erode_from : hint_range(0.0, 1.0) = 0.0;
uniform float erode_to : hint_range(0.0, 1.2) = 1.0;
uniform float erode_soft : hint_range(0.001, 0.5) = 0.12;
uniform float erode_start : hint_range(0.0, 1.0) = 0.3;
uniform float heat_cool : hint_range(0.0, 1.0) = 0.4;
group_uniforms;

varying float v_h;

void vertex() {
	v_h = clamp(VERTEX.y / max(mesh_height, 0.0001) + 0.5, 0.0, 1.0);
	CFX_VERTEX
}

void fragment() {
	float t = v_age;
	vec2 uv = vec2(UV.x + v_h * twist, v_h) * noise_tiling + scroll * TIME + vec2(v_seed * 3.1, v_seed * 1.7);
	vec4 n = cfx_noise(uv);
	vec4 n2 = cfx_noise(uv * 0.5 + vec2(0.37, 0.11) - scroll * TIME * 0.35);
	float tongues = mix(1.0, smoothstep(0.3, 0.7, n.r * 0.65 + n2.g * 0.55), breakup);
	float ends = smoothstep(0.0, max(fade_bottom, 0.001), v_h) * (1.0 - smoothstep(1.0 - max(fade_top, 0.001), 1.0, v_h));
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float view_a = soft_edge >= 0.0 ? pow(facing, soft_edge) : pow(1.0 - facing, -soft_edge) * 1.6;
	view_a *= 1.0 - center_clear * pow(facing, 2.0);
	float a = tongues * ends * clamp(view_a, 0.0, 1.0);
	float h = mix(heat_bottom, heat_top, v_h) * (0.55 + 0.45 * tongues) * (1.0 - heat_cool * t);
	float er_t = clamp((t - erode_start) / max(1.0 - erode_start, 0.001), 0.0, 1.0);
	float er = cfx_erode(n2.r * 0.6 + n.g * 0.4, mix(erode_from, erode_to, er_t), erode_soft);
	a *= er * v_alpha;
	vec3 albedo_out;
	float alpha_out;
	cfx_out(cfx_heat(h), a, albedo_out, alpha_out);
	ALBEDO = albedo_out;
	ALPHA = alpha_out;
}
