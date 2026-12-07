// Godot Combat VFX Mega Pack - flashes, bursts, rings, twinkles and flame blobs on a quad (camera-facing or flat).
// Used by mesh layers (ReebooCombatLayer3D) and as a particle draw pass (particle_age on).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms shape;
uniform int shape : hint_enum("Glow", "Burst", "Ring", "Cross", "Blob", "Shock") = 0;
// Glow: falloff of the halo. Higher = tighter.
uniform float falloff : hint_range(0.5, 8.0) = 2.0;
// Size of the white-hot core (0..1 of the radius).
uniform float core_size : hint_range(0.0, 1.0) = 0.25;
// Burst: how busy the flame edge is (spikes), how firm the edge is (spike_sharp), how uneven the lobes are (spike_random), and the inner disc.
uniform int spikes : hint_range(2, 24) = 9;
uniform float spike_sharp : hint_range(0.5, 8.0) = 2.5;
uniform float spike_random : hint_range(0.0, 1.0) = 0.6;
uniform float inner : hint_range(0.0, 1.0) = 0.22;
// Ring / Shock: radius and width (0..1 of the quad), and how much thinner the ring gets with age.
uniform float ring_radius : hint_range(0.0, 1.0) = 0.78;
uniform float ring_width : hint_range(0.0, 1.0) = 0.12;
uniform float ring_thin : hint_range(0.0, 1.0) = 0.8;
// Fills a Ring: a shaded bubble with a wet highlight instead of a hollow line (0 = hollow).
uniform float ring_fill : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

group_uniforms noise;
uniform float noise_scale = 1.0;
uniform float noise_amount : hint_range(0.0, 1.0) = 0.15;
uniform vec2 noise_scroll = vec2(0.0, 0.3);
group_uniforms;

group_uniforms life;
// Erosion threshold at age 0 and at age 1, edge softness and the age curve (power).
uniform float erode_from : hint_range(0.0, 1.0) = 0.0;
uniform float erode_to : hint_range(0.0, 1.2) = 0.9;
uniform float erode_soft : hint_range(0.001, 0.5) = 0.12;
uniform float erode_power : hint_range(0.2, 4.0) = 1.5;
// Heat at the start, and how much it drops over the life (hot core cools to the edge colour).
// Plain alpha fade over the life (power; 0 = none, erosion only).
uniform float alpha_fade : hint_range(0.0, 6.0) = 0.0;
uniform float heat_start : hint_range(0.0, 1.5) = 1.0;
uniform float heat_cool : hint_range(0.0, 1.0) = 0.5;
// Soft fade (metres) above the floor, so a big camera-facing glow does not end in a straight line where the floor cuts it (0 = off).
uniform float ground_fade = 0.0;
// Written by ReebooCombatLayer3D: height of this layer above the effect's origin (metres, with effect_scale).
uniform float ground_h = 0.0;
group_uniforms;

varying float v_up;

void vertex() {
	CFX_VERTEX
	v_up = VERTEX.y * length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float t = v_age;
	vec2 nuv = vec2(ang / CFX_TAU * 2.0, r * 0.5) * noise_scale + noise_scroll * TIME + vec2(v_seed * 7.13, v_seed * 3.71);
	vec4 n = cfx_noise(nuv);
	// Rings keep polar noise: it breaks them into arcs. Near the centre of a filled shape it only varies with the angle and cuts the hot core into a star.
	vec4 pn = cfx_noise(p * 0.45 * noise_scale + noise_scroll * TIME + vec2(v_seed * 7.13, v_seed * 3.71));
	float nr = (shape == 2 || shape == 5) ? n.r : pn.r;
	float rr = r + (nr - 0.5) * noise_amount;
	float a = 0.0;
	float h = 0.0;
	if (shape == 0) {
		// Glow: hot core + soft halo
		float halo = pow(clamp(1.0 - rr, 0.0, 1.0), falloff);
		float core = 1.0 - smoothstep(0.0, max(core_size, 0.001), rr);
		a = max(halo, core);
		h = 0.5 + 0.5 * core + 0.25 * halo;
	} else if (shape == 1) {
		// Burst: soft flame lobes around a hot disc. The edge is noise read along a circle: no sectors, so no countable points or star.
		// Blurred reads (mip 4-5), and the circle widens with r: fine noise here would draw straight radial hairs.
		vec2 dir = vec2(cos(ang), sin(ang)) * (float(spikes) * 0.05 + r * 0.25);
		float lobe = textureLod(noise_tex, dir + vec2(v_seed * 5.37, v_seed * 2.91), 5.0).r * 0.7 + textureLod(noise_tex, dir * 2.3 + vec2(v_seed * 1.93, v_seed * 7.77), 4.0).g * 0.3;
		lobe = smoothstep(0.32, 0.68, lobe);
		float edge = mix(0.52, mix(max(inner * 1.3, 0.26), 0.9, lobe), spike_random);
		float wr = r + (textureLod(noise_tex, p * 0.5 + vec2(v_seed * 3.11, v_seed * 9.17), 2.0).g - 0.5) * (0.3 + noise_amount);
		float spike = 1.0 - smoothstep(edge * mix(0.4, 0.85, clamp((spike_sharp - 0.5) / 7.5, 0.0, 1.0)), edge, wr);
		float disc = 1.0 - smoothstep(inner * 0.6, inner * 1.15, rr);
		float halo = pow(clamp(1.0 - rr, 0.0, 1.0), falloff) * 0.35;
		a = max(max(spike, disc), halo);
		h = 0.4 + 0.6 * max(disc, pow(max(1.0 - wr / max(edge, 0.001), 0.0), 1.4) * spike);
	} else if (shape == 2 || shape == 5) {
		// Ring (thin crisp band) or Shock (wide soft band with a bright leading edge)
		float w = max(ring_width * (1.0 - ring_thin * t), 0.004);
		float d = (rr - ring_radius) / w;
		if (shape == 2) {
			a = 1.0 - smoothstep(0.55, 1.0, abs(d));
			h = 0.5 + 0.5 * (1.0 - abs(d));
			if (ring_fill > 0.0) {
				float inside = (1.0 - smoothstep(ring_radius - w, ring_radius, rr)) * (0.45 + 0.55 * pow(clamp(r / max(ring_radius, 0.001), 0.0, 1.0), 2.0));
				float gloss = 1.0 - smoothstep(0.0, 0.2, length(p - vec2(-0.26, 0.26)));
				a = max(a * 0.8, max(inside * ring_fill, gloss * 0.9));
				h = mix(0.35 + 0.3 * inside, 1.0, gloss);
			}
		} else {
			float lead = 1.0 - smoothstep(0.0, 0.35, abs(d - 0.65));
			float body = smoothstep(-1.0, 0.6, d) * (1.0 - smoothstep(0.6, 1.0, d));
			a = max(body * 0.55, lead);
			h = 0.35 + 0.65 * lead;
		}
	} else if (shape == 3) {
		// Cross glint: 4 soft tapered lobes + core (never more than 4 points, never hairlines)
		vec2 q = abs(p);
		float rays = max(exp(-q.y * 11.0 / max(1.0 - q.x, 0.02)) * pow(1.0 - min(q.x, 1.0), 1.6), exp(-q.x * 11.0 / max(1.0 - q.y, 0.02)) * pow(1.0 - min(q.y, 1.0), 1.6));
		float core = pow(clamp(1.0 - r * 2.2, 0.0, 1.0), 2.0);
		a = clamp(rays * 1.2 + core, 0.0, 1.0);
		h = 0.55 + 0.45 * clamp(core + rays * 0.5, 0.0, 1.0);
	} else {
		// Blob: noisy flame disc. Plain UV noise: polar noise leaves a seam at the angle wrap when noise_scale is not whole.
		float edge = 0.78 + (pn.g - 0.5) * 0.5;
		a = 1.0 - smoothstep(edge * 0.55, edge, rr);
		h = 0.4 + 0.6 * (1.0 - smoothstep(0.0, edge, rr));
	}
	float threshold = mix(erode_from, erode_to, pow(t, erode_power));
	// Filled shapes erode in plain UV space: polar noise cuts them into thin radial arms (a line-drawn star). Rings keep it: it breaks them into arcs.
	float en = (shape == 2 || shape == 5) ? n.g : cfx_noise(p * 0.45 * noise_scale + vec2(v_seed * 7.13, v_seed * 3.71)).r;
	float er = cfx_erode(en * 0.7 + (1.0 - r) * 0.3, threshold, erode_soft);
	a *= er * v_alpha * (alpha_fade > 0.0 ? pow(1.0 - t, alpha_fade) : 1.0);
	if (ground_fade > 0.0) {
		a *= smoothstep(-ground_h, -ground_h + ground_fade, v_up);
	}
	h = h * mix(heat_start, heat_start * (1.0 - heat_cool), t) * mix(1.0, v_heat, float(particle_age));
	h -= (1.0 - er) * 0.3;
	vec3 albedo_out;
	float alpha_out;
	cfx_out(cfx_heat(h), a, albedo_out, alpha_out);
	ALBEDO = albedo_out;
	ALPHA = alpha_out;
}
