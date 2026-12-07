class_name CharacterVisual
extends Node3D

signal impact
signal attack_finished

const SOURCES: Array[PackedScene] = [preload("res://assets/characters/Rig_Medium_General.glb"), preload("res://assets/characters/Rig_Medium_MovementBasic.glb"), preload("res://assets/characters/Rig_Medium_CombatMelee.glb"), preload("res://assets/characters/Rig_Medium_CombatRanged.glb")]
const MODELS: Dictionary = {"Knight": preload("res://assets/characters/Knight.glb"), "Ranger": preload("res://assets/characters/Ranger.glb"), "Barbarian": preload("res://assets/characters/Barbarian.glb"), "Mage": preload("res://assets/characters/Mage.glb"), "Creep": preload("res://assets/characters/Creep.glb"), "Iron": preload("res://assets/characters/Iron.scn"), "Bronthak": preload("res://assets/characters/Bronthak.glb"), "SkeletonMinion": preload("res://assets/characters/skeletons/Skeleton_Minion.glb"), "SkeletonWarrior": preload("res://assets/characters/skeletons/Skeleton_Warrior.glb"), "SkeletonRogue": preload("res://assets/characters/skeletons/Skeleton_Rogue.glb"), "SkeletonMage": preload("res://assets/characters/skeletons/Skeleton_Mage.glb")}
const UAL_STANDARD: Dictionary = {
	"Knight": preload("res://assets/animations/ual/knight.res"),
	"Ranger": preload("res://assets/animations/ual/ranger.res"),
	"Barbarian": preload("res://assets/animations/ual/barbarian.res"),
	"Mage": preload("res://assets/animations/ual/mage.res"),
	"Iron": preload("res://assets/animations/ual/iron.res"),
	"Bronthak": preload("res://assets/animations/ual/bronthak.res"),
	"SkeletonMinion": preload("res://assets/animations/ual/skeleton_minion.res"),
	"SkeletonWarrior": preload("res://assets/animations/ual/skeleton_warrior.res"),
	"SkeletonRogue": preload("res://assets/animations/ual/skeleton_rogue.res"),
	"SkeletonMage": preload("res://assets/animations/ual/skeleton_mage.res"),
}
const UNARMED: Array[String] = ["SkeletonMage"]
const IRON_SUPPORT: Resource = preload("res://assets/characters/IronContactSupport.tres")
const UAL2_IRON: AnimationLibrary = preload("res://assets/animations/ual2/iron_ual2.res")
const HIT_FLINCH = preload("res://addons/hit_reactions_lite/hit_flinch_lite.gd")
const KAYKIT_FLINCH_BONES: Array[String] = ["hips", "spine", "chest", "head", "upperarm.l", "lowerarm.l", "upperarm.r", "lowerarm.r"]
const HEAVY_FLINCH_BONES: Array[String] = ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "upperarm_l", "lowerarm_l", "upperarm_r", "lowerarm_r"]
const WEAPONS: Dictionary = {"sword": preload("res://assets/equipment/sword/artifact.glb"), "bow": preload("res://assets/equipment/bow/artifact.glb"), "shield": preload("res://assets/equipment/shield/artifact.glb")}

var model: Node3D
var tree: AnimationTree
var playback: AnimationNodeStateMachinePlayback
var attacking: bool = false
var impact_pending: bool = false
var dead: bool = false
var remaining: float = 0.0
var attack_duration: float = 0.8
var clips: AnimationLibrary
var iron: bool = false
var bronthak: bool = false
var death_duration: float = 1.0
var iron_skeleton: Skeleton3D
var iron_skin: Skin
var iron_skeleton_frame: Transform3D
var iron_vertices: PackedVector3Array
var iron_weights: PackedFloat32Array
var iron_joints: PackedInt32Array
var iron_bindings: Array[int] = []
var iron_support: PackedInt32Array
var hit_flinch: SkeletonModifier3D
var alternate_action: String = ""
var alternate_duration: float = 0.0

func configure(model_name: String, ranged: bool, presentation_id: String = "") -> void:
	hit_flinch = null
	alternate_action = ""
	alternate_duration = 0.0
	if model != null:
		remove_child(model)
		model.queue_free()
	var quaternius: bool = PlayerAppearanceCatalog.supports("ranger" if ranged else "vanguard", presentation_id)
	model = _assemble_quaternius(ranged, presentation_id) if quaternius else MODELS[model_name].instantiate()
	add_child(model)
	var creature: bool = model_name == "Creep"
	iron = model_name == "Iron" and not quaternius
	bronthak = model_name == "Bronthak"
	set_process(iron)
	var animator: AnimationPlayer
	clips = AnimationLibrary.new()
	var mapping: Dictionary = {"Idle": "Idle_A", "Run": "Running_A", "Attack": "Action", "Death": "Death_A"}
	if creature or iron or bronthak:
		if creature:
			model.scale = Vector3.ONE * 0.4324
			model.position.y = 0.017
			mapping = {"Idle": "Creep|Idle1_Action", "Run": "Creep|Walk1_Action", "Attack": "Action", "Death": "Creep|Death_Action"}
		else:
			model.name = "Iron" if iron else "Bronthak"
			mapping = {"Idle": "Idle_Sword", "Run": "Jog", "Attack": "Action", "Death": "Death_A"}
		animator = model.find_child("AnimationPlayer", true, false)
		animator.stop()
		for clip: String in animator.get_animation_list():
			clips.add_animation(clip, animator.get_animation(clip).duplicate(true))
		for library: StringName in animator.get_animation_library_list():
			animator.remove_animation_library(library)
		if iron:
			for clip: StringName in UAL2_IRON.get_animation_list():
				clips.add_animation(clip, UAL2_IRON.get_animation(clip).duplicate(true))
			if clips.has_animation("UAL2_Idle_Shield"):
				mapping["Idle"] = "UAL2_Idle_Shield"
	else:
		animator = AnimationPlayer.new()
		animator.name = "AnimationPlayer"
		model.add_child(animator)
		if not quaternius:
			for source: PackedScene in SOURCES:
				var temporary: Node3D = source.instantiate()
				var player: AnimationPlayer = temporary.find_child("AnimationPlayer", true, false)
				for clip: String in player.get_animation_list():
					if not clips.has_animation(clip):
						clips.add_animation(clip, player.get_animation(clip).duplicate(true))
				temporary.free()
	if not creature:
		var standard: AnimationLibrary = load(PlayerAppearanceCatalog.animation_library_path(presentation_id)) if quaternius else UAL_STANDARD[model_name]
		for clip: StringName in standard.get_animation_list():
			clips.add_animation(clip, standard.get_animation(clip).duplicate(true))
		mapping = {"Idle": "UAL_Idle", "Run": "UAL_Jog_Fwd", "Attack": "UAL_Sword_Attack", "Death": "UAL_Death01"}
		if iron and clips.has_animation("UAL2_Idle_Shield"):
			mapping["Idle"] = "UAL2_Idle_Shield"
		if bronthak:
			mapping["Death"] = "Death_A"
	var attack_clip: String = "Creep|Punch_Action" if creature else ("Sword_Regular_B_Rec" if iron else ("Sword_Regular_A_Rec" if bronthak else "UAL_Sword_Attack"))
	if not clips.has_animation(attack_clip):
		attack_clip = "UAL_Sword_Attack" if clips.has_animation("UAL_Sword_Attack") else str(clips.get_animation_list()[0])
	var attack: Animation = clips.get_animation(attack_clip).duplicate(true)
	attack.loop_mode = Animation.LOOP_NONE
	if creature:
		attack.length = 1.2
		for track: int in attack.get_track_count():
			for key: int in range(attack.track_get_key_count(track) - 1, -1, -1):
				if attack.track_get_key_time(track, key) > attack.length + 0.0001:
					attack.track_remove_key(track, key)
	attack_duration = attack.length
	var event_track: int = attack.add_track(Animation.TYPE_METHOD)
	var animation_root: Node = animator.get_node(animator.root_node)
	attack.track_set_path(event_track, animation_root.get_path_to(self))
	attack.track_insert_key(event_track, 0.4 if creature else minf(attack.length * 0.42, 0.35), {"method": "_dispatch_impact", "args": []})
	clips.add_animation("Action", attack)
	mapping["Attack"] = "Action"
	if iron and clips.has_animation("UAL2_Sword_Regular_A_Rec"):
		var alternate: Animation = clips.get_animation("UAL2_Sword_Regular_A_Rec").duplicate(true)
		alternate.loop_mode = Animation.LOOP_NONE
		var alternate_event: int = alternate.add_track(Animation.TYPE_METHOD)
		alternate.track_set_path(alternate_event, animation_root.get_path_to(self))
		alternate.track_insert_key(alternate_event, 0.35, {"method": "_dispatch_impact", "args": []})
		clips.add_animation("ActionAlt", alternate)
		alternate_action = "ActionAlt"
		alternate_duration = alternate.length
	death_duration = clips.get_animation(mapping.Death).length
	clips.get_animation(mapping.Death).loop_mode = Animation.LOOP_NONE
	for clip: String in [mapping.Idle, mapping.Run]:
		clips.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animator.add_animation_library("", clips)
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(animator)
	if iron:
		tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var machine: AnimationNodeStateMachine = AnimationNodeStateMachine.new()
	var states: Array[String] = []
	for state: String in mapping:
		states.append(state)
	if not alternate_action.is_empty():
		states.append("AttackAlt")
	for state: String in states:
		var node: AnimationNodeAnimation = AnimationNodeAnimation.new()
		node.animation = alternate_action if state == "AttackAlt" else mapping[state]
		machine.add_node(state, node)
	for from: String in states:
		for to: String in states:
			if from != to:
				var transition: AnimationNodeStateMachineTransition = AnimationNodeStateMachineTransition.new()
				transition.xfade_time = 0.1
				machine.add_transition(from, to, transition)
	tree.tree_root = machine
	tree.active = true
	playback = tree.get("parameters/playback")
	playback.start("Idle")
	attacking = false
	impact_pending = false
	dead = false
	if iron:
		_prepare_iron_contact()
		tree.advance(0.0)
	elif not creature and not bronthak and not UNARMED.has(model_name):
		var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
		if quaternius:
			_attach_quaternius(skeleton, "hand_l" if ranged else "hand_r", "bow" if ranged else "sword")
			if not ranged:
				_attach_quaternius(skeleton, "hand_l", "shield")
		else:
			_attach(skeleton, "hand.l" if ranged else "hand.r", "bow" if ranged else "sword")
			if not ranged:
				_attach(skeleton, "hand.l", "shield")
	if not creature:
		_install_hit_flinch(model.find_child("Skeleton3D", true, false) as Skeleton3D)
	if model_name == "Knight":
		_install_knight_cape_cloth(model.find_child("Skeleton3D", true, false) as Skeleton3D)

func _assemble_quaternius(ranged: bool, presentation_id: String) -> Node3D:
	var class_id: String = "ranger" if ranged else "vanguard"
	var base_scene: PackedScene = load(PlayerAppearanceCatalog.base_scene_path(presentation_id))
	var outfit_scene: PackedScene = load(PlayerAppearanceCatalog.outfit_scene_path(class_id, presentation_id))
	if base_scene == null or outfit_scene == null:
		push_error("Quaternius appearance assets could not be loaded.")
		return Node3D.new()
	var assembled: Node3D = base_scene.instantiate() as Node3D
	var outfit: Node3D = outfit_scene.instantiate() as Node3D
	var base_skeleton: Skeleton3D = assembled.find_child("Skeleton3D", true, false) as Skeleton3D
	var outfit_skeleton: Skeleton3D = outfit.find_child("Skeleton3D", true, false) as Skeleton3D
	if base_skeleton == null or outfit_skeleton == null:
		outfit.free()
		assembled.free()
		push_error("Quaternius base/outfit skeleton is missing.")
		return Node3D.new()
	for mesh_node: Node in outfit_skeleton.get_children():
		if mesh_node is MeshInstance3D:
			outfit_skeleton.remove_child(mesh_node)
			mesh_node.owner = null
			base_skeleton.add_child(mesh_node)
			(mesh_node as MeshInstance3D).skeleton = NodePath("..")
	outfit.free()
	return assembled

func _attach_quaternius(skeleton: Skeleton3D, bone: String, weapon: String) -> void:
	if skeleton == null or skeleton.find_bone(bone) < 0:
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var item: Node3D = WEAPONS[weapon].instantiate()
	attachment.add_child(item)
	item.scale = Vector3.ONE * (0.42 if weapon == "sword" else 0.5 if weapon == "shield" else 0.38)
	if weapon == "bow":
		item.rotation_degrees = Vector3(0, -90.0, 90.0)
	else:
		item.rotation_degrees.y = -90.0 if bone == "hand_l" else 90.0

func _install_knight_cape_cloth(skeleton: Skeleton3D) -> void:
	if skeleton == null or not ClassDB.class_exists("BoneClothSimulator3D"):
		return
	var cape: MeshInstance3D = model.find_child("Knight_Cape", true, false) as MeshInstance3D
	if cape == null or cape.mesh == null or cape.skin == null:
		return
	var simulator: Node = ClassDB.instantiate("BoneClothSimulator3D") as Node
	if simulator == null:
		return
	simulator.name = "KnightCapeCloth"
	skeleton.add_child(simulator)
	simulator.set("mesh_instance", simulator.get_path_to(cape))
	simulator.set("mesh_point_spacing", 0.04)
	simulator.set("stiffness/value", 0.16)
	simulator.set("stiffness/velocity_damping", 0.75)
	simulator.set("drag/value", 0.18)
	simulator.set("gravity/value", 2.5)
	simulator.set("limit_angle/value", 0.65)
	simulator.set("max_distance/value", 0.22)
	var fixed_paint: int = ClassDB.class_get_integer_constant("BoneClothSimulator3D", "MESH_PAINT_FIXED")
	var moving_paint: int = ClassDB.class_get_integer_constant("BoneClothSimulator3D", "MESH_PAINT_MOVE")
	var rest_vertices: Array[Vector3] = []
	var max_y: float = -INF
	for surface: int in cape.mesh.get_surface_count():
		var arrays: Array = cape.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		if vertices.is_empty() or joints.size() != weights.size() or joints.size() % vertices.size() != 0:
			continue
		var influences_per_vertex: int = joints.size() / vertices.size()
		for vertex: int in vertices.size():
			var rest_position: Vector3 = Vector3.ZERO
			for influence: int in influences_per_vertex:
				var bind: int = joints[vertex * influences_per_vertex + influence]
				var weight: float = weights[vertex * influences_per_vertex + influence]
				if weight <= 0.0 or bind < 0 or bind >= cape.skin.get_bind_count():
					continue
				var bone_name: StringName = cape.skin.get_bind_name(bind)
				var bone: int = skeleton.find_bone(bone_name) if not bone_name.is_empty() else cape.skin.get_bind_bone(bind)
				if bone >= 0:
					rest_position += (skeleton.get_bone_global_rest(bone) * cape.skin.get_bind_pose(bind)) * vertices[vertex] * weight
			rest_vertices.append(rest_position)
			max_y = maxf(max_y, rest_position.y)
	if rest_vertices.is_empty():
		simulator.queue_free()
		return
	var paint: PackedVector4Array = PackedVector4Array()
	var fixed_height: float = max_y - 0.18
	for rest_position: Vector3 in rest_vertices:
		var paint_mode: float = float(fixed_paint) if rest_position.y >= fixed_height else float(moving_paint)
		paint.append(Vector4(rest_position.x, rest_position.y, rest_position.z, paint_mode))
	simulator.set("mesh_paint", paint)
	simulator.set("mesh_paint_spacing", 0.04)

func _install_hit_flinch(skeleton: Skeleton3D) -> void:
	if skeleton == null:
		return
	var names: PackedStringArray = PackedStringArray()
	for candidate in [KAYKIT_FLINCH_BONES, HEAVY_FLINCH_BONES]:
		var found: int = 0
		for bone: String in candidate:
			if skeleton.find_bone(bone) >= 0:
				found += 1
		if found >= 4:
			names = PackedStringArray(candidate)
			break
	if names.is_empty():
		return
	hit_flinch = HIT_FLINCH.new()
	hit_flinch.name = "HitFlinch"
	hit_flinch.hit_bones = names
	skeleton.add_child(hit_flinch)

func react_to_hit(point: Vector3, direction: Vector3, force: float) -> void:
	if hit_flinch == null or hit_flinch.get_parent() == null or direction.length_squared() < 0.0001:
		return
	var side: Vector3 = direction.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	var offset_point: Vector3 = point + side.normalized() * 0.18
	hit_flinch.hit(offset_point, direction.normalized() * clampf(2.0 + force * 0.02, 2.0, 4.0))

func _prepare_iron_contact() -> void:
	iron_skeleton = model.find_child("Skeleton3D", true, false)
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	iron_skin = mesh.skin
	iron_skeleton_frame = model.global_transform.affine_inverse() * iron_skeleton.global_transform
	var arrays: Array = mesh.mesh.surface_get_arrays(0)
	iron_vertices = arrays[Mesh.ARRAY_VERTEX]
	iron_weights = arrays[Mesh.ARRAY_WEIGHTS]
	iron_joints = arrays[Mesh.ARRAY_BONES]
	iron_support = IRON_SUPPORT.get_meta("indices")
	iron_bindings.clear()
	for binding: int in range(iron_skin.get_bind_count()):
		var bone_name: StringName = iron_skin.get_bind_name(binding)
		iron_bindings.append(iron_skeleton.find_bone(bone_name) if not bone_name.is_empty() else iron_skin.get_bind_bone(binding))

func _process(delta: float) -> void:
	if iron:
		tree.advance(delta)
		_ground_iron_blend()

func _ground_iron_blend() -> void:
	model.position.y = 0.0
	if playback.get_fading_from_node().is_empty():
		return
	iron_skeleton.force_update_all_bone_transforms()
	var rows: PackedVector3Array = PackedVector3Array()
	var offsets: PackedFloat32Array = PackedFloat32Array()
	for binding: int in range(iron_bindings.size()):
		var pose: Transform3D = iron_skeleton_frame * iron_skeleton.get_bone_global_pose(iron_bindings[binding]) * iron_skin.get_bind_pose(binding)
		rows.append(Vector3(pose.basis.x.y, pose.basis.y.y, pose.basis.z.y))
		offsets.append(pose.origin.y)
	var minimum: float = INF
	# Death blends enter the upright opening; later body contact is baked into the clip.
	for vertex: int in iron_support:
		var height: float = 0.0
		for influence: int in range(4):
			var index: int = vertex * 4 + influence
			if iron_weights[index] > 0:
				var joint: int = iron_joints[index]
				height += (rows[joint].dot(iron_vertices[vertex]) + offsets[joint]) * iron_weights[index]
		minimum = minf(minimum, height)
	model.position.y = maxf(0.0, 0.002 - minimum)

func _attach(skeleton: Skeleton3D, bone: String, weapon: String) -> void:
	if skeleton.find_bone(bone) < 0:
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var item: Node3D = WEAPONS[weapon].instantiate()
	attachment.add_child(item)

func locomotion(moving: bool, delta: float) -> void:
	if dead:
		return
	if attacking:
		remaining -= delta
		if remaining > 0:
			return
		attacking = false
		attack_finished.emit()
	var state: StringName = &"Run" if moving else &"Idle"
	if playback.get_current_node() != state:
		playback.travel(state)

func start_attack(alternate: bool = false) -> bool:
	if attacking or dead:
		return false
	var use_alternate: bool = alternate and not alternate_action.is_empty()
	attacking = true
	impact_pending = true
	remaining = (alternate_duration if use_alternate else attack_duration) + 0.05
	playback.travel("AttackAlt" if use_alternate else "Attack")
	return true

func _dispatch_impact() -> void:
	if attacking and not dead and impact_pending:
		impact_pending = false
		impact.emit()

func show_death() -> void:
	dead = true
	attacking = false
	impact_pending = false
	playback.travel("Death")
