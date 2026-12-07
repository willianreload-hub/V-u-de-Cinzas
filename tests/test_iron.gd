extends SceneTree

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
	var visual: CharacterVisual = CharacterVisual.new()
	root.add_child(visual)
	visual.configure("Iron", false)
	var skeleton: Skeleton3D = visual.model.find_child("Skeleton3D", true, false) as Skeleton3D
	check(visual.model.name == "Iron", "explicit legacy Iron configuration remains available")
	check(skeleton != null and skeleton.get_bone_count() == 67, "legacy Iron retains its original rig")
	check(skeleton != null and skeleton.find_bone("weapon_r") >= 0, "legacy Iron retains its integrated weapon bone")
	check(visual.clips.has_animation("Sword_Regular_B_Rec"), "legacy Iron keeps its combat clip")
	check(visual.clips.has_animation("UAL2_Idle_Shield"), "legacy Iron keeps its supplemental UAL2 idle")
	check(visual.hit_flinch != null, "legacy Iron keeps hit reaction support")
	check(visual.start_attack(), "legacy Iron can start an attack")
	visual.show_death()
	check(visual.dead, "legacy Iron can enter the death state")
	root.remove_child(visual)
	visual.free()
	print("IRON COMPATIBILITY TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
