extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")
var checks: int = 0
var failures: Array[String] = []
var impacts: int = 0
var finishes: int = 0
var game: Node3D
var boss: CombatActor
var visual: CharacterVisual
var skeleton: Skeleton3D
var meshes: Array[MeshInstance3D] = []
var mesh_data: Array[Dictionary] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func freeze_visual() -> void:
	visual = boss.visual
	visual.set_process(false)
	skeleton = visual.model.find_child("Skeleton3D", true, false)
	meshes.clear()
	for node: Node in visual.model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node)
	mesh_data.clear()
	for mesh: MeshInstance3D in meshes:
		var data: Dictionary = {"skin": mesh.skin, "bindings": [], "surfaces": []}
		for binding: int in range(mesh.skin.get_bind_count()):
			var name: StringName = mesh.skin.get_bind_name(binding)
			data.bindings.append(skeleton.find_bone(name) if not name.is_empty() else mesh.skin.get_bind_bone(binding))
		for surface: int in range(mesh.mesh.get_surface_count()):
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			data.surfaces.append({"vertices": arrays[Mesh.ARRAY_VERTEX], "weights": arrays[Mesh.ARRAY_WEIGHTS], "joints": arrays[Mesh.ARRAY_BONES]})
		mesh_data.append(data)

func advance(seconds: float) -> void:
	for step: int in range(int(round(seconds * 72.0))):
		visual.tree.advance(1.0 / 72.0)
		visual.locomotion(false, 1.0 / 72.0)
		await process_frame

func pose(state: String, seconds: float) -> void:
	visual.model.position.y = 0.0
	visual.playback.stop()
	skeleton.reset_bone_poses()
	visual.attacking = false
	visual.impact_pending = false
	visual.dead = state == "Death"
	visual.playback.start(state, true)
	visual.tree.advance(0.0)
	visual.tree.advance(seconds)
	skeleton.force_update_all_bone_transforms()

func contact() -> Dictionary:
	visual.model.position.y = 0.0
	skeleton.force_update_all_bone_transforms()
	var frame: Transform3D = visual.global_transform.affine_inverse() * skeleton.global_transform
	var heights: PackedFloat32Array = PackedFloat32Array()
	for data: Dictionary in mesh_data:
		var skin: Skin = data.skin
		var poses: Array[Transform3D] = []
		for binding: int in range(skin.get_bind_count()):
			poses.append(frame * skeleton.get_bone_global_pose(data.bindings[binding]) * skin.get_bind_pose(binding))
		for surface: Dictionary in data.surfaces:
			var vertices: PackedVector3Array = surface.vertices
			var weights: PackedFloat32Array = surface.weights
			var joints: PackedInt32Array = surface.joints
			for vertex: int in range(vertices.size()):
				var height: float = 0.0
				for influence: int in range(4):
					var index: int = vertex * 4 + influence
					if weights[index] > 0:
						height += (poses[joints[index]] * vertices[vertex]).y * weights[index]
				heights.append(height)
	heights.sort()
	return {"min": heights[0], "p2": heights[int(heights.size() * 0.02)], "max": heights[heights.size() - 1]}

func run() -> void:
	game = GAME.instantiate()
	game.persistence_enabled = false
	game.respawn_time_scale = 0.05
	root.add_child(game)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for actor: CombatActor in game.enemies:
		actor.set_physics_process(false)
	boss = game.enemies[6]
	freeze_visual()
	visual.impact.connect(func(): impacts += 1)
	visual.attack_finished.connect(func(): finishes += 1)
	check(not game.state.persistence_enabled, "campaign save disabled")
	check(boss.visual.model.name == "Bronthak" and skeleton.get_bone_count() == 66, "boss selects Bronthak with 66 bones")
	check(meshes.size() == 3 and mesh_data.all(func(data: Dictionary): return data.skin.get_bind_count() == 66), "three meshes share the 66-joint skin")
	check(skeleton.find_children("*", "BoneAttachment3D", false, false).is_empty(), "spear and shield are baked into the rig")
	check(visual.clips.get_animation_list().size() >= 9 and visual.clips.has_animation("UAL_Idle") and visual.clips.has_animation("UAL_Jog_Fwd"), "source clips and shared UAL locomotion coexist")
	check(is_equal_approx(visual.attack_duration, 23.0 / 24.0), "attack uses one complete source cycle")
	check(is_equal_approx(visual.death_duration, 4.458333), "boss death hold follows full source clip")
	check(visual.clips.get_animation("Death_A").loop_mode == Animation.LOOP_NONE, "death clip does not loop")
	var action: Animation = visual.clips.get_animation("Action")
	var event: int = action.get_track_count() - 1
	check(action.track_get_type(event) == Animation.TYPE_METHOD and action.track_get_key_count(event) == 1 and is_equal_approx(action.track_get_key_time(event, 0), 0.35), "single impact event at humanoid timing")
	check(boss.health.maximum == 350 and boss.damage == 24 and boss.defense == 8, "boss combat stats preserved")
	check(is_equal_approx(boss.collision.shape.radius, 0.42) and is_equal_approx(boss.collision.shape.height, 2.0), "boss collision unchanged")
	check(is_equal_approx(visual.scale.x, 1.1) and is_equal_approx(boss.nameplate.position.y, 3.3), "boss scale and nameplate match model")
	check(boss.nameplate.get_meta("title") == "Guardião do juramento" and boss.visible, "boss keeps title and presence")
	pose("Idle", 1.0)
	var idle: Dictionary = contact()
	pose("Death", 4.5)
	var death: Dictionary = contact()
	check(idle.min >= -0.02 and idle.p2 < 0.15 and idle.max > 1.9 and idle.max < 2.6, "idle body rests on the ground: %s" % idle)
	check(death.min >= -0.5 and death.p2 >= -0.02 and death.p2 < 0.05 and death.max > 0.4 and death.max < 1.6, "death settles onto the ground: %s" % death)
	visual.playback.stop()
	skeleton.reset_bone_poses()
	visual.dead = false
	visual.attacking = false
	visual.impact_pending = false
	visual.playback.start("Idle", true)
	visual.tree.advance(0.0)
	visual.tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	game.player.position = Vector3(0, 0, -29.5)
	boss.position = boss.spawn_position
	var hp: int = game.player.health.current
	check(boss.attack.begin(game.player, 7, false, 0) and visual.start_attack(), "boss begins attack through real components")
	await advance(0.32)
	check(impacts == 0 and game.player.health.current == hp, "impact waits for method key")
	await advance(0.05)
	check(impacts == 1 and game.player.health.current == hp - 7, "one method event produces real damage")
	await advance(0.8)
	check(impacts == 1 and finishes == 1 and not visual.attacking and visual.playback.get_current_node() == "Idle", "attack finishes without duplicate impact")
	boss.attack.tick(2.0)
	check(boss.attack.begin(game.player, 7, false, 0) and visual.start_attack(), "second attack can start")
	await advance(0.1)
	var kills: int = game.state.data.kills
	boss.health.apply_damage(999)
	visual.tree.advance(0.5)
	await process_frame
	check(impacts == 1 and boss.attack.pending_damage == 0 and visual.dead, "death cancels pending hit")
	check(game.state.data.kills == kills + 1, "boss death rewards exactly once")
	await create_timer(3.1 * game.respawn_time_scale).timeout
	check(boss.visible, "corpse stays for the full death clip")
	await create_timer(1.6 * game.respawn_time_scale).timeout
	check(not boss.visible, "corpse hides before respawn")
	await create_timer(5.0 * game.respawn_time_scale).timeout
	check(not boss.visible, "boss keeps the hidden interval")
	await create_timer(16.8 * game.respawn_time_scale).timeout
	skeleton = visual.model.find_child("Skeleton3D", true, false)
	check(boss.visible and not visual.dead and boss.health.current == 350, "boss respawns alive with 350 health")
	check(skeleton.get_bone_count() == 66 and boss.position.is_equal_approx(boss.spawn_position), "respawn preserves rig and spawn location")
	check(game.state.data.kills == kills + 1, "respawn does not reward again")
	print("BRONTHAK TESTS: %d checks, %d failures" % [checks, failures.size()])
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
