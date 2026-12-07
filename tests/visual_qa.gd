extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")

func _initialize() -> void:
	call_deferred("_open_visual_scene")

func _open_visual_scene() -> void:
	var game: Node3D = GAME.instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	for step: int in 40:
		await physics_frame
	game.hud._dismiss_intro()
	game.hud.close_panel()
	if not game.npcs.is_empty():
		var npc: Dictionary = game.npcs[0]
		var npc_node: Node3D = npc.get("node")
		game.player.global_position = npc_node.global_position + Vector3(0, 0, 3)
		for candidate: CombatActor in game.enemies:
			if candidate.boss:
				candidate.global_position = game.player.global_position + Vector3(2.5, 0, -1.0)
				candidate.spawn_position = candidate.global_position
				candidate.status.apply("burn", 8.0, 0.0)
				game.target = candidate
				break
	game._refresh_npc_nameplates()
	game._refresh_enemy_nameplates()
	await create_timer(1.0).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var output_path: String = OS.get_environment("TEMP").path_join("veu-rich-text-qa.png")
	var save_error: Error = image.save_png(output_path)
	print("VISUAL_QA_CAPTURE: %s (%s)" % [output_path, error_string(save_error)])
	if save_error != OK:
		quit(1)
		return
	game._talk()
	await create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	var dialogue_image: Image = root.get_texture().get_image()
	var dialogue_path: String = OS.get_environment("TEMP").path_join("veu-dialogue-qa.png")
	var dialogue_error: Error = dialogue_image.save_png(dialogue_path)
	print("DIALOGUE_QA_CAPTURE: %s (%s)" % [dialogue_path, error_string(dialogue_error)])
	quit(1 if dialogue_error != OK else 0)
