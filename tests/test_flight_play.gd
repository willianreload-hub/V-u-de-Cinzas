extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")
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
	var game: Node3D = GAME.instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	game.state.new_campaign()
	game._sync_character()
	game.player.position = Vector3(0, 0, 5)
	for enemy: CombatActor in game.enemies:
		enemy.set_physics_process(false)
	await process_frame
	await physics_frame
	check(game.ready_to_play and game.flight.is_grounded(), "game starts grounded in the real physics loop")
	game._command("jump")
	await physics_frame
	await physics_frame
	check(game.flight.state == FlightComponent.State.AIR and game.flight.jumps_used == 1, "first Space jumps in the real physics loop")
	game._command("jump")
	check(game.flight.jumps_used == 2 and game.player.velocity.y > 0.0, "second Space is the double jump")
	Input.action_press("jump")
	game._command("jump")
	check(game.flight.state == FlightComponent.State.TAKEOFF and game.wings.visible, "holding the third Space opens the glider with wings visible")
	await physics_frame
	await physics_frame
	check(game.wings.deploy > 0.1 and game.wings.right_wing.scale.x > 0.45, "wings unfold during live physics")
	check(game.hud.flight_label.text.contains("DECOLANDO") or game.hud.flight_label.text.contains("PLANEIO"), "hud follows the live flight state")
	for frame: int in 30:
		await physics_frame
	check(game.flight.state == FlightComponent.State.GLIDE, "takeoff settles into a live glide")
	check(game.flight.stamina < game.state.catalog.fly_stamina, "live glide drains stamina")
	check(game.hud.flight_bar.value < 100.0, "live hud mirrors the stamina drain")
	check(game.player.visual.rotation.x > 0.15, "live glide tilts the body forward")
	check(game.camera.position.y > game.player.position.y + 8.0, "live camera follows the flight altitude")
	Input.action_press("descend")
	await physics_frame
	check(game.flight.state == FlightComponent.State.DIVE, "holding shift enters a live dive")
	Input.action_release("descend")
	await physics_frame
	check(game.flight.state == FlightComponent.State.GLIDE, "releasing shift returns to the live glide")
	Input.action_release("jump")
	await physics_frame
	check(not game.gliding and game.flight.state == FlightComponent.State.AIR, "releasing Space closes the glider into free fall")
	for frame: int in 20:
		await physics_frame
	check(not game.wings.visible, "wings retract in the real physics loop")
	check(game.glide_cooldown > 0.0 and game.hud.flight_label.text.contains("Recompondo"), "live hud reports the glider cooldown")
	print("FLIGHT PLAY TESTS: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
