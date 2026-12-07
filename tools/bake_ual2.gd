extends SceneTree

const UAL_PATH := "res://assets/animations/ual2/UAL2_Standard.glb"
const TARGETS := {
	"res://assets/characters/Iron.scn": "res://assets/animations/ual2/iron_ual2.res",
}
const CLIPS: Array[String] = ["Idle_Shield", "Sword_Regular_A_Rec"]
const FPS := 30.0

func _init() -> void:
	call_deferred("run")

func _globals_from_locals(skeleton: Skeleton3D, locals: Array) -> Array:
	var out: Array = []
	out.resize(locals.size())
	for i: int in locals.size():
		var parent: int = skeleton.get_bone_parent(i)
		out[i] = locals[i] if parent < 0 else out[parent] * locals[i]
	return out

func _rest_globals(skeleton: Skeleton3D) -> Array:
	var locals: Array = []
	for i: int in skeleton.get_bone_count():
		locals.append(skeleton.get_bone_rest(i))
	return _globals_from_locals(skeleton, locals)

func _sample_globals(skeleton: Skeleton3D) -> Array:
	var locals: Array = []
	for i: int in skeleton.get_bone_count():
		locals.append(skeleton.get_bone_pose(i))
	return _globals_from_locals(skeleton, locals)

func _mapping(source: Skeleton3D, target: Skeleton3D) -> Array:
	var source_by_name: Dictionary = {}
	for i: int in source.get_bone_count():
		source_by_name[String(source.get_bone_name(i)).to_lower()] = i
	var pairs: Array = []
	for i: int in target.get_bone_count():
		var key: String = String(target.get_bone_name(i)).to_lower()
		if source_by_name.has(key):
			pairs.append(Vector2i(int(source_by_name[key]), i))
	return pairs

func _target_paths(target_player: AnimationPlayer) -> String:
	var sample: Animation = target_player.get_animation(target_player.get_animation_list()[0])
	for t: int in sample.get_track_count():
		var path: String = str(sample.track_get_path(t))
		if ":" in path:
			return path.split(":")[0]
	return ""

func bake(target_path: String, output: String) -> void:
	var source_model: Node = load(UAL_PATH).instantiate()
	var target_model: Node = load(target_path).instantiate()
	root.add_child(source_model)
	root.add_child(target_model)
	var source: Skeleton3D = source_model.find_child("Skeleton3D", true, false)
	var target: Skeleton3D = target_model.find_child("Skeleton3D", true, false)
	var source_player: AnimationPlayer = source_model.find_child("AnimationPlayer", true, false)
	var target_player: AnimationPlayer = target_model.find_child("AnimationPlayer", true, false)
	var pairs: Array = _mapping(source, target)
	var source_rest: Array = _rest_globals(source)
	var target_rest: Array = _rest_globals(target)
	var prefix: String = _target_paths(target_player)
	var target_by_name: Dictionary = {}
	for i: int in target.get_bone_count():
		target_by_name[String(target.get_bone_name(i)).to_lower()] = i
	var pelvis_source: int = int(target_by_name.get("pelvis", -1))
	var pelvis_target: int = int(target_by_name.get("pelvis", -1))
	var source_pelvis: int = -1
	for p: Vector2i in pairs:
		if p.y == pelvis_target:
			source_pelvis = p.x
	if source_pelvis < 0 or pelvis_target < 0:
		printerr("BAKE: pelvis not mapped for ", target_path)
		source_model.free()
		target_model.free()
		return
	var pelvis_scale: Vector3 = target.get_bone_rest(pelvis_target).origin / source.get_bone_rest(source_pelvis).origin
	for axis: int in 3:
		if not is_finite(pelvis_scale[axis]) or absf(pelvis_scale[axis]) < 0.001:
			pelvis_scale[axis] = 1.0
	var feet: Array[int] = []
	for name: String in ["ball_l", "ball_r", "foot_l", "foot_r"]:
		if target_by_name.has(name):
			feet.append(int(target_by_name[name]))
	var target_mesh: MeshInstance3D = target_model.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays: Array = target_mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var bindings: Array[int] = []
	var bind_poses: Array[Transform3D] = []
	for binding: int in range(target_mesh.skin.get_bind_count()):
		var bone_name: StringName = target_mesh.skin.get_bind_name(binding)
		bindings.append(target.find_bone(bone_name) if not bone_name.is_empty() else target_mesh.skin.get_bind_bone(binding))
		bind_poses.append(target_mesh.skin.get_bind_pose(binding))
	var feet_indices: PackedInt32Array = PackedInt32Array()
	for vertex: int in range(vertices.size()):
		if vertices[vertex].y < 0.32:
			feet_indices.append(vertex)
	var skin_frame: Transform3D = target_model.global_transform.affine_inverse() * target.global_transform
	var library := AnimationLibrary.new()
	for clip: String in CLIPS:
		if not source_player.has_animation(clip):
			printerr("BAKE: missing source clip ", clip)
			continue
		source_player.play(clip)
		source_player.seek(0.0, true)
		var source_animation: Animation = source_player.get_animation(clip)
		var length: float = source_animation.length
		var frames: int = maxi(2, roundi(length * FPS) + 1)
		var rotations: Dictionary = {}
		var positions: Dictionary = {}
		var previous: Dictionary = {}
		var lowest: float = INF
		for frame: int in frames:
			var time: float = length * float(frame) / float(frames - 1)
			source_player.seek(time, true)
			source.force_update_all_bone_transforms()
			var source_globals: Array = _sample_globals(source)
			var locals: Array = []
			for i: int in target.get_bone_count():
				locals.append(target.get_bone_rest(i))
			var desired: Dictionary = {}
			for pair: Vector2i in pairs:
				var delta: Basis = source_globals[pair.x].basis * source_rest[pair.x].basis.inverse()
				desired[pair.y] = (delta * target_rest[pair.y].basis).orthonormalized()
			for pair: Vector2i in pairs:
				var parent: int = target.get_bone_parent(pair.y)
				var local: Basis = desired[pair.y]
				if parent >= 0:
					if not desired.has(parent):
						push_error("BAKE: unmapped parent for " + String(target.get_bone_name(pair.y)))
						continue
					local = (desired[parent] as Basis).inverse() * local
				locals[pair.y] = Transform3D(local.orthonormalized(), target.get_bone_rest(pair.y).origin)
			var source_pelvis_pose: Vector3 = source.get_bone_pose(source_pelvis).origin
			var source_pelvis_rest: Vector3 = source.get_bone_rest(source_pelvis).origin
			var target_pelvis: Vector3 = target.get_bone_rest(pelvis_target).origin + (source_pelvis_pose - source_pelvis_rest) * pelvis_scale
			locals[pelvis_target] = Transform3D(locals[pelvis_target].basis, target_pelvis)
			for pair: Vector2i in pairs:
				var quaternion := Quaternion(locals[pair.y].basis)
				if previous.has(pair.y) and quaternion.dot(previous[pair.y]) < 0.0:
					quaternion = -quaternion
				previous[pair.y] = quaternion
				if not rotations.has(pair.y):
					rotations[pair.y] = {"times": PackedFloat32Array(), "values": []}
				rotations[pair.y].times.append(time)
				rotations[pair.y].values.append(quaternion)
			if not positions.has(pelvis_target):
				positions[pelvis_target] = {"times": PackedFloat32Array(), "values": []}
			positions[pelvis_target].times.append(time)
			positions[pelvis_target].values.append(target_pelvis)
			var globals: Array = _globals_from_locals(target, locals)
			var poses: Array[Transform3D] = []
			for binding: int in range(bindings.size()):
				var bone: int = bindings[binding]
				poses.append(skin_frame * globals[bone] * bind_poses[binding] if bone >= 0 else Transform3D.IDENTITY)
			for vertex: int in feet_indices:
				var position: Vector3 = Vector3.ZERO
				for influence: int in range(4):
					var index: int = vertex * 4 + influence
					if weights[index] > 0.0 and bindings[joints[index]] >= 0:
						position += (poses[joints[index]] * vertices[vertex]) * weights[index]
				lowest = minf(lowest, position.y)
		if is_finite(lowest):
			var offset: float = 0.002 - lowest
			var parent: int = target.get_bone_parent(pelvis_target)
			var up_local: Vector3 = Vector3.UP * offset
			if parent >= 0:
				up_local = target_rest[parent].basis.inverse() * (Vector3.UP * offset)
			var pelvis_data: Dictionary = positions[pelvis_target]
			for k: int in pelvis_data.values.size():
				pelvis_data.values[k] += up_local
			lowest += offset
		var animation := Animation.new()
		animation.length = length
		animation.step = 1.0 / FPS
		animation.loop_mode = source_animation.loop_mode
		for bone: int in rotations:
			var track: int = animation.add_track(Animation.TYPE_ROTATION_3D)
			animation.track_set_path(track, NodePath(prefix + ":" + String(target.get_bone_name(bone))))
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
			var data: Dictionary = rotations[bone]
			for k: int in data.times.size():
				animation.track_insert_key(track, data.times[k], data.values[k])
		for bone: int in positions:
			var track: int = animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(track, NodePath(prefix + ":" + String(target.get_bone_name(bone))))
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
			var data: Dictionary = positions[bone]
			for k: int in data.times.size():
				animation.track_insert_key(track, data.times[k], data.values[k])
		library.add_animation("UAL2_" + clip, animation)
		print("BAKED ", target_path.get_file(), " ", clip, " length=", snappedf(length, 0.001), " tracks=", animation.get_track_count(), " keys=", animation.track_get_key_count(0), " lowest_foot=", snappedf(lowest, 0.0001))
	var error: int = ResourceSaver.save(library, output)
	print("SAVED ", output, " error=", error, " clips=", library.get_animation_list())
	source_model.free()
	target_model.free()

func run() -> void:
	for target: String in TARGETS:
		bake(target, TARGETS[target])
	quit()
