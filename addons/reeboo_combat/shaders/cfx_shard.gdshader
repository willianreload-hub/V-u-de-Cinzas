// Godot Combat VFX Mega Pack - solid chunks: rock debris, ice shards and crystals, ground spikes (opaque, toon lit).
// Lit from one fixed key light in view space (same look in every scene and renderer), cut into 3 tones. The body colour
// is base_color mixed with the palette (palette_mix), the faces facing away glow with heat (hot rocks, crystals), and the
// silhouette gets a fresnel rim. Particle draw pass (particle_age on) or a mesh layer.
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms body;
uniform vec4 base_color : source_color = vec4(0.36, 0.32, 0.30, 1.0);
// 0 = base_color only, 1 = palette main colour.
uniform float palette_mix : hint_range(0.0, 1.0) = 0.0;
// Heat glow on the dark side and in the cracks (hot rock, crystal light).
uniform float heat_glow : hint_range(0.0, 4.0) = 0.0;
// Fresnel rim (ice, crystal).
uniform float rim : hint_range(0.0, 4.0) = 0.3;
uniform float rim_power : hint_range(0.5, 8.0) = 2.5;
group_uniforms;

void vertex() {
	CFX_VERTEX
}

void fragment() {
	// faceted look: flat normal per triangle from the screen-space derivatives of the view position
	vec3 nrm = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(nrm, VIEW) < 0.0) {
		nrm = -nrm;
	}
	vec3 key = normalize(vec3(-0.5, 0.75, 0.45));
	float d = dot(nrm, key);
	float tone = 0.42 + 0.33 * step(-0.15, d) + 0.25 * step(0.45, d);
	vec3 body = mix(base_color.rgb, col_main.rgb, palette_mix);
	vec3 dark = mix(body * 0.45, col_edge.rgb * 0.5, 0.35);
	vec3 col = mix(dark, body, smoothstep(0.42, 1.0, tone)) * (0.75 + 0.25 * tone);
	float facing = clamp(dot(nrm, normalize(VIEW)), 0.0, 1.0);
	float rimv = pow(1.0 - facing, rim_power) * rim;
	float hot = heat_glow * v_heat * (1.0 - smoothstep(-0.2, 0.5, d)) * (1.0 - v_age * 0.6);
	col += cfx_heat(0.3 + 0.6 * v_heat) * hot * 0.6 + mix(col_main.rgb, col_core.rgb, 0.5) * rimv;
	ALBEDO = col * mix(1.0, intensity, 0.35);
}
