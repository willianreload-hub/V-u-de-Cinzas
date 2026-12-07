extends SceneTree

const CATALOG = preload("res://features/progression/game_catalog.tres")
const MODELS: Array[String] = ["SkeletonMinion", "SkeletonWarrior", "SkeletonRogue", "SkeletonMage"]

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func hand_attachments(model: Node) -> Array[BoneAttachment3D]:
	var found: Array[BoneAttachment3D] = []
	for attachment: BoneAttachment3D in model.find_children("*", "BoneAttachment3D", true, false):
		if attachment.bone_name in ["hand.r", "hand.l"]:
			found.append(attachment)
	return found

func run() -> void:
	check(str(CATALOG.enemies["echo_raider"].model) == "SkeletonWarrior", "echo raider wears the skeleton warrior")
	check(str(CATALOG.enemies["mini_herald"].model) == "SkeletonRogue", "mini herald wears the skeleton rogue")
	check(str(CATALOG.enemies["tide_warden"].model) == "SkeletonMage", "tide warden wears the skeleton mage")
	check(str(CATALOG.enemies["raider"].model) == "Creep", "ruin raiders keep the creep silhouette")
	check(str(CATALOG.enemies["boss"].model) == "Bronthak", "Bronthak stays the unique oath guardian")
	for model_name: String in MODELS:
		var visual := CharacterVisual.new()
		root.add_child(visual)
		visual.configure(model_name, false)
		var skeleton: Skeleton3D = visual.model.find_child("Skeleton3D", true, false)
		check(skeleton != null and skeleton.get_bone_count() == 23, "%s keeps the 23-bone KayKit rig" % model_name)
		check(skeleton != null and skeleton.find_bone("hand.r") >= 0 and skeleton.find_bone("hand.l") >= 0, "%s exposes both hand sockets" % model_name)
		check(visual.clips != null and visual.clips.has_animation("Idle_A") and visual.clips.has_animation("Running_A") and visual.clips.has_animation("Death_A"), "%s retains the shared KayKit source clips" % model_name)
		var idle_node: AnimationNodeAnimation = visual.tree.tree_root.get_node("Idle") as AnimationNodeAnimation
		var run_node: AnimationNodeAnimation = visual.tree.tree_root.get_node("Run") as AnimationNodeAnimation
		var attack_node: AnimationNodeAnimation = visual.tree.tree_root.get_node("Attack") as AnimationNodeAnimation
		var death_node: AnimationNodeAnimation = visual.tree.tree_root.get_node("Death") as AnimationNodeAnimation
		check(idle_node.animation == "UAL_Idle" and run_node.animation == "UAL_Jog_Fwd" and attack_node.animation == "Action" and death_node.animation == "UAL_Death01", "%s states use retargeted UAL clips" % model_name)
		await process_frame
		await process_frame
		check(visual.playback.get_current_node() == &"Idle", "%s starts idling" % model_name)
		check(visual.attack_duration > 0.5 and visual.death_duration > 0.3, "%s carries attack and death timings" % model_name)
		check(visual.hit_flinch != null and visual.hit_flinch.get_parent() != null, "%s installs the physical flinch" % model_name)
		var attachments: Array[BoneAttachment3D] = hand_attachments(visual.model)
		if model_name == "SkeletonMage":
			check(attachments.is_empty(), "the skeleton mage casts empty-handed")
		else:
			check(attachments.size() == 2 and attachments[0].get_child_count() == 1 and attachments[1].get_child_count() == 1, "%s holds sword and shield" % model_name)
		check(visual.start_attack(), "%s can start an attack" % model_name)
		check(visual.attacking, "%s locks the attack state" % model_name)
		visual.show_death()
		await process_frame
		check(visual.dead and visual.playback.get_current_node() == &"Death", "%s can die" % model_name)
		visual.queue_free()
	var actor := CombatActor.new()
	root.add_child(actor)
	actor.configure("SkeletonWarrior", false, 130, "Esqueleto")
	var capsule: CapsuleShape3D = actor.collision.shape
	check(is_equal_approx(capsule.radius, 0.42) and is_equal_approx(capsule.height, 2.0), "skeleton actors keep the humanoid capsule")
	check(actor.nameplate.text.contains("Esqueleto"), "skeleton actors keep their title in the rich 3D nameplate")
	check(actor.visual.model != null and actor.visual.hit_flinch != null, "skeleton actors mount the animated visual")
	actor.queue_free()
	print("SKELETON TESTS: %d checks, %d failures" % [checks, failures.size()])
	await process_frame
	quit(0 if failures.is_empty() else 1)
