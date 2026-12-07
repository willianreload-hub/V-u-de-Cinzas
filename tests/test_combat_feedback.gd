extends SceneTree

const ActorScript = preload("res://features/character/combat_actor.gd")
const FeedbackScript = preload("res://features/combat/combat_feedback.gd")

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func twist_of(actor: Node3D) -> float:
	var maximum: float = 0.0
	for bone: String in ["hips", "spine", "chest", "head"]:
		maximum = maxf(maximum, actor.visual.hit_flinch.get_twist_deg(bone))
	return maximum

func step_flinch(actor: Node3D) -> void:
	for i: int in 2:
		actor.visual.hit_flinch._process_modification()

func run() -> void:
	var actor: Node3D = ActorScript.new()
	actor.set_physics_process(false)
	root.add_child(actor)
	actor.configure("Knight", false, 100, "Teste")
	check(actor.visual.hit_flinch != null, "flinch installed on KayKit skeleton")
	if actor.visual.hit_flinch != null:
		check(actor.visual.hit_flinch.get_skeleton() != null, "flinch has a skeleton")
		check(actor.visual.hit_flinch.hit_bones.size() >= 4, "flinch has hit bones")
		actor.visual.react_to_hit(actor.position + Vector3(0, 1.2, 0), Vector3(1, 0, 0), 30.0)
		step_flinch(actor)
		check(twist_of(actor) > 0.1, "hit twists the nearest bones")
		actor.visual.react_to_hit(actor.position, Vector3.ZERO, 10.0)
		check(twist_of(actor) > 0.1, "zero direction is ignored without clearing the pose")
	actor.queue_free()

	for heavy_name: String in ["Iron", "Bronthak"]:
		var heavy: Node3D = ActorScript.new()
		heavy.set_physics_process(false)
		root.add_child(heavy)
		heavy.configure(heavy_name, false, 100, "Teste")
		check(heavy.visual.hit_flinch != null, "flinch installed on %s skeleton" % heavy_name)
		heavy.queue_free()

	var feedback: Node3D = FeedbackScript.new()
	root.add_child(feedback)
	check(feedback.active_count() == 0, "feedback starts empty")
	feedback.play_impact(Vector3(0, 1, 0), Vector3(0, 0, -1), false)
	check(feedback.active_count() == 1, "normal hit spawns one effect")
	var normal: Node = feedback.active[0]
	check(normal is ReebooCombatFX3D, "normal hit uses the VFX addon")
	check(normal.scene_file_path.ends_with("slash_steel_horizontal.tscn"), "normal hit uses the steel slash")
	feedback.play_impact(Vector3(1, 1, 0), Vector3(0, 0, -1), true)
	check(feedback.active_count() == 2, "critical hit spawns a second effect")
	var critical: Node = feedback.active[1]
	check(critical.scene_file_path.ends_with("hit_critical.tscn"), "critical hit uses the critical burst")
	check(critical.effect_scale > normal.effect_scale, "critical burst is larger")

	feedback.queue_free()
	print("COMBAT FEEDBACK TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
