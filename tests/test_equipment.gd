extends SceneTree

var checks: int = 0
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func run() -> void:
	var world: WorldBuilder = WorldBuilder.new()
	root.add_child(world)
	world.build()
	var environment: WorldEnvironment = world.find_children("*", "WorldEnvironment", false, false)[0]
	check(environment.environment.sky != null, "metal equipment has an environment reflection source")
	check(environment.environment.reflected_light_source == Environment.REFLECTION_SOURCE_SKY, "metal reflections remain enabled with solid background")
	world.queue_free()
	await process_frame
	for key: String in ["sword", "shield", "bow"]:
		check(CharacterVisual.WEAPONS[key].resource_path == "res://assets/equipment/%s/artifact.glb" % key, "original GLB selected: " + key)
	for model_name: String in ["Knight", "Ranger", "Barbarian", "Mage"]:
		var visual: CharacterVisual = CharacterVisual.new()
		root.add_child(visual)
		var ranged: bool = model_name == "Ranger"
		visual.configure(model_name, ranged)
		await process_frame
		var skeleton: Skeleton3D = visual.model.find_child("Skeleton3D", true, false)
		check(skeleton.get_bone_count() == 23, model_name + " skeleton unchanged")
		var attachments: Array[Node] = skeleton.find_children("*", "BoneAttachment3D", false, false)
		check(attachments.size() == (1 if ranged else 2), model_name + " attachment count")
		for node: Node in attachments:
			var attachment: BoneAttachment3D = node as BoneAttachment3D
			var item: Node3D = attachment.get_child(0) as Node3D
			var expected_name: String = "BowGripRoot" if ranged else ("SwordGripRoot" if attachment.bone_name == "hand.r" else "ShieldGripRoot")
			var grip: Node3D = item.get_node_or_null(NodePath(expected_name)) as Node3D
			check(grip != null, model_name + " semantic grip root: " + expected_name)
			check(grip != null and grip.transform.is_equal_approx(Transform3D.IDENTITY), model_name + " semantic grip frame unchanged")
			check(item.transform.is_equal_approx(Transform3D.IDENTITY), model_name + " imported root frame unchanged")
			check(item.find_children("*", "MeshInstance3D", true, false).size() > 1, model_name + " multipart equipment geometry")
			var bone: int = skeleton.find_bone(attachment.bone_name)
			var pose: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bone)
			check(item.global_position.distance_to(pose.origin) < 0.001, model_name + " grip follows hand")
		visual.start_attack()
		await create_timer(visual.attack_duration + 0.15).timeout
		visual.locomotion(false, visual.attack_duration + 0.15)
		check(not visual.attacking and visual.tree.active, model_name + " animation returns without detached equipment")
		visual.show_death()
		await process_frame
		check(visual.dead, model_name + " death state remains functional")
		visual.queue_free()
		await process_frame
	print("EQUIPMENT TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
