extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game: Node3D = GAME.instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	game.state.new_campaign()
	game.hud.close_panel()
	game.hud.intro_panel.hide()
	game.hud.show_region("Ruínas do Juramento")
	for i: int in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png("/tmp/veu_hud_nova.png")
	print("CAPTURE saved ", image.get_size())
	quit(0)
