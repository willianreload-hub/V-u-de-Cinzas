extends SceneTree

const UAL_PATH := "res://assets/animations/ual/AnimationLibrary_Godot_Standard.glb"
const FPS := 30.0
const CLIPS: Array[String] = ["Idle", "Jog_Fwd", "Sword_Attack", "Death01", "Idle_Talking"]
const TARGETS: Dictionary = {
	"Knight": ["res://assets/characters/Knight.glb", "res://assets/animations/ual/knight.res"],
	"Ranger": ["res://assets/characters/Ranger.glb", "res://assets/animations/ual/ranger.res"],
	"Barbarian": ["res://assets/characters/Barbarian.glb", "res://assets/animations/ual/barbarian.res"],
	"Mage": ["res://assets/characters/Mage.glb", "res://assets/animations/ual/mage.res"],
	"Iron": ["res://assets/characters/Iron.scn", "res://assets/animations/ual/iron.res"],
	"Bronthak": ["res://assets/characters/Bronthak.glb", "res://assets/animations/ual/bronthak.res"],
	"SkeletonMinion": ["res://assets/characters/skeletons/Skeleton_Minion.glb", "res://assets/animations/ual/skeleton_minion.res"],
	"SkeletonWarrior": ["res://assets/characters/skeletons/Skeleton_Warrior.glb", "res://assets/animations/ual/skeleton_warrior.res"],
	"SkeletonRogue": ["res://assets/characters/skeletons/Skeleton_Rogue.glb", "res://assets/animations/ual/skeleton_rogue.res"],
	"SkeletonMage": ["res://assets/characters/skeletons/Skeleton_Mage.glb", "res://assets/animations/ual/skeleton_mage.res"],
	"Villager": ["res://assets/characters/villager/villager_m1.gltf", "res://assets/animations/ual/villager.res"],
}
const SOURCE_BONES: Dictionary = {
	"hips": "def-hips", "pelvis": "def-hips",
	"spine": "def-spine.002", "chest": "def-spine.003",
	"spine_01": "def-spine.001", "spine_02": "def-spine.002", "spine_03": "def-spine.003",
	"neck": "def-neck", "neck_01": "def-neck", "head": "def-head",
	"upperarm.l": "def-upper_arm.l", "lowerarm.l": "def-forearm.l", "wrist.l": "def-forearm.l", "hand.l": "def-hand.l",
	"upperarm.r": "def-upper_arm.r", "lowerarm.r": "def-forearm.r", "wrist.r": "def-forearm.r", "hand.r": "def-hand.r",
	"clavicle_l": "def-shoulder.l", "clavicle_r": "def-shoulder.r",
	"upperarm_l": "def-upper_arm.l", "lowerarm_l": "def-forearm.l", "hand_l": "def-hand.l",
	"upperarm_r": "def-upper_arm.r", "lowerarm_r": "def-forearm.r", "hand_r": "def-hand.r",
	"upperleg.l": "def-thigh.l", "lowerleg.l": "def-shin.l", "foot.l": "def-foot.l", "toes.l": "def-toe.l",
	"upperleg.r": "def-thigh.r", "lowerleg.r": "def-shin.r", "foot.r": "def-foot.r", "toes.r": "def-toe.r",
	"thigh_l": "def-thigh.l", "calf_l": "def-shin.l", "foot_l": "def-foot.l", "ball_l": "def-toe.l",
	"thigh_r": "def-thigh.r", "calf_r": "def-shin.r", "foot_r": "def-foot.r", "ball_r": "def-toe.r",
	"index_01_l": "def-f_index.01.l", "index_02_l": "def-f_index.02.l", "index_03_l": "def-f_index.03.l",
	"middle_01_l": "def-f_middle.01.l", "middle_02_l": "def-f_middle.02.l", "middle_03_l": "def-f_middle.03.l",
	"pinky_01_l": "def-f_pinky.01.l", "pinky_02_l": "def-f_pinky.02.l", "pinky_03_l": "def-f_pinky.03.l",
	"ring_01_l": "def-f_ring.01.l", "ring_02_l": "def-f_ring.02.l", "ring_03_l": "def-f_ring.03.l",
	"thumb_01_l": "def-thumb.01.l", "thumb_02_l": "def-thumb.02.l", "thumb_03_l": "def-thumb.03.l",
	"index_01_r": "def-f_index.01.r", "index_02_r": "def-f_index.02.r", "index_03_r": "def-f_index.03.r",
	"middle_01_r": "def-f_middle.01.r", "middle_02_r": "def-f_middle.02.r", "middle_03_r": "def-f_middle.03.r",
	"pinky_01_r": "def-f_pinky.01.r", "pinky_02_r": "def-f_pinky.02.r", "pinky_03_r": "def-f_pinky.03.r",
	"ring_01_r": "def-f_ring.01.r", "ring_02_r": "def-f_ring.02.r", "ring_03_r": "def-f_ring.03.r",
	"thumb_01_r": "def-thumb.01.r", "thumb_02_r": "def-thumb.02.r", "thumb_03_r": "def-thumb.03.r",
}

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

func _target_path(target_player: AnimationPlayer, target_model: Node3D, target: Skeleton3D) -> String:
	for clip: StringName in target_player.get_animation_list():
		var sample: Animation = target_player.get_animation(clip)
		for track: int in sample.get_track_count():
			var path: String = str(sample.track_get_path(track))
			if ":" in path:
				return path.split(":")[0]
	return target_model.get_path_to(target).get_concatenated_names()

func _skinned_meshes(model: Node3D, target: Skeleton3D) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or mesh.skin == null:
			continue
		var bindings: Array[int] = []
		var bind_poses: Array[Transform3D] = []
		for binding: int in range(mesh.skin.get_bind_count()):
			var bone_name: StringName = mesh.skin.get_bind_name(binding)
			bindings.append(target.find_bone(bone_name) if not bone_name.is_empty() else mesh.skin.get_bind_bone(binding))
			bind_poses.append(mesh.skin.get_bind_pose(binding))
		var skin_frame: Transform3D = model.global_transform.affine_inverse() * target.global_transform
		for surface: int in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			if vertices.is_empty() or weights.size() < vertices.size() * 4 or joints.size() < vertices.size() * 4:
				continue
			var bounds: AABB = mesh.mesh.get_aabb()
			var foot_limit: float = bounds.position.y + maxf(0.025, bounds.size.y * 0.025)
			var feet: PackedInt32Array = PackedInt32Array()
			for vertex: int in range(vertices.size()):
				if vertices[vertex].y <= foot_limit:
					feet.append(vertex)
			if not feet.is_empty():
				result.append({
					"vertices": vertices,
					"weights": weights,
					"joints": joints,
					"bindings": bindings,
					"bind_poses": bind_poses,
					"feet": feet,
					"skin_frame": skin_frame,
				})
	return result

func _mapping(source: Skeleton3D, target: Skeleton3D) -> Array[Vector2i]:
	var source_by_name: Dictionary = {}
	for i: int in source.get_bone_count():
		source_by_name[String(source.get_bone_name(i)).to_lower()] = i
	var pairs: Array[Vector2i] = []
	for i: int in target.get_bone_count():
		var target_name: String = String(target.get_bone_name(i)).to_lower()
		var source_name: String = String(SOURCE_BONES.get(target_name, target_name)).to_lower()
		if source_by_name.has(source_name):
			pairs.append(Vector2i(int(source_by_name[source_name]), i))
	return pairs

func bake(target_name: String, target_path: String, output_path: String, source_model: Node3D, source: Skeleton3D, source_player: AnimationPlayer) -> void:
	var target_model: Node3D = load(target_path).instantiate()
	root.add_child(target_model)
	var target: Skeleton3D = target_model.find_child("Skeleton3D", true, false) as Skeleton3D
	if target == null:
		push_error("UAL: no Skeleton3D in " + target_name)
		target_model.free()
		return
	var target_player: AnimationPlayer = target_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if target_player == null:
		target_player = AnimationPlayer.new()
		target_model.add_child(target_player)
	var pairs: Array[Vector2i] = _mapping(source, target)
	var target_by_name: Dictionary = {}
	for i: int in target.get_bone_count():
		target_by_name[String(target.get_bone_name(i)).to_lower()] = i
	var pelvis_target: int = int(target_by_name.get("pelvis", target_by_name.get("hips", -1)))
	var pelvis_source: int = -1
	for pair: Vector2i in pairs:
		if pair.y == pelvis_target:
			pelvis_source = pair.x
	if pelvis_target < 0 or pelvis_source < 0:
		push_error("UAL: pelvis/hips was not mapped for " + target_name)
		target_model.free()
		return
	var mapped_targets: Dictionary = {}
	for pair: Vector2i in pairs:
		mapped_targets[pair.y] = true
		var parent: int = target.get_bone_parent(pair.y)
		if parent >= 0 and not mapped_targets.has(parent):
			push_warning("UAL: unmapped parent " + String(target.get_bone_name(parent)) + " in " + target_name)
	var source_rest: Array = _rest_globals(source)
	var target_rest: Array = _rest_globals(target)
	var target_prefix: String = _target_path(target_player, target_model, target)
	var pelvis_scale: Vector3 = target.get_bone_rest(pelvis_target).origin / source.get_bone_rest(pelvis_source).origin
	for axis: int in 3:
		if not is_finite(pelvis_scale[axis]) or absf(pelvis_scale[axis]) < 0.001:
			pelvis_scale[axis] = 1.0
	var skin_sources: Array[Dictionary] = _skinned_meshes(target_model, target)
	if skin_sources.is_empty():
		push_error("UAL: no skinned mesh in " + target_name)
		target_model.free()
		return
	var library: AnimationLibrary = AnimationLibrary.new()
	for clip: String in CLIPS:
		if not source_player.has_animation(clip):
			push_error("UAL: source clip missing: " + clip)
			continue
		source_player.play(clip)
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
				var local_basis: Basis = desired[pair.y]
				if parent >= 0:
					if not desired.has(parent):
						continue
					local_basis = (desired[parent] as Basis).inverse() * local_basis
				locals[pair.y] = Transform3D(local_basis.orthonormalized(), target.get_bone_rest(pair.y).origin)
			var source_pelvis_pose: Vector3 = source.get_bone_pose(pelvis_source).origin
			var source_pelvis_rest: Vector3 = source.get_bone_rest(pelvis_source).origin
			var target_pelvis: Vector3 = target.get_bone_rest(pelvis_target).origin + (source_pelvis_pose - source_pelvis_rest) * pelvis_scale
			locals[pelvis_target] = Transform3D(locals[pelvis_target].basis, target_pelvis)
			for pair: Vector2i in pairs:
				var quaternion: Quaternion = Quaternion(locals[pair.y].basis)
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
			for source_data: Dictionary in skin_sources:
				var bindings: Array[int] = source_data.bindings
				var bind_poses: Array[Transform3D] = source_data.bind_poses
				var poses: Array[Transform3D] = []
				for binding: int in range(bindings.size()):
					var bone: int = bindings[binding]
					poses.append(source_data.skin_frame * globals[bone] * bind_poses[binding] if bone >= 0 else Transform3D.IDENTITY)
				var vertices: PackedVector3Array = source_data.vertices
				var weights: PackedFloat32Array = source_data.weights
				var joints: PackedInt32Array = source_data.joints
				var feet: PackedInt32Array = source_data.feet
				for vertex: int in feet:
					var position: Vector3 = Vector3.ZERO
					for influence: int in 4:
						var index: int = vertex * 4 + influence
						if weights[index] > 0.0 and bindings[joints[index]] >= 0:
							position += (poses[joints[index]] * vertices[vertex]) * weights[index]
					lowest = minf(lowest, position.y)
		if is_finite(lowest):
			var ground_height: float = -0.005 if target_name == "Bronthak" else 0.002
			var offset: float = ground_height - lowest
			var parent: int = target.get_bone_parent(pelvis_target)
			var up_local: Vector3 = Vector3.UP * offset
			if parent >= 0:
				up_local = target_rest[parent].basis.inverse() * (Vector3.UP * offset)
			var pelvis_data: Dictionary = positions[pelvis_target]
			for k: int in pelvis_data.values.size():
				pelvis_data.values[k] += up_local
			lowest = ground_height
		var animation: Animation = Animation.new()
		animation.length = length
		animation.step = 1.0 / FPS
		animation.loop_mode = Animation.LOOP_LINEAR if clip in ["Idle", "Jog_Fwd", "Idle_Talking"] else Animation.LOOP_NONE
		for bone: int in rotations:
			var track: int = animation.add_track(Animation.TYPE_ROTATION_3D)
			animation.track_set_path(track, NodePath(target_prefix + ":" + String(target.get_bone_name(bone))))
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
			var data: Dictionary = rotations[bone]
			for k: int in data.times.size():
				animation.track_insert_key(track, data.times[k], data.values[k])
		for bone: int in positions:
			var track: int = animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(track, NodePath(target_prefix + ":" + String(target.get_bone_name(bone))))
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
			var data: Dictionary = positions[bone]
			for k: int in data.times.size():
				animation.track_insert_key(track, data.times[k], data.values[k])
		library.add_animation("UAL_" + clip, animation)
		print("BAKED ", target_name, " ", clip, " mapped_bones=", pairs.size(), " tracks=", animation.get_track_count(), " floor=", snappedf(lowest, 0.0001))
	var error: Error = ResourceSaver.save(library, output_path)
	print("SAVED ", target_name, " ", output_path, " error=", error, " clips=", library.get_animation_list())
	target_model.free()

func run() -> void:
	var source_model: Node3D = load(UAL_PATH).instantiate()
	root.add_child(source_model)
	var source: Skeleton3D = source_model.find_child("Skeleton3D", true, false) as Skeleton3D
	var source_player: AnimationPlayer = source_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if source == null or source_player == null:
		push_error("UAL: source GLB is missing Skeleton3D or AnimationPlayer")
		quit(1)
		return
	var requested_targets: PackedStringArray = OS.get_cmdline_user_args()
	for target_name: String in TARGETS:
		if not requested_targets.is_empty() and not requested_targets.has(target_name):
			continue
		var target: Array = TARGETS[target_name]
		bake(target_name, target[0], target[1], source_model, source, source_player)
	source_model.free()
	quit()
