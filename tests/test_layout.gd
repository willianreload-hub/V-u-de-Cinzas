extends SceneTree
## Layout responsivo + visual pesado: âncoras em %, moldura 9-slice,
## diálogo compacto inferior, painel com fechar/voltar.

var failures: int = 0
var checks: int = 0

func _check(cond: bool, name: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", name)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "stretch aspect expand")
	var style: StyleBox = UIStyle.panel_box()
	_check(style is StyleBoxTexture, "painel usa moldura 9-slice")
	_check((style as StyleBoxTexture).texture_margin_left >= 48, "margem 9-slice protege cantos")
	var balloon: Node = load("res://features/ui/dialogue_balloon.tscn").instantiate()
	root.add_child(balloon)
	await process_frame
	var panel: Control = balloon.get_node("Balloon/Panel")
	_check(panel.anchor_top >= 0.6, "dialogo na parte inferior")
	_check(panel.anchor_right - panel.anchor_left <= 0.75, "dialogo compacto em largura")
	_check(panel.anchor_bottom - panel.anchor_top <= 0.36, "dialogo compacto em altura")
	balloon.queue_free()
	var game: Node3D = load("res://features/world/main.tscn").instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	for step: int in 20:
		await physics_frame
	game.hud._dismiss_intro()
	game.hud.open_service("potions")
	await process_frame
	_check(game.hud.pane.visible, "loja abre")
	_check(game.hud.pane.anchor_left >= 0.55, "painel lateral em % da tela")
	var buttons: Array[String] = []
	for node: Node in game.hud.pane.find_children("*", "Button", true, false):
		buttons.append((node as Button).text)
	_check(buttons.has("✕"), "botao fechar visivel")
	_check(buttons.has("← Voltar"), "botao voltar visivel")
	_check(game.hud.tutorial_panel.anchor_right <= 0.61, "tutorial nao fica sob painel")
	game.hud.close_panel()
	_check(game.hud.tutorial_panel.anchor_right >= 0.7, "tutorial volta ao centro")
	print("LAYOUT: %d checks, %d falhas" % [checks, failures])
	quit(1 if failures > 0 else 0)
