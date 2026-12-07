// Godot Combat VFX Mega Pack - beam strip: a flat PlaneMesh (1 x 1 m, subdivided along Z) that turns around its own Z axis to face
// the camera. ReebooCombatBeam3D stretches it from the caster (origin) to the target (-Z) and writes beam_length.
// Hot core line, soft glow across the width, noise that flows along the beam, travelling pulses, tapered ends, and an
// optional lightning mode (the strip bends into a kinked path that re-rolls flicker_rate times a second).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "cfx_common.gdshaderinc"
#include "cfx_layer.gdshaderinc"

group_uniforms beam;
// Written by ReebooCombatBeam3D (metres): keeps the noise size constant when the beam stretches.
uniform float beam_length = 6.0;
// Width of the strip in metres at scale 1 (the node's X scale multiplies it).
uniform float width = 0.5;
// Hot core width (0..1 of the strip) and the glow falloff outside it.
uniform float core : hint_range(0.0, 1.0) = 0.18;
uniform float falloff : hint_range(0.5, 8.0) = 2.2;
// Noise flowing along the beam (m/s) and its size (tiles per metre).
uniform float flow = 6.0;
uniform float noise_density = 0.6;
uniform float noise_amount : hint_range(0.0, 1.0) = 0.5;
// Bright pulses that travel to the target: spacing in metres and strength.
uniform float pulse_spacing = 1.6;
uniform float pulse : hint_range(0.0, 2.0) = 0.0;
// Width wobble along the beam.
uniform float ripple : hint_range(0.0, 1.0) = 0.15;
// Start and end taper (metres).
uniform float taper_start = 0.3;
uniform float taper_end = 0.25;
// Lightning: sideways noise offset (metres) and how often the shape re-rolls per second.
uniform float jagged : hint_range(0.0, 2.0) = 0.0;
uniform float flicker_rate = 18.0;
// Lightning channel (kink > 0, replaces jagged): straight runs and hard corners at uneven spacing, like a real bolt. Strips with the same
// bolt_seed and flicker_rate share one channel, so a fork leaves its parent exactly at the fork point.
uniform float kink : hint_range(0.0, 2.0) = 0.0;
uniform float kink_spacing = 0.6;
uniform float bolt_seed = 0.0;
uniform bool free_end = false;
// Width left at the far end of the channel (1 = even width).
uniform float bolt_taper : hint_range(0.0, 1.0) = 1.0;
// Share of the re-rolls in which this strip stays dark (the pause in strike, pause, pop).
uniform float strike_gap : hint_range(0.0, 1.0) = 0.0;
// Forks: x = where it leaves the parent (0..1 of the strip, below 0 = none), y = metres sideways per metre along, z = its length (0..1 of the strip).
// fork_b leaves fork_a, so a fork can fork again.
uniform vec3 fork_a = vec3(-1.0, 0.0, 0.0);
uniform vec3 fork_b = vec3(-1.0, 0.0, 0.0);
// Brightness over the layer's life (R; white = untouched): frame-swapped strokes and fades of short arcs. Dim also cools the colour.
uniform sampler2D env_tex : hint_default_white, filter_linear, repeat_disable;
group_uniforms;

varying float v_along;
varying float v_across;
varying float v_fork;
varying flat float v_strike;

float bolt_run(float m, float spacing, float s) {
	float u = m / spacing;
	float i = floor(u);
	if (u < i + (cfx_hash(i + s) - 0.5) * 0.8) {
		i -= 1.0;
	} else if (u >= i + 1.0 + (cfx_hash(i + 1.0 + s) - 0.5) * 0.8) {
		i += 1.0;
	}
	float k0 = i + (cfx_hash(i + s) - 0.5) * 0.8;
	float k1 = i + 1.0 + (cfx_hash(i + 1.0 + s) - 0.5) * 0.8;
	return mix(cfx_hash(i * 1.7 + s + 3.3), cfx_hash((i + 1.0) * 1.7 + s + 3.3), (u - k0) / (k1 - k0)) * 2.0 - 1.0;
}

// Midpoint-displacement look: each finer octave has about half the spacing and half the reach.
float bolt_path(float m, float s, float spacing, float reach) {
	return (bolt_run(m, spacing, s) + bolt_run(m + 3.1, spacing * 0.46, s + 17.0) * 0.5 + bolt_run(m + 7.7, spacing * 0.19, s + 31.0) * 0.27) * reach;
}

float bolt_fork(vec3 f, float s, float len, float fork_seed) {
	float d = max(s - f.x, 0.0) * len;
	// A fork bends at its own scale: at the parent's spacing a 1 m fork has only 2 runs and reads as a smooth S.
	return d * f.y + bolt_path(d, fork_seed, kink_spacing * 0.42, kink * 0.42) * smoothstep(0.0, kink_spacing * 0.3, d);
}

void vertex() {
	CFX_VERTEX
	v_along = 0.5 - VERTEX.z;
	v_across = VERTEX.x * 2.0;
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[2].xyz;
	float wscale = length(MODEL_MATRIX[0].xyz);
	vec3 axis_n = normalize(axis);
	vec3 mid = origin;
	vec3 side = cross(axis_n, normalize(CAMERA_POSITION_WORLD - mid));
	side = length(side) > 0.0001 ? normalize(side) : normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(cross(side, axis_n));
	float zz = VERTEX.z;
	float xx = VERTEX.x * width;
	v_fork = 0.0;
	v_strike = 1.0;
	if (kink > 0.0) {
		float step_t = fract(floor(TIME * flicker_rate) * 0.618034) * 97.0;
		float s = v_along;
		float pin = smoothstep(0.0, 0.1, s) * (free_end ? 1.0 : smoothstep(0.0, 0.1, 1.0 - s));
		float base = bolt_seed * 13.0 + step_t;
		float off = bolt_path(s * beam_length, base, kink_spacing, kink) * pin;
		float along = s;
		if (fork_a.x >= 0.0) {
			off += bolt_fork(fork_a, s, beam_length, base + 41.0);
			along = (s - fork_a.x) / max(fork_a.z, 0.001);
		}
		if (fork_b.x >= 0.0) {
			off += bolt_fork(fork_b, s, beam_length, base + 59.0);
			along = (s - fork_b.x) / max(fork_b.z, 0.001);
		}
		v_fork = along;
		xx *= mix(1.0, bolt_taper, clamp(along, 0.0, 1.0));
		xx += off / max(wscale, 0.0001);
		v_strike = step(strike_gap, cfx_hash(step_t * 3.7 + bolt_seed));
	} else if (jagged > 0.0) {
		float step_t = floor(TIME * flicker_rate);
		float m = v_along * beam_length;
		// three octaves: a slow wander, mid kinks and fine crackle; amplitude varies along the strip
		float j = (textureLod(noise_tex, vec2(m * 0.12 + step_t * 0.137, step_t * 0.31 + v_seed), 0.0).r - 0.5) * 2.2;
		j += (textureLod(noise_tex, vec2(m * 0.55 + step_t * 0.71, step_t * 0.53 + 0.4), 0.0).g - 0.5) * 0.9;
		j += (textureLod(noise_tex, vec2(m * 2.1 + step_t * 0.29, step_t * 0.17 + 0.8), 0.0).r - 0.5) * 0.3;
		float j2 = 0.0;
		float pin = smoothstep(0.0, 0.08, v_along) * smoothstep(0.0, 0.08, 1.0 - v_along);
		xx += (j + j2) * jagged * pin / max(wscale, 0.0001);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * wscale, 0.0), vec4(up, 0.0), vec4(axis, 0.0), vec4(origin, 1.0));
	VERTEX = vec3(xx, 0.0, zz);
}

void fragment() {
	float m = v_along * beam_length;
	vec4 n = cfx_noise(vec2(m * noise_density - TIME * flow * noise_density, v_across * 0.35 + v_seed));
	vec4 n2 = cfx_noise(vec2(m * noise_density * 0.5 - TIME * flow * noise_density * 0.7 + 0.3, v_across * 0.2 + 0.6));
	float wob = 1.0 + (n2.r - 0.5) * 2.0 * ripple;
	float x = abs(v_across) / max(wob, 0.05);
	float c = 1.0 - smoothstep(core * 0.6, core, x);
	float g = pow(clamp(1.0 - x, 0.0, 1.0), falloff);
	float detail = mix(1.0, smoothstep(0.2, 0.8, n.r * 0.7 + n2.g * 0.5), noise_amount);
	float pl = pulse > 0.0 ? pow(0.5 + 0.5 * sin((m - TIME * flow) / max(pulse_spacing, 0.01) * CFX_TAU), 6.0) * pulse : 0.0;
	float taper = smoothstep(0.0, max(taper_start, 0.001), m) * smoothstep(0.0, max(taper_end, 0.001), beam_length - m);
	float a = max(c, g * detail) * taper * v_strike;
	if (fork_a.x >= 0.0) {
		a *= smoothstep(0.0, 0.03, v_fork) * (1.0 - smoothstep(0.75, 1.0, v_fork));
	}
	float h = 0.3 + 0.7 * c + 0.4 * g * detail + pl * g;
	a = clamp(a + pl * g * 0.5, 0.0, 1.0) * v_alpha;
	h *= mix(1.0, 0.7, v_age);
	float env = texture(env_tex, vec2(v_age, 0.5)).r;
	a *= env;
	h *= mix(0.55, 1.0, env);
	vec3 albedo_out;
	float alpha_out;
	cfx_out(cfx_heat(h), a, albedo_out, alpha_out);
	ALBEDO = albedo_out;
	ALPHA = alpha_out;
}
