extends SceneTree

const StatusScript = preload("res://features/combat/status_component.gd")
const HealthScript = preload("res://features/combat/health_component.gd")

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func run() -> void:
	var status: Node = StatusScript.new()
	var health: Node = HealthScript.new()
	root.add_child(status)
	root.add_child(health)
	health.configure(100)

	check(status.apply("burn", 3.0, 5.0), "burn accepted")
	check(status.summary().contains("queimando"), "summary tags burn")
	status.tick(0.5, health)
	check(health.current == 100, "burn waits for full second: %d" % health.current)
	status.tick(0.5, health)
	check(health.current == 95, "burn ticks 5 per second: %d" % health.current)
	status.tick(1.0, health)
	check(health.current == 90, "burn keeps ticking: %d" % health.current)
	status.tick(1.1, health)
	check(not status.effects.has("burn"), "burn expires")

	check(status.apply("slow", 2.0, 0.35), "slow accepted")
	check(is_equal_approx(status.speed_multiplier(), 0.65), "slow reduces speed: %.2f" % status.speed_multiplier())
	status.tick(0.4, health)
	check(is_equal_approx(status.speed_multiplier(), 0.65), "slow persists before expiry")
	status.tick(2.0, health)
	check(is_equal_approx(status.speed_multiplier(), 1.0), "slow expires")

	check(status.apply("stun", 1.0), "stun accepted")
	check(status.is_stunned(), "stun blocks actions")
	check(is_equal_approx(status.speed_multiplier(), 0.0), "stun freezes movement")
	status.tick(1.1, health)
	check(not status.is_stunned(), "stun expires")

	status.apply_shield(30, 5.0)
	check(status.summary().contains("escudo 30"), "summary tags shield")
	check(status.absorb(12) == 0, "shield absorbs full hit")
	check(status.shield_amount == 18, "shield keeps remainder: %d" % status.shield_amount)
	check(status.absorb(25) == 7, "shield leaks overflow: %d" % status.absorb(25))
	check(status.shield_amount == 0, "shield depleted")
	status.tick(1.0, health)
	check(status.shield_amount == 0, "depleted shield stays empty")

	status.apply_shield(10, 1.0)
	status.tick(1.1, health)
	check(status.shield_amount == 0 and not status.summary().contains("escudo"), "shield expires with time")

	status.apply("slow", 3.0, 0.5)
	status.apply_shield(20, 4.0)
	status.clear()
	check(status.effects.is_empty() and status.shield_amount == 0, "clear removes effects and shield")
	check(status.summary().is_empty(), "clear empties summary")

	status.apply("burn", 2.0, 3.0)
	status.apply("burn", 1.0, 1.0)
	check(float(status.effects.burn.time) > 1.9 and is_equal_approx(float(status.effects.burn.power), 3.0), "refresh keeps strongest values")

	var count: int = 0
	for i: int in 3:
		status.tick(0.7, health)
		count += 1
	check(count == 3 and not status.effects.has("burn"), "burn clears after duration")

	print("STATUS TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
