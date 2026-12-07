// Godot Combat VFX Mega Pack - stylized puffs: fire that cools into toon-banded smoke, dust, steam, gas and dark mist.
// Each quad is drawn as a lumpy fake sphere lit from one fixed key light (upper left, toward the camera) and cut into
// 3 tones. While the particle is hot (colour ramp heat > fire_cut) it glows in the palette colours; when it cools it turns
// into alpha-blended smoke tinted by smoke_color and the edge colour. The edge erodes as the puff ages.
// Particle draw pass (particle_age on, transform_align Z-billboard) or a camera-facing mesh layer (billboard on).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms puff;
// Smoke tone (lit side). The shadow side darkens toward the edge colour.
uniform vec4 smoke_color : source_color = vec4(0.42, 0.40, 0.42, 1.0);
// How much of the edge colour tints the smoke shadow (0 = neutral grey smoke).
uniform float smoke_tint : hint_range(0.0, 1.0) = 0.15;
// Heat above which the puff is fire (additive palette colours); below it, smoke.
uniform float fire_cut : hint_range(0.0, 1.0) = 0.45;
// Lumpy outline and inner noise.
uniform float lump : hint_range(0.0, 0.6) = 0.28;
uniform float noise_scale = 0.6;
// 0 = smooth shading, 1 = 3 hard toon bands.
uniform float toon : hint_range(0.0, 1.0) = 1.0;
uniform float smoke_opacity : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

group_uniforms life;
uniform float erode_from : hint_range(0.0, 1.0) = 0.0;
uniform float erode_to : hint_range(0.0, 1.2) = 0.95;
uniform float erode_soft : hint_range(0.001, 0.5) = 0.035;
uniform float erode_start : hint_range(0.0, 1.0) = 0.35;
// Soft contact with the ground and walls (metres, 0 = off; one depth read).
uniform float soft_distance : hint_range(0.0, 2.0) = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
group_uniforms;

varying flat float v_rot;

void vertex() {
	CFX_VERTEX
	v_rot = particle_age ? INSTANCE_CUSTOM.x : roll;
}

void fragment() {
	float t = v_age;
	vec2 p = UV * 2.0 - 1.0;
	float c = cos(v_rot);
	float s = sin(v_rot);
	vec2 ps = mat2(vec2(c, s), vec2(-s, c)) * vec2(p.x, -p.y);
	vec2 nuv = UV * noise_scale + vec2(v_seed * 5.3, v_seed * 2.9) + vec2(0.0, -0.05) * TIME;
	vec4 n = cfx_noise(nuv);
	vec4 nl = texture(noise_tex, UV * 0.18 + vec2(v_seed * 5.3, v_seed * 2.9), 1.0);
	// cauliflower silhouette: three overlapping spheres (height field), lumpy by noise
	float h = 0.0;
	float dmax = -1.0;
	vec3 nrm = vec3(0.0, 0.0, 1.0);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float ang = v_seed * 37.0 + fi * 2.2;
		vec2 cen = i == 0 ? vec2(0.0, -0.05) : vec2(cos(ang), sin(ang)) * (0.3 + 0.06 * fi);
		float rad = i == 0 ? 0.58 : 0.38 - 0.04 * fi;
		rad *= 1.0 + (cfx_hash(v_seed * 13.0 + fi) - 0.5) * lump * 1.6 + (nl.r - 0.5) * 0.3;
		vec2 dp = ps - cen;
		float hh = sqrt(max(rad * rad - dot(dp, dp), 0.0));
		dmax = max(dmax, rad - length(dp));
		if (hh > h) {
			h = hh;
			nrm = normalize(vec3(dp, hh));
		}
	}
	float mask = smoothstep(0.0, fwidth(dmax) * 1.5 + 0.004, dmax);
	float q = clamp(h / 0.62, 0.0, 1.0);
	vec3 key = normalize(vec3(-0.45, 0.72, 0.52));
	float d = dot(normalize(nrm + vec3((nl.gb - 0.5) * 0.5 + (n.gb - 0.5) * 0.12, 0.0)), key);
	float lit = mix(smoothstep(-0.6, 0.9, d), step(0.5, d) * 0.5 + step(0.0, d) * 0.5, toon);
	// fire part (palette) and smoke part
	float heat = v_heat;
	float fire = smoothstep(fire_cut - 0.08, fire_cut + 0.08, heat);
	vec3 shadow_col = mix(smoke_color.rgb * 0.42, col_edge.rgb * 0.3, smoke_tint);
	vec3 mid_col = mix(smoke_color.rgb * 0.72, mix(smoke_color.rgb, col_edge.rgb, 0.35) * 0.72, smoke_tint * 0.6);
	vec3 smoke = mix(shadow_col, mix(mid_col, smoke_color.rgb * 1.12, step(0.75, lit)), step(0.25, lit));
	vec3 fire_col = cfx_heat(heat * (0.7 + 0.45 * lit));
	float er_t = clamp((t - erode_start) / max(1.0 - erode_start, 0.001), 0.0, 1.0);
	float er = cfx_erode(clamp(dmax / 0.45, 0.0, 1.0) * 0.7 + nl.r * 0.3, mix(erode_from, erode_to, er_t), erode_soft);
	float a = mask * er * v_alpha;
	if (soft_distance > 0.0) {
		float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
		vec4 world = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		float scene_z = world.z / world.w;
		a *= clamp((VERTEX.z - scene_z) / soft_distance, 0.0, 1.0);
	}
	a = clamp(a * opacity, 0.0, 1.0);
	float smoke_a = a * smoke_opacity;
	vec3 col = mix(smoke * smoke_a, fire_col * a * intensity * glow, fire);
	ALBEDO = col;
	ALPHA = mix(smoke_a, a * (1.0 - additive), fire);
}
