// Godot Combat VFX Mega Pack - spheres: fireball cores, plasma and magic orbs, shield / blast domes, implosions.
// Noise boils the surface (vertex displacement) and scrolls over it; the side facing the camera is hot, the silhouette
// cools to the edge colour (or glows: rim > 0); heat can be cut into toon bands; the shell erodes into holes with age.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms surface;
uniform vec2 noise_tiling = vec2(3.0, 2.0);
uniform vec2 scroll = vec2(0.05, -0.35);
// Vertex boil in metres at scale 1.
uniform float displace : hint_range(0.0, 0.5) = 0.06;
// Heat in the middle of the disc and at the silhouette.
uniform float heat_center : hint_range(0.0, 1.5) = 1.0;
uniform float heat_rim : hint_range(0.0, 1.5) = 0.15;
uniform float center_power : hint_range(0.2, 6.0) = 1.4;
// Rim glow (shields, magic orbs): adds light at the silhouette.
uniform float rim : hint_range(0.0, 4.0) = 0.0;
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;
// Opacity of the middle of the disc (0 = hollow bubble).
uniform float fill : hint_range(0.0, 1.0) = 1.0;
// 0 = smooth heat, 2-6 = toon bands.
uniform int bands : hint_range(0, 8) = 0;
uniform float breakup : hint_range(0.0, 1.0) = 0.35;
group_uniforms;

group_uniforms life;
uniform float erode_from : hint_range(0.0, 1.0) = 0.0;
uniform float erode_to : hint_range(0.0, 1.2) = 1.0;
uniform float erode_soft : hint_range(0.001, 0.5) = 0.1;
uniform float erode_start : hint_range(0.0, 1.0) = 0.25;
uniform float heat_cool : hint_range(0.0, 1.0) = 0.6;
group_uniforms;

varying vec3 v_lpos;
varying vec3 v_lnrm;

// Triplanar noise in the sphere's own space (no UV poles, no seams).
vec4 orb_noise(vec3 p, vec3 nrm, vec2 off, bool lod) {
	vec3 w = pow(abs(nrm), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec2 sc = noise_tiling * 0.5;
	vec4 a = lod ? textureLod(noise_tex, p.zy * sc + off, 0.0) : texture(noise_tex, p.zy * sc + off);
	vec4 b = lod ? textureLod(noise_tex, p.xz * sc + off * vec2(-1.0, 1.0), 0.0) : texture(noise_tex, p.xz * sc + off * vec2(-1.0, 1.0));
	vec4 c = lod ? textureLod(noise_tex, p.xy * sc + off.yx, 0.0) : texture(noise_tex, p.xy * sc + off.yx);
	return a * w.x + b * w.y + c * w.z;
}

void vertex() {
	CFX_VERTEX
	v_lpos = VERTEX * 2.0;
	v_lnrm = NORMAL;
	float d = orb_noise(v_lpos, NORMAL, scroll * TIME + vec2(v_seed * 2.3, 0.0), true).r - 0.5;
	VERTEX += NORMAL * d * displace * 2.0;
}

void fragment() {
	float t = v_age;
	vec4 n = orb_noise(v_lpos, normalize(v_lnrm), scroll * TIME + vec2(v_seed * 2.3, 0.0), false);
	float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float centre = pow(facing, center_power);
	float rimv = pow(1.0 - facing, rim_power) * rim;
	float lumpy = mix(1.0, n.r * 0.75 + n.g * 0.55, breakup);
	float h = mix(heat_rim, heat_center, centre) * lumpy * (1.0 - heat_cool * t) + rimv * 0.5;
	if (bands > 0) {
		h = floor(h * float(bands) + 0.5) / float(bands);
	}
	float a = clamp(mix(fill * mix(0.55, 1.0, centre), 1.0, clamp(rimv, 0.0, 1.0)) * mix(1.0, lumpy, 0.5), 0.0, 1.0);
	float er_t = clamp((t - erode_start) / max(1.0 - erode_start, 0.001), 0.0, 1.0);
	float er = cfx_erode(n.g * 0.55 + n.r * 0.3 + centre * 0.15, mix(erode_from, erode_to, er_t), erode_soft);
	a *= er * v_alpha;
	vec3 albedo_out;
	float alpha_out;
	cfx_out(cfx_heat(h), a, albedo_out, alpha_out);
	ALBEDO = albedo_out;
	ALPHA = alpha_out;
}
