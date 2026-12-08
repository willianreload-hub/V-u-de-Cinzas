extends SceneTree
## Uso: godot --path . -s tools/capture_scene.gd -- <cena.tscn> <saida.png> [frames]
func _init() -> void:
	call_deferred("run")
func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://features/menu/main_menu.tscn"
	var out: String = args[1] if args.size() > 1 else "/tmp/capture.png"
	var frames: int = int(args[2]) if args.size() > 2 else 30
	var node: Node = load(scene_path).instantiate()
	if node.get("persistence_enabled") != null:
		node.set("persistence_enabled", false)
	root.add_child(node)
	if args.size() > 3:
		var target: Node = node
		var method: String = args[3]
		if method.contains("."):
			var parts: PackedStringArray = method.split(".")
			target = node.get(parts[0])
			method = parts[1]
		if target != null and target.has_method(method):
			if args.size() > 4:
				target.call(method, args[4])
			else:
				target.call(method)
	for i: int in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("CAPTURE saved ", out)
	quit(0)
