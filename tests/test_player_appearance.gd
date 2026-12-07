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
	check(PlayerAppearanceCatalog.supports("vanguard", "masculine"), "vanguard supports masculine appearance")
	check(PlayerAppearanceCatalog.supports("vanguard", "feminine"), "vanguard supports feminine appearance")
	check(PlayerAppearanceCatalog.supports("ranger", "masculine"), "ranger supports masculine appearance")
	check(PlayerAppearanceCatalog.supports("ranger", "feminine"), "ranger supports feminine appearance")
	check(not PlayerAppearanceCatalog.supports("mage", "feminine"), "legacy classes stay outside appearance catalog")
	check(PlayerAppearanceCatalog.normalize("vanguard", "unknown") == PlayerAppearanceCatalog.DEFAULT_PRESENTATION, "unknown presentation normalizes safely")
	for presentation_id: String in PlayerAppearanceCatalog.PRESENTATIONS:
		for class_id: String in ["vanguard", "ranger"]:
			var ranged: bool = class_id == "ranger"
			var model_name: String = "Ranger" if ranged else "Iron"
			var visual: CharacterVisual = CharacterVisual.new()
			root.add_child(visual)
			visual.configure(model_name, ranged, presentation_id)
			var skeleton: Skeleton3D = visual.model.find_child("Skeleton3D", true, false) as Skeleton3D
			var animator: AnimationPlayer = visual.model.find_child("AnimationPlayer", true, false) as AnimationPlayer
			check(skeleton != null, "%s %s assembles skeleton" % [presentation_id, class_id])
			check(animator != null and animator.has_animation("UAL_Idle"), "%s %s loads idle clip" % [presentation_id, class_id])
			check(skeleton != null and skeleton.find_bone("hand_r") >= 0 and skeleton.find_bone("hand_l") >= 0, "%s %s exposes Quaternius hand bones" % [presentation_id, class_id])
			var expected_attachments: int = 1 if ranged else 2
			check(_attachments(skeleton) == expected_attachments, "%s %s attaches class equipment" % [presentation_id, class_id])
			check(visual.hit_flinch != null, "%s %s installs hit reaction" % [presentation_id, class_id])
			check(visual.start_attack(), "%s %s starts attack" % [presentation_id, class_id])
			var impacts: Array[int] = [0]
			visual.impact.connect(func() -> void: impacts[0] += 1)
			visual._dispatch_impact()
			check(impacts[0] == 1, "%s %s preserves impact signal" % [presentation_id, class_id])
			visual.locomotion(true, visual.attack_duration + 0.1)
			check(not visual.attacking, "%s %s completes attack state" % [presentation_id, class_id])
			visual.show_death()
			check(visual.dead, "%s %s enters death state" % [presentation_id, class_id])
			root.remove_child(visual)
			visual.free()
			await process_frame
	print("PLAYER APPEARANCE TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _attachments(skeleton: Skeleton3D) -> int:
	if skeleton == null:
		return 0
	var count: int = 0
	for child: Node in skeleton.get_children():
		if child is BoneAttachment3D:
			count += 1
	return count
