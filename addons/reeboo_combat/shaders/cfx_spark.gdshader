// Godot Combat VFX Mega Pack - sparks, streaks, embers and motes (GPUParticles3D draw pass).
// Streak: a pointed sliver along the quad's Y axis (use transform_align "Z-Billboard + Y to Velocity" so it stretches along
// the flight direction), white-hot centre line cooling to the edge colour. Mote: a round glowing dot that can twinkle.
// Heat and alpha come from the particle colour ramp (R = heat, A = alpha), so sparks cool over their life.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms spark;
uniform int shape : hint_enum("Streak", "Mote", "Diamond") = 0;
// Streak: how pointed the ends are; the head (velocity side) is sharper than the tail.
uniform float point : hint_range(0.5, 4.0) = 1.6;
// Mote / Diamond: soft halo around the dot.
uniform float halo : hint_range(0.0, 1.0) = 0.45;
// Random flicker (embers): 0 = steady.
uniform float flicker : hint_range(0.0, 1.0) = 0.0;
uniform float flicker_rate = 14.0;
group_uniforms;

void vertex() {
	CFX_VERTEX
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a;
	float h;
	if (shape == 0) {
		// along = -1 tail .. +1 head (UV.y = 0 is the top of the quad = +Y = velocity side)
		float along = -p.y;
		float half_w = pow(clamp(1.0 - abs(along), 0.0, 1.0), along > 0.0 ? point * 1.4 : point * 0.7);
		float across = abs(p.x) / max(half_w, 0.001);
		a = (1.0 - smoothstep(0.55, 1.0, across)) * step(abs(along), 1.0);
		h = (1.0 - smoothstep(0.0, 0.8, across)) * (0.6 + 0.4 * smoothstep(-1.0, 0.6, along));
	} else if (shape == 1) {
		float r = length(p);
		float core = 1.0 - smoothstep(0.0, 0.45, r);
		float soft = pow(clamp(1.0 - r, 0.0, 1.0), 2.0) * halo;
		a = max(core, soft);
		h = 0.4 + 0.6 * core;
	} else {
		float dm = abs(p.x) + abs(p.y);
		float core = 1.0 - smoothstep(0.35, 0.6, dm);
		float soft = pow(clamp(1.0 - dm, 0.0, 1.0), 2.0) * halo;
		a = max(core, soft);
		h = 0.45 + 0.55 * (1.0 - smoothstep(0.0, 0.5, dm));
	}
	if (flicker > 0.0) {
		float f = 0.5 + 0.5 * sin(TIME * flicker_rate + v_seed * 40.0) * sin(TIME * flicker_rate * 0.61 + v_seed * 13.0);
		a *= mix(1.0, f, flicker);
	}
	h *= v_heat;
	a *= v_alpha;
	vec3 albedo_out;
	float alpha_out;
	cfx_out(cfx_heat(h + 0.15 * v_heat), a, albedo_out, alpha_out);
	ALBEDO = albedo_out;
	ALPHA = alpha_out;
}
