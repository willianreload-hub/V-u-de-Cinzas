extends SceneTree
## Captura de QA do layout: SCREEN=menu|criacao|hud|dialogo|loja OUT=caminho.png
## Rodar com xvfb-run e --resolution WxH em cada resolução alvo.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	Engine.time_scale = 5.0
	var screen: String = OS.get_environment("SCREEN")
	var out: String = OS.get_environment("OUT")
	if screen in ["menu", "criacao"]:
		var menu: Control = load("res://features/menu/main_menu.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		await process_frame
		if menu.account.needs_account():
			menu.account.create_account("Captura")
			menu.account_overlay.visible = false
			menu._refresh()
		if screen == "criacao":
			menu._open_creation()
	else:
		var game: Node3D = load("res://features/world/main.tscn").instantiate()
		game.persistence_enabled = false
		root.add_child(game)
		for step: int in 6:
			await physics_frame
		game.hud._dismiss_intro()
		game.hud.close_panel()
		if screen == "loja":
			game.hud.open_service("potions")
		elif screen == "dialogo":
			if not game.npcs.is_empty():
				var npc_node: Node3D = game.npcs[0].get("node")
				game.player.global_position = npc_node.global_position + Vector3(0, 0, 2.5)
			game._talk()
			await create_timer(2.5).timeout
	await create_timer(0.25).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var err: Error = image.save_png(out)
	print("CAPTURE_LAYOUT %s %s %s" % [screen, out, error_string(err)])
	quit(0 if err == OK else 1)
