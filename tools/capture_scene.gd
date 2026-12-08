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
	if args.size() > 3 and node.has_method(args[3]):
		node.call(args[3])
	for i: int in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("CAPTURE saved ", out)
	quit(0)
