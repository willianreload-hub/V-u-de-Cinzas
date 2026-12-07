// Godot Combat VFX Mega Pack - age, seed and billboard helpers shared by the layer shaders.
// A layer is either a MeshInstance3D driven by ReebooCombatLayer3D (age / fade / seed / roll are written every frame)
// or the draw pass of a GPUParticles3D (particle_age on: age = life phase, seed = particle index, COLOR = heat + alpha
// from the particle colour ramp).

// Written by ReebooCombatLayer3D: 0 -> 1 over the layer's life.
uniform float age : hint_range(0.0, 1.0) = 0.0;
// Written by ReebooCombatLayer3D: fade in / out envelope (sustained layers, stop()).
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
// Rotation of a camera-facing quad around the view axis (radians), written by ReebooCombatLayer3D.
uniform float roll = 0.0;
uniform bool particle_age = false;
// Heat of a mesh layer (particles take it from their colour ramp).
uniform float mesh_heat : hint_range(0.0, 1.5) = 1.0;
uniform bool billboard = false;
// Pulls a camera-facing quad toward the camera (metres) so it does not cut into the target.
uniform float camera_pull = 0.0;

varying flat float v_age;
varying flat float v_seed;
varying flat float v_heat;
varying flat float v_alpha;

void cfx_layer_vertex(vec4 color, vec4 custom, int iid, inout vec3 vtx, mat4 model, mat4 view, mat4 inv_view, inout mat4 modelview,
		out float o_age, out float o_seed, out float o_heat, out float o_alpha) {
	if (particle_age) {
		o_age = clamp(custom.y / max(custom.w, 0.0001), 0.0, 1.0);
		o_seed = cfx_hash(float(iid) * 1.37 + seed);
		o_heat = color.r;
		o_alpha = color.a;
	} else {
		o_age = age;
		o_seed = seed;
		o_heat = mesh_heat;
		o_alpha = fade;
	}
	if (billboard) {
		float c = cos(roll);
		float s = sin(roll);
		vtx.xy = mat2(vec2(c, s), vec2(-s, c)) * vtx.xy;
		mat4 bb = mat4(inv_view[0], inv_view[1], inv_view[2], model[3]);
		bb = bb * mat4(vec4(length(model[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(model[1].xyz), 0.0, 0.0),
				vec4(0.0, 0.0, length(model[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		modelview = view * bb;
	}
	modelview[3].xyz += normalize(-modelview[3].xyz + vec3(0.0, 0.0, 0.0001)) * camera_pull;
}

// Call at the top of vertex(): fills the varyings v_age, v_seed, v_heat, v_alpha and applies the billboard.
#define CFX_VERTEX float cfx_ag; float cfx_sd; float cfx_ht; float cfx_al; cfx_layer_vertex(COLOR, INSTANCE_CUSTOM, INSTANCE_ID, VERTEX, MODEL_MATRIX, VIEW_MATRIX, INV_VIEW_MATRIX, MODELVIEW_MATRIX, cfx_ag, cfx_sd, cfx_ht, cfx_al); v_age = cfx_ag; v_seed = cfx_sd; v_heat = cfx_ht; v_alpha = cfx_al;
