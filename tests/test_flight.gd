extends SceneTree

const CATALOG: GameCatalog = preload("res://features/progression/game_catalog.tres")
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
	var body: CharacterBody3D = CharacterBody3D.new()
	root.add_child(body)
	var flight: FlightComponent = FlightComponent.new()
	root.add_child(flight)
	flight.setup(body, CATALOG)
	check(flight.is_grounded() and flight.cooldown == 0.0, "flight starts grounded and ready")
	flight.tick(0.016, true)
	check(is_equal_approx(flight.stamina, CATALOG.fly_stamina), "grounded flight keeps full stamina")
	check(flight.request_jump(), "jump request accepted on the ground")
	flight.tick(0.016, true)
	check(flight.state == FlightComponent.State.AIR and is_equal_approx(body.velocity.y, CATALOG.jump_impulse), "jump applies the configured impulse")
	check(not flight.request_jump(), "airborne request does not allow a double jump")
	flight.tick(0.1, false)
	check(flight.state == FlightComponent.State.AIR and flight.coyote == 0.0, "jump state persists while airborne")
	body.velocity.y = 0.0
	flight.tick(0.1, true)
	check(flight.state == FlightComponent.State.GROUND, "jump landing returns to the ground")
	check(flight.cooldown == 0.0, "a normal jump does not spend the glider cooldown")

	check(flight.toggle_glide(Vector3(0, 0, -1), 5.0), "takeoff accepted from the ground")
	check(flight.state == FlightComponent.State.TAKEOFF and flight.is_gliding(), "takeoff enters the flying state")
	check(body.velocity.y > 0.0 and body.velocity.z < 0.0, "takeoff lifts and boosts forward")
	check(is_equal_approx(flight.ceiling_y, body.position.y + CATALOG.fly_ceiling), "ceiling follows the takeoff altitude")
	flight.tick(CATALOG.fly_takeoff_time + 0.01, false)
	check(flight.state == FlightComponent.State.GLIDE, "takeoff settles into the glide")
	var stamina_before: float = flight.stamina
	flight.tick(0.5, false)
	check(flight.stamina < stamina_before, "gliding drains stamina")
	flight.set_descend(true)
	check(flight.state == FlightComponent.State.DIVE, "descending switches to a dive")
	flight.set_descend(false)
	check(flight.state == FlightComponent.State.GLIDE, "releasing descend returns to the glide")
	body.position.y = flight.ceiling_y + 3.0
	body.velocity.y = 4.0
	flight.tick(0.016, false)
	check(is_equal_approx(body.position.y, flight.ceiling_y) and body.velocity.y <= 0.0, "ceiling clamps altitude and upward speed")
	body.position.y = 0.0
	body.velocity.y = 0.0
	flight.tick(0.1, true)
	check(flight.state == FlightComponent.State.GROUND and is_equal_approx(flight.cooldown, CATALOG.fly_cooldown), "gliding into the ground lands and starts the cooldown")
	flight.reset()
	check(flight.toggle_glide(Vector3.ZERO, 5.0), "glider opens again after landing")
	flight.tick(CATALOG.fly_takeoff_time + 0.01, false)
	check(flight.toggle_glide(Vector3.ZERO, 5.0), "glider closes on the second input")
	check(flight.state == FlightComponent.State.AIR and is_equal_approx(flight.cooldown, CATALOG.fly_cooldown), "closing the glider starts the cooldown")
	check(not flight.toggle_glide(Vector3.ZERO, 5.0), "cooldown blocks an immediate takeoff")
	check(flight.cooldown_ratio() > 0.0 and flight.cooldown_ratio() <= 1.0, "cooldown ratio stays normalized")
	body.velocity.y = 0.0
	var stamina_air: float = flight.stamina
	flight.tick(CATALOG.fly_cooldown + 0.1, true)
	check(flight.state == FlightComponent.State.GROUND and flight.cooldown == 0.0, "grounded time clears the cooldown")
	check(flight.stamina > stamina_air, "grounded time regenerates stamina")

	check(flight.toggle_glide(Vector3(0, 0, 1), 5.0), "takeoff works again after the cooldown")
	flight.tick(CATALOG.fly_takeoff_time + 0.01, false)
	flight.stamina = 0.5
	flight.tick(0.1, false)
	check(flight.state == FlightComponent.State.AIR and flight.cooldown > 0.0, "empty stamina closes the glider")
	flight.reset()
	check(flight.is_grounded() and is_equal_approx(flight.stamina, CATALOG.fly_stamina) and flight.cooldown == 0.0, "reset restores the ground state")

	flight.tick(0.016, true)
	flight.tick(0.016, false)
	check(flight.state == FlightComponent.State.AIR and flight.coyote > 0.0, "walking off a ledge opens the coyote window")
	check(flight.request_jump(), "coyote jump request is accepted")
	flight.tick(0.016, false)
	check(is_equal_approx(body.velocity.y, CATALOG.jump_impulse), "coyote jump applies the impulse")

	print("FLIGHT TESTS: %d checks, %d failures" % [checks, failures])
	body.queue_free()
	flight.queue_free()
	await process_frame
	quit(1 if failures else 0)
