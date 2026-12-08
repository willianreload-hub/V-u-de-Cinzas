extends SceneTree
var checks: int = 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func check(c: bool, d: String) -> void:
	checks += 1
	if not c:
		failures.append(d)
		printerr("FAIL: " + d)
func run() -> void:
	var vfx: SkillVfx = SkillVfx.new()
	root.add_child(vfx)
	await process_frame
	vfx.shockwave(Vector3.ZERO, 5.0, 3)
	vfx.fire_burst(Vector3(2, 0, 0), 2)
	vfx.zap(Vector3(-2, 0, 0))
	vfx.blood(Vector3(0, 0, 2))
	vfx.heal_glow(Vector3.ZERO)
	check(vfx.get_child_count() >= 6, "skill vfx spawns effects")
	var actor: Node3D = Node3D.new()
	root.add_child(actor)
	vfx.status_aura(actor, "burn")
	check(actor.get_node_or_null("StatusAura") != null, "status aura attaches")
	vfx.shield_bubble(actor)
	check(actor.get_child_count() >= 2, "shield bubble attaches")
	await create_timer(0.3).timeout
	print("SKILL VFX TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
