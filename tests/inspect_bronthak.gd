extends SceneTree

func _init() -> void:
	call_deferred("run")

func walk(node: Node, indent: String = "") -> void:
	print(indent + str(node.name) + " [" + node.get_class() + "]")
	if node is Skeleton3D:
		print("  BONES ", node.get_bone_count(), " hand_r ", node.find_bone("hand_r"), " hand_l ", node.find_bone("hand_l"), " pelvis ", node.find_bone("pelvis"))
	if node is MeshInstance3D:
		print("  AABB ", node.get_aabb(), " surfaces ", node.mesh.get_surface_count(), " skin binds ", node.skin.get_bind_count() if node.skin else 0)
	if node is AnimationPlayer:
		print("  LIBRARIES ", node.get_animation_library_list())
		for name: String in node.get_animation_list():
			var animation: Animation = node.get_animation(name)
			print("  CLIP ", name, " len ", animation.length, " tracks ", animation.get_track_count(), " path0 ", animation.track_get_path(0) if animation.get_track_count() else "", " loop ", animation.loop_mode)
	for child: Node in node.get_children():
		walk(child, indent + "  ")

func run() -> void:
	var scene: PackedScene = load("res://assets/characters/Bronthak.glb")
	print("PACKED ", scene.get_state().get_node_count())
	var model: Node = scene.instantiate()
	root.add_child(model)
	walk(model)
	quit()
