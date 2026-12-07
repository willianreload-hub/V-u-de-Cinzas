extends SceneTree

func _init() -> void:
	call_deferred("run")

func walk(node: Node, indent: String = "") -> void:
	print(indent + str(node.name) + " [" + node.get_class() + "]")
	if node is Skeleton3D:
		print("BONES ", node.get_bone_count(), " ", node.get_bone_name(0))
	if node is AnimationPlayer:
		for name: String in node.get_animation_list():
			var animation: Animation = node.get_animation(name)
			print(name, " ", animation.length, " ", animation.track_get_path(0) if animation.get_track_count() else "")
	for child: Node in node.get_children():
		walk(child, indent + "  ")

func run() -> void:
	for path: String in ["res://assets/characters/Knight.glb", "res://assets/characters/Rig_Medium_General.glb", "res://assets/characters/Rig_Medium_MovementBasic.glb"]:
		print(path)
		var model: Node = load(path).instantiate()
		root.add_child(model)
		walk(model)
		model.free()
	quit()
