extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")
var checks: int = 0
var failures: int = 0
var impacts: int = 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func count_impact() -> void:
	impacts += 1

func run() -> void:
	var game: Node3D = GAME.instantiate()
	game.persistence_enabled = false
	game.respawn_time_scale = 0.05
	root.add_child(game)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for actor: CombatActor in game.enemies:
		actor.set_physics_process(false)
	var enemy: CombatActor = game.enemies[0]
	var skeleton: Skeleton3D = enemy.visual.model.find_child("Skeleton3D", true, false)
	check(not game.state.persistence_enabled, "test does not read or write campaign save")
	check(skeleton.get_bone_count() == 56, "Creep rig has 56 bones")
	check(skeleton.find_children("*", "BoneAttachment3D", false, false).is_empty(), "creature has no humanoid weapon attachments")
	check(enemy.visual.clips.get_animation_list().size() == 18, "17 source clips plus bounded combat action")
	check(is_equal_approx(enemy.visual.attack_duration, 1.2), "combat uses one complete source cycle")
	check(is_equal_approx(enemy.collision.shape.radius, 0.55) and is_equal_approx(enemy.collision.shape.height, 2.2), "capsule dimensions match creature")
	check(enemy.visual.clips.get_animation("Creep|Death_Action").loop_mode == Animation.LOOP_NONE, "death clip does not loop")
	enemy.visual.tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	game.player.position = Vector3(0, 0, -8)
	enemy.position = Vector3(0, 0, -9)
	enemy.visual.impact.connect(count_impact)
	var hp: int = game.player.health.current
	check(enemy.attack.begin(game.player, 7, false, 0) and enemy.visual.start_attack(), "creature begins attack")
	enemy.visual.tree.advance(0.0)
	enemy.visual.tree.advance(0.3)
	await process_frame
	check(impacts == 0 and game.player.health.current == hp, "damage waits for contact frame")
	enemy.visual.tree.advance(0.2)
	await process_frame
	check(impacts == 1 and game.player.health.current == hp - 7, "contact dispatches one damage event")
	enemy.visual.tree.advance(0.8)
	await process_frame
	check(impacts == 1 and enemy.attack.pending_damage == 0, "cycle does not duplicate damage")
	enemy.visual.locomotion(false, 1.4)
	enemy.visual.tree.advance(0.15)
	enemy.attack.tick(2.0)
	check(not enemy.visual.attacking, "attack returns to locomotion")
	check(enemy.attack.begin(game.player, 7, false, 0) and enemy.visual.start_attack(), "second attack can start")
	enemy.visual.tree.advance(0.0)
	enemy.visual.tree.advance(0.15)
	var kills: int = game.state.data.kills
	enemy.health.apply_damage(999)
	enemy.health.apply_damage(999)
	enemy.visual.tree.advance(0.6)
	await process_frame
	check(impacts == 1 and enemy.attack.pending_damage == 0 and enemy.visual.dead, "death cancels pending hit")
	check(game.state.data.kills == kills + 1, "death rewards exactly once")
	await create_timer(2.2 * game.respawn_time_scale).timeout
	check(not enemy.visible, "corpse hides before respawn")
	await create_timer(10.2 * game.respawn_time_scale).timeout
	skeleton = enemy.visual.model.find_child("Skeleton3D", true, false)
	check(enemy.visible and not enemy.visual.dead and enemy.health.current == 75, "creature respawns alive")
	check(skeleton.get_bone_count() == 56 and enemy.position.is_equal_approx(enemy.spawn_position), "respawn preserves rig and spawn location")
	check(game.state.data.kills == kills + 1, "respawn does not reward again")
	print("CREEP TESTS: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
