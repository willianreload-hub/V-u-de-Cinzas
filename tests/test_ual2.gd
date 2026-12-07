extends SceneTree

var checks: int = 0
var failures: Array[String] = []
var impacts: int = 0

func _init() -> void:
	call_deferred("run")

func count_impact() -> void:
	impacts += 1

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func run() -> void:
	var visual: CharacterVisual = CharacterVisual.new()
	root.add_child(visual)
	visual.configure("Iron", false)
	visual.set_process(false)
	var skeleton: Skeleton3D = visual.model.find_child("Skeleton3D", true, false)
	var machine: AnimationNodeStateMachine = visual.tree.tree_root
	var idle: AnimationNodeAnimation = machine.get_node("Idle") as AnimationNodeAnimation
	var attack_alt: AnimationNodeAnimation = machine.get_node("AttackAlt") as AnimationNodeAnimation
	check(visual.clips.has_animation("UAL2_Idle_Shield") and visual.clips.has_animation("UAL2_Sword_Regular_A_Rec"), "UAL2 clips were baked into the Vanguard library")
	check(idle != null and idle.animation == "UAL2_Idle_Shield", "Vanguard idle uses the retargeted shield stance")
	check(attack_alt != null and attack_alt.animation == "ActionAlt", "alternate attack state drives the UAL2 sword clip")
	check(is_equal_approx(visual.clips.get_animation("UAL2_Idle_Shield").length, 2.5) and visual.clips.get_animation("UAL2_Idle_Shield").loop_mode == Animation.LOOP_LINEAR, "shield idle keeps source length and loops")
	check(visual.alternate_action == "ActionAlt" and is_equal_approx(visual.alternate_duration, 29.0 / 30.0), "alternate attack duration follows the source clip")
	var bad_tracks: int = 0
	for clip: String in ["UAL2_Idle_Shield", "UAL2_Sword_Regular_A_Rec", "ActionAlt"]:
		var animation: Animation = visual.clips.get_animation(clip)
		for track: int in animation.get_track_count():
			if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			if skeleton.find_bone(String(animation.track_get_path(track).get_concatenated_subnames())) < 0:
				bad_tracks += 1
	check(bad_tracks == 0, "every retargeted rotation track names an existing Iron bone")
	var alternate: Animation = visual.clips.get_animation("ActionAlt")
	var event: int = alternate.get_track_count() - 1
	check(alternate.loop_mode == Animation.LOOP_NONE and alternate.track_get_type(event) == Animation.TYPE_METHOD and is_equal_approx(alternate.track_get_key_time(event, 0), 0.35), "alternate attack carries one impact event at humanoid timing")
	var impacts_before: int = impacts
	visual.impact.connect(count_impact)
	check(visual.start_attack(true), "alternate attack begins")
	visual.tree.advance(0.001)
	await process_frame
	check(visual.playback.get_current_node() == "AttackAlt", "tree reaches the alternate attack state")
	check(not visual.start_attack(true), "duplicate alternate attack rejected")
	for step: int in 18:
		visual.tree.advance(1.0 / 72.0)
		await process_frame
		await process_frame
	check(impacts == impacts_before, "alternate impact waits for its method key")
	for step: int in 12:
		visual.tree.advance(1.0 / 72.0)
		await process_frame
		await process_frame
	check(impacts == impacts_before + 1, "alternate method key emits one impact")
	for step: int in 20:
		visual.tree.advance(1.0 / 72.0)
		await process_frame
		await process_frame
	check(impacts == impacts_before + 1, "alternate attack does not repeat damage")
	visual.locomotion(false, 1.2)
	visual.tree.advance(0.0)
	check(visual.playback.get_current_node() == "Idle" and idle.animation == "UAL2_Idle_Shield", "alternate attack returns to the shield idle")
	visual.tree.active = false
	root.remove_child(visual)
	visual.free()
	print("UAL2 TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
