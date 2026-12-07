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
	var visual: CharacterVisual = CharacterVisual.new()
	root.add_child(visual)
	visual.configure("Knight", false)
	await process_frame
	var skeleton: Skeleton3D = visual.model.find_child("Skeleton3D", true, false) as Skeleton3D
	var cape: MeshInstance3D = visual.model.find_child("Knight_Cape", true, false) as MeshInstance3D
	check(skeleton != null and skeleton.get_bone_count() == 23, "Knight keeps its original 23-bone rig")
	check(cape != null and cape.mesh != null and cape.skin != null, "Knight cape retains its original skinned mesh")

	if ClassDB.class_exists("BoneClothSimulator3D"):
		var simulator: Node = skeleton.get_node_or_null("KnightCapeCloth") if skeleton != null else null
		check(simulator != null, "Bone Cloth is attached only to the Knight cape")
		if simulator != null:
			var configured_path: NodePath = simulator.get("mesh_instance")
			check(configured_path == simulator.get_path_to(cape), "simulator targets the cape mesh, not body bones")
			var paint: PackedVector4Array = simulator.get("mesh_paint")
			var fixed_points: int = 0
			var moving_points: int = 0
			var fixed_mode: int = ClassDB.class_get_integer_constant("BoneClothSimulator3D", "MESH_PAINT_FIXED")
			var moving_mode: int = ClassDB.class_get_integer_constant("BoneClothSimulator3D", "MESH_PAINT_MOVE")
			for point: Vector4 in paint:
				if is_equal_approx(point.w, float(fixed_mode)):
					fixed_points += 1
				elif is_equal_approx(point.w, float(moving_mode)):
					moving_points += 1
			check(not paint.is_empty() and fixed_points > 0 and moving_points > 0, "cape paint pins the shoulder band and simulates the lower cloth")
			check(float(simulator.get("mesh_point_spacing")) > 0.0, "mesh simulation has a bounded point spacing")
			await process_frame
			await process_frame
			check(cape.get_node_or_null("BoneClothPoints") != null, "native mesh simulator creates its runtime cloth copy")
	else:
		check(visual.model.find_child("KnightCapeCloth", true, false) == null, "missing native extension safely leaves the cape on its animated rig")

	visual.queue_free()
	await process_frame
	print("BONE CLOTH TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
