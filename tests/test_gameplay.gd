extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")
var checks: int = 0
var failures: int = 0
var game: Node3D
var impacts: int = 0
var audio_event_keys: Array[StringName] = []
var game_audio: Node

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func count_impact() -> void:
	impacts += 1

func record_audio_event(key: StringName, _position: Vector3) -> void:
	audio_event_keys.append(key)

func run() -> void:
	game = GAME.instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	game_audio = root.get_node("GameAudio")
	game_audio.sfx_played.connect(record_audio_event)
	game.state.new_campaign()
	var far_enemy: CombatActor = game.enemies[0]
	game.target = null
	game._refresh_enemy_nameplates()
	check(not far_enemy.nameplate.visible, "distant enemy nameplates stay quiet until near the player")
	check(far_enemy.nameplate.outline_size >= 5, "enemy nameplates use a heavier outline for contrast")
	far_enemy.position = game.player.position + Vector3(0, 0, 6.5)
	game._refresh_enemy_nameplates()
	check(far_enemy.nameplate.visible, "near enemy nameplate reveals its larger title and health")
	far_enemy.position = game.player.position + Vector3(0, 0, 40)
	game.target = far_enemy
	game._refresh_enemy_nameplates()
	check(far_enemy.nameplate.visible, "explicit target remains identified beyond the proximity range")
	game.target = null
	game._refresh_enemy_nameplates()
	game._refresh_npc_nameplates()
	var quest_giver: Dictionary = {}
	for npc: Dictionary in game.npcs:
		if str(npc.get("id", "")) == "iara":
			quest_giver = npc
			break
	check(not quest_giver.is_empty(), "active quest giver NPC is present")
	if not quest_giver.is_empty():
		var giver_label: RichText3D = quest_giver.get("label")
		check(giver_label.visible and giver_label.text.contains("MISSÃO"), "active quest giver displays a visible mission marker")
	game.hud.refresh()
	check(game.hud.subtitle.text.contains("NPC: Vigia Iara"), "HUD identifies the active quest giver when off-screen")
	check(game.hud.travel_button.visible and game.hud.travel_button.size_flags_horizontal == Control.SIZE_EXPAND_FILL, "quest route button remains visible and fills its card")
	check(not game.hud.claim.visible, "quest card does not show a duplicate reward button")
	game.set_physics_process(false)
	for enemy: CombatActor in game.enemies:
		enemy.set_physics_process(false)
	game.player.position = Vector3(0, 0, 5)
	await process_frame
	game.quest_auto_active = true
	game.auto_combat = true
	for _kill: int in game.session.view().quest_target:
		game.session.reward_enemy(false, "raider", false)
		game._update_autoquest_completion()
	check(game.quest_returning and not game.auto_combat, "autoquest stops combat and starts return as soon as the kill target is met")
	check(game.target == null and game.approach_destination.is_finite(), "autoquest clears its combat target and sets a valid NPC return route")
	game.quest_auto_active = true
	game.auto_combat = true
	Input.action_press("move_forward")
	game._physics_process(0.016)
	Input.action_release("move_forward")
	check(not game.quest_auto_active and not game.quest_returning and not game.auto_combat, "manual movement cancels autoquest and stops auto-combat instead of killing forever")
	game.state.new_campaign()
	game._sync_character()
	check(game.ready_to_play and game.enemies.size() == 28, "world and twenty-eight enemies initialized")
	check(game.player.navigation_agent != null and game.enemies[0].navigation_agent != null, "player and enemies own navigation agents")
	check(game._region_ambience("Pouso da Bruma") == &"forest_night" and game._region_surface("Pouso da Bruma") == &"stone", "village uses forest ambience and stone footsteps")
	check(game._region_ambience("Ruínas do Juramento") == &"forest_night" and game._region_surface("Ruínas do Juramento") == &"stone", "ruins use forest ambience and stone footsteps")
	check(game._region_ambience("Vale das Cinzas") == &"forest_night" and game._region_surface("Vale das Cinzas") == &"dirt", "vale uses forest ambience and dirt footsteps")
	check(game._region_ambience("Cripta do Vale") == &"cave" and game._region_surface("Cripta do Vale") == &"stone", "crypt uses cave ambience and stone footsteps")
	check(game._region_ambience("Costa dos Ecos") == &"sea" and game._region_surface("Costa dos Ecos") == &"dirt", "coast uses sea ambience and dirt footsteps")
	check(game._region_ambience("Farol Submerso") == &"sea" and game._region_surface("Farol Submerso") == &"stone", "lighthouse uses sea ambience and stone footsteps")
	check(game.hud.menu_button != null and game.hud.menu_button.text == "Menu" and not game.hud.menu_button.disabled, "hud exposes menu button")
	check(not game.hud.menu_button.pressed.get_connections().is_empty(), "hud menu button is wired")
	check(game.hud.navigation_menu != null and game.hud.navigation_menu.get_popup().get_item_count() == 14, "systems menu keeps every hud tab reachable without a long button row")
	check(game.hud.navigation_menu.get_parent().name == "HeaderRow", "systems navigation sits inside the high-contrast header")
	game.hud.navigation_menu.get_popup().id_pressed.emit(3)
	check(game.hud.current_tab == "Invocação" and game.hud.summon.visible, "systems menu opens the selected panel")
	game.hud.close_panel()
	var skeleton: Skeleton3D = game.player.visual.model.find_child("Skeleton3D", true, false)
	check(game.player.visual.model.find_child("Male_Peasant_Body", true, false) != null and skeleton.get_bone_count() == 65 and skeleton.find_bone("hand_r") >= 0, "Vanguarda uses Quaternius Peasant on the shared rig")
	check(skeleton.find_children("*", "BoneAttachment3D", false, false).size() == 2, "Vanguarda sword and shield attach to Quaternius hands")
	game.player.visual.impact.connect(count_impact)
	var enemy: CombatActor = game.enemies[0]
	enemy.health.configure(200)
	game.target = enemy
	enemy.position = Vector3(0, 0, -10)
	audio_event_keys.clear()
	game._attack(false)
	check(not game.player.visual.attacking and game.player.attack.cooldown == 0, "out of range attack does not spend cooldown")
	check(audio_event_keys.is_empty(), "out-of-range attack emits no SFX")
	game.player.position = Vector3(0, 0, -8)
	game._switch_class("ranger")
	check(game.state.data.class_id == "vanguard", "class change blocked outside village")
	game._attack(false)
	check(game.player.visual.attacking, "attack starts through AnimationTree")
	check(audio_event_keys.has(&"sword_swing"), "started melee attack plays a sword swing")
	check(game.player.attack.cooldown >= 0.9 and game.player.attack.cooldown <= 1.05, "vanguard cadence uses class attack interval")
	check(float(game.state.stats().critical) >= float(game.state.catalog.classes.vanguard.critical), "critical stat feeds combat")
	await create_timer(game.player.visual.attack_duration + 0.35).timeout
	check(impacts == 1 and enemy.health.current < enemy.health.maximum, "method track delivers one real damage impact")
	check(audio_event_keys.has(&"sword_impact"), "positive melee damage plays a sword impact")
	check(not game.player.visual.attacking, "attack returns to locomotion")
	check(game.active_skills.is_empty(), "new character starts with only basic attack")
	check(game.state.learn_skill("van_corte"), "buying first skill from Vael")
	game._sync_character()
	check(game.active_skills.size() == 1 and str(game.active_skills[0].id) == "van_corte", "vanguard skill bar exposes learned skill")
	game.hud.update_skills(game._skill_hud_entries())
	check(game.hud.skill_buttons.size() == 4 and game.hud.skill_buttons[0].icon != null and game.hud.skill_buttons[0].tooltip_text.contains("Corte da aurora"), "hud shows the ready skill icon")
	check(not game.hud.skill_buttons[1].visible, "empty loadout slot stays hidden")
	game._attack(true)
	check(game.skill_cooldowns.get("van_corte", 0.0) > 0.0 and game.player.attack.skill_cooldown == 0.0, "skill uses its own class cooldown")
	var before: int = enemy.health.current
	game._attack(true)
	await create_timer(game.player.visual.attack_duration + 0.35).timeout
	check(impacts == 2 and enemy.health.current < before, "repeated skill input does not duplicate impact")
	var kills: int = game.state.data.kills
	enemy.health.apply_damage(999)
	enemy.health.apply_damage(999)
	check(game.state.data.kills == kills + 1, "enemy rewards exactly once")
	game._travel("home")
	game._switch_class("ranger")
	check(game.state.data.class_id == "ranger" and game.player.health.current == game.player.health.maximum, "return village and ranger selection")
	skeleton = game.player.visual.model.find_child("Skeleton3D", true, false)
	check(skeleton.find_children("*", "BoneAttachment3D", false, false).size() == 1, "Patrulheiro keeps one bow attachment")
	check(game.player.visual.model.find_child("Male_Ranger_Body", true, false) != null, "ranger outfit selected")
	check(game.ride != null and not game.ride.mount_root.visible and game.wings != null and not game.wings.visible, "ride and wing visuals start hidden")
	game._command("mount")
	check(not game.mounted and game.hud.notice.text.contains("montaria"), "mount blocked without active contract")
	game.state.data.contracts["mount_2"] = 1
	check(game.state.equip_contract("mount_2") and game.state.mount_name() == "Lobo das ruínas", "mount contract activates")
	check(is_equal_approx(game.state.mount_ride_speed(), 0.35), "mount exposes its ride speed")
	game.ride.set_mounted(true, Color("65a9e8"), "mount_0")
	check(game.ride.species_id == "mount_0" and game.ride.feature_tags.has("antlers"), "deer contract selects a distinct antlered silhouette")
	check(game.ride.mount_material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "mount coat remains opaque")
	game.ride.set_mounted(true, Color("d99b55"), "mount_3")
	check(game.ride.species_id == "mount_3" and game.ride.feature_tags.has("wings") and game.ride.feature_tags.has("griffin"), "griffin contract selects a winged silhouette")
	game.ride.set_mounted(false)
	game.ride.set_mounted(true, Color("927c59"), "mount_2")
	game._command("mount")
	check(game.mounted and game.ride.mount_root.visible, "mount activates with active contract")
	check(game.ride.species_id == "mount_2" and game.ride.feature_tags.has("wolf"), "active ruin wolf contract selects wolf silhouette")
	check(is_equal_approx(game._movement_speed(), 5.8 * 1.35), "mount multiplies movement speed")
	check(game.player.visual.position.y > 0.5, "rider sits above the mount")
	game._command("mount")
	check(not game.mounted and not game.ride.mount_root.visible, "dismount before jumping")
	game._command("jump")
	game.flight.tick(0.016, true)
	game._command("jump")
	Input.action_press("jump")
	game._command("jump")
	check(game.gliding and game.flight.state == FlightComponent.State.TAKEOFF, "triple jump holding Space opens the glider")
	check(game.wings.visible and game.wings.feather_count == 24, "feathered wings deploy on takeoff")
	game.wings.tick(0.2, game.flight.state)
	check(game.wings.deploy > 0.9 and game.wings.right_wing.scale.x > 0.9, "takeoff unfolds the full wingspan")
	game._update_flight_pose(0.2)
	check(game.player.visual.rotation.x > 0.1, "flight pitches the body forward")
	game.hud.update_flight(true, 0.55, 0.0, "PLANEIO")
	check(is_equal_approx(game.hud.flight_bar.value, 55.0) and game.hud.flight_label.text.contains("PLANEIO"), "flight hud shows stamina and state")
	game.hud.update_flight(false, 0.55, 2.4, "")
	check(game.hud.flight_label.text.contains("Recompondo") and game.hud.flight_hint.text.contains("Aguarde"), "flight hud shows the glider cooldown")
	check(game.player.gliding and game.player.velocity.y >= 0.0, "glider opens without an upward launch")
	check(is_equal_approx(game._movement_speed(), 5.8 * game.state.catalog.fly_speed), "glider adds forward speed")
	game._attack(false)
	check(not game.player.visual.attacking and game.hud.notice.text.contains("planador"), "gliding blocks attacks")
	check(not game._cast_skill(0) and game.hud.notice.text.contains("planador"), "gliding blocks skills")
	game.flight.tick(0.05, false)
	game.player._physics_process(0.05)
	var apex: float = game.player.velocity.y
	game.flight.tick(0.25, false)
	game.player._physics_process(0.25)
	check(game.player.velocity.y < apex and game.player.velocity.y >= -game.state.catalog.fly_fall_speed - 0.01, "glide descent is slowed and capped")
	Input.action_release("jump")
	game.flight.close_glider()
	check(not game.gliding and not game.player.gliding, "releasing Space closes the glider")
	game.wings.tick(0.2, game.flight.state)
	check(not game.wings.visible, "wings retract when the glider closes")
	check(game.glide_cooldown > 0.0, "glider starts cooldown")
	game._command("jump")
	check(not game.gliding and game.hud.notice.text.contains("recompõe"), "glider blocked during cooldown")
	game.player.velocity.y = 0.0
	game.flight.tick(0.1, true)
	game.player.position = Vector3(0, 0, 5)
	game._command("mount")
	check(game.mounted, "player remounts")
	game.target = null
	game._attack(false)
	check(not game.mounted and game.player.visual.position.y == 0.0, "attacking dismounts the player")
	game._travel("vale")
	check(game.traveling and game.destination == Vector3(0, 0, -50), "travel reaches the vale")
	game._travel("dungeon")
	check(game.traveling and game.destination == Vector3(0, 0, -72), "travel reaches the crypt")
	game._travel("home")
	check(not game.traveling and game.player.position == Vector3(0, 0, 5), "travel home resets the run")
	var ranged_enemy: CombatActor = game.enemies[1]
	ranged_enemy.position = Vector3(0, 0, -5)
	game.target = ranged_enemy
	audio_event_keys.clear()
	game._attack(false)
	check(game.player.attack.cooldown > 1.0, "ranger cadence is slower per shot")
	check(audio_event_keys.has(&"bow_shot"), "started ranged attack plays a bow shot")
	await create_timer(game.player.visual.attack_duration + 0.35).timeout
	check(ranged_enemy.health.current < ranged_enemy.health.maximum and impacts == 3, "bow animation delivers ranged damage")
	check(audio_event_keys.has(&"bow_impact"), "positive ranged damage plays a bow impact")
	var hp_before: int = game.player.health.current
	ranged_enemy.position = Vector3(0, 0, -31)
	audio_event_keys.clear()
	game._resolve_hit(game.player, 50, false, ranged_enemy)
	check(game.player.health.current == hp_before, "delayed impact outside range blocked")
	check(audio_event_keys.is_empty(), "rejected out-of-range hit emits no impact SFX")
	var boss: CombatActor
	var warden: CombatActor
	var vale_raiders: int = 0
	for candidate: CombatActor in game.enemies:
		match str(candidate.get_meta("archetype", "")):
			"boss":
				boss = candidate
			"crypt_warden":
				warden = candidate
			"vale_raider":
				vale_raiders += 1
	check(vale_raiders == 4 and warden != null, "vale raiders and crypt warden spawned")
	check(not game._enemy_awake(warden), "crypt warden dormant before its contract")
	game.state.data.active_quest = "main_05"
	check(game._enemy_awake(warden), "crypt warden wakes for the crypt contract")
	game.state.data.active_quest = "main_01"
	var echo_raiders: int = 0
	var herald: CombatActor = null
	for candidate: CombatActor in game.enemies:
		match str(candidate.get_meta("archetype", "")):
			"echo_raider":
				echo_raiders += 1
			"echo_herald":
				herald = candidate
	check(echo_raiders == 10 and herald != null, "coast raiders and echo herald spawned")
	check(not game._enemy_awake(herald), "echo herald dormant before the lighthouse contract")
	game.state.data.active_quest = "main_08"
	check(game._enemy_awake(herald), "echo herald wakes for the lighthouse contract")
	game.state.data.active_quest = "main_01"
	var mini_bosses: int = 0
	var gatekeeper: CombatActor = null
	var bonecaller: CombatActor = null
	var mini_herald: CombatActor = null
	for candidate: CombatActor in game.enemies:
		match str(candidate.get_meta("archetype", "")):
			"mini_gatekeeper":
				mini_bosses += 1
				gatekeeper = candidate
			"mini_bonecaller":
				mini_bosses += 1
				bonecaller = candidate
			"mini_herald":
				mini_bosses += 1
				mini_herald = candidate
	check(mini_bosses == 3 and gatekeeper != null and bonecaller != null and mini_herald != null, "three regional mini-bosses spawned")
	check(bool(gatekeeper.get_meta("elite", false)) and not gatekeeper.boss and not bonecaller.boss and not mini_herald.boss, "mini-bosses stay elite without boss gating")
	check(game._enemy_awake(gatekeeper) and game._enemy_awake(bonecaller), "ruins and vale mini-bosses patrol without contracts")
	check(not game._enemy_awake(mini_herald), "coast mini-boss waits for the coast contract")
	game.state.data.active_quest = "main_06"
	check(game._enemy_awake(mini_herald), "coast mini-boss wakes with the coast contract")
	game.state.data.active_quest = "main_01"
	game.player.position = Vector3(0, 0, -26)
	game.target = boss
	check(not game._boss_awake(), "boss dormant outside final contract")
	game._attack(false)
	check(not game.player.visual.attacking and boss.health.current == boss.health.maximum, "dormant boss ignores attacks")
	game.state.data.active_quest = "main_03"
	check(game._boss_awake(), "boss wakes for final contract")
	game.state.data.active_quest = "main_01"
	game.hud.show_tab("Inventário")
	await process_frame
	check(game.hud.inventory.visible and game.hud.pane.visible and game.hud.inventory.slots.size() == 32, "inventory panel with 32 slots")
	game.hud.show_tab("Invocação")
	check(game.hud.summon.visible and not game.hud.inventory.visible, "summon panel switches without overlap")
	game.hud.summon._summon(10)
	check(game.state.data.tickets == 2 and game.hud.summon.results_grid.get_child_count() == 10, "ten summons update wallet and result cards")
	game.hud.show_tab("Habilidades")
	check(game.hud.skills_panel.visible and not game.hud.summon.visible, "skill panel switches without overlap")
	check(game.hud.skills_panel.list.get_child_count() == 32, "skill panel lists eight class abilities")
	check(game.state.learn_skill("ran_eclipse"), "ranger learns first skill")
	game.hud.skills_panel.refresh()
	var skill_button: Button = null
	for node: Node in game.hud.skills_panel.list.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with("Elevar grau"):
			skill_button = node
			break
	check(skill_button != null and not skill_button.disabled, "first skill upgrade affordable at level one")
	skill_button.pressed.emit()
	check(int(game.state.data.skills.ran_eclipse) == 2, "skill panel raises the rank")
	game.hud.show_tab("Runas")
	check(game.hud.runes.visible and not game.hud.summon.visible, "rune panel opens")
	check(game.hud.runes.status.text.contains("desbloqueia"), "rune panel explains level 55 lock")
	game.hud.show_tab("Alquimia")
	check(game.hud.alchemy.visible and not game.hud.runes.visible, "alchemy panel opens")
	check(game.hud.alchemy.status.text.contains("desbloqueia"), "alchemy panel explains level 55 lock")
	game.state.data.gold += 1000
	game.hud.creed.refresh()
	game.hud.show_tab("Credo")
	check(game.hud.creed.visible and not game.hud.alchemy.visible, "creed panel opens")
	check(game.hud.creed.list.get_child_count() == game.state.catalog.creed.size(), "creed panel lists vows")
	var creed_button: Button = game.hud.creed.list.get_child(0)
	check(not creed_button.disabled, "first creed affordable at level one")
	creed_button.pressed.emit()
	check(int(game.state.data.creed.credo_vigil) == 1, "creed button upgrades vow")
	game.state.data.gold = 5000
	game.state.data.materials = 50
	game.hud.forge.refresh()
	game.hud.show_tab("Forja")
	check(game.hud.forge.visible and not game.hud.creed.visible, "forge panel opens")
	check(game.hud.forge.recipes.get_child_count() == game.state.catalog.crafting.size(), "forge panel lists recipes")
	var items_before: int = game.state.data.items.size()
	var craft_button: Button = game.hud.forge.recipes.get_child(0)
	check(not craft_button.disabled, "first recipe affordable")
	craft_button.pressed.emit()
	check(game.state.data.items.size() == items_before + 1, "forge button crafts item")
	var refine_button: Button = game.hud.forge.items.get_child(0)
	check(not refine_button.disabled, "first item refinable with resources")
	refine_button.pressed.emit()
	check(int(game.state.data.items[0].refinement) == 1, "forge button refines item")
	game.hud.show_tab("Personagem")
	check(game.hud.attribute_values.size() == 5 and game.hud.character.visible, "character tab lists five attributes")
	check(game.hud.stats_label.text.contains("Maestria"), "character stats show combat proficiency")
	game.hud.show_tab("Ajuda")
	var help_text: String = ""
	for label: Label in game.hud.character.find_children("*", "Label", true, false):
		help_text += label.text + "\n"
	check(help_text.contains("seis silhuetas procedurais") and not help_text.contains("montarias visuais ainda estão pendentes"), "help text reflects the implemented original mount silhouettes")
	game.hud.show_tab("Personagem")
	var strength_before: int = int(game.state.progress().attributes.strength)
	var points_before: int = game.state.available_points()
	game.hud.attribute_buttons.strength.pressed.emit()
	check(int(game.state.progress().attributes.strength) == strength_before + 1 and game.state.available_points() == points_before - 1, "attribute button allocates a point")
	check(game.hud.attribute_buttons.strength.disabled == (game.state.available_points() <= 0), "attribute button follows available points")
	game.hud.close_panel()
	check(not game.hud.pane.visible, "panel closes")
	game.state.data.classes.ranger.level = 12
	game.state.data.gold += 5000
	check(game.state.learn_skill("ran_chuva"), "ranger buys splash skill at level 12")
	game._sync_character()
	game.skill_cooldowns.clear()
	game.player.attack.cancel()
	game.player.attack.cooldown = 0.0
	var splash_targets: Array[CombatActor] = []
	for candidate: CombatActor in game.enemies:
		if is_instance_valid(candidate) and candidate.health.current > 0 and game._enemy_awake(candidate):
			splash_targets.append(candidate)
	game.player.position = Vector3(0, 0, 5)
	var splash_primary: CombatActor = splash_targets[0]
	var splash_secondary: CombatActor = splash_targets[1]
	splash_primary.position = Vector3(0, 0, 3)
	splash_secondary.position = Vector3(0.6, 0, 3.4)
	var secondary_health: int = splash_secondary.health.current
	game.target = splash_primary
	audio_event_keys.clear()
	check(game._cast_skill(1), "splash skill starts at level 12")
	await create_timer(game.player.visual.attack_duration + 0.35).timeout
	check(splash_primary.health.current < splash_primary.health.maximum and splash_secondary.health.current < secondary_health, "splash hits enemies around the target")
	check(audio_event_keys.count(&"bow_impact") >= 2, "ranged splash emits impact SFX for primary and secondary hits")
	game.state.data.classes.ranger.level = 25
	game.state.data.quests["main_05"] = {"status": "claimed", "claimed": true, "objectives": {"kills": 0, "bosses": 1, "elites": 0, "collected": 0}}
	check(game.state.learn_skill("ran_marca"), "mission skill learned after quest")
	game._sync_character()
	game.player.attack.cancel()
	game.player.attack.cooldown = 0.0
	var critical_target: CombatActor = splash_targets[2]
	critical_target.position = Vector3(0, 0, 3)
	game.target = critical_target
	var critical_health: int = critical_target.health.current
	check(game._cast_skill(2) and game.player.attack.pending_critical, "hunter mark guarantees a critical hit")
	await create_timer(game.player.visual.attack_duration + 0.35).timeout
	check(critical_target.health.current < critical_health, "guaranteed critical skill deals damage")
	check(game.skill_cooldowns.has("ran_chuva") and game.skill_cooldowns.has("ran_marca"), "skills track independent cooldowns")
	game._travel("home")
	game._switch_class("vanguard")
	game.state.data.classes.vanguard.level = 25
	game.state.data.quests["main_03"] = {"status": "claimed", "claimed": true, "objectives": {"kills": 0, "bosses": 1, "elites": 0, "collected": 0}}
	check(game.state.learn_skill("van_juramento"), "vanguard mission heal skill learned")
	game._sync_character()
	game.player.position = Vector3(0, 0, 5)
	var heal_target: CombatActor = splash_targets[3]
	game.target = heal_target
	heal_target.position = Vector3(0, 0, 3)
	game.skill_cooldowns.clear()
	game.player.attack.cancel()
	game.player.attack.cooldown = 0.0
	game.player.health.apply_damage(60)
	var hurt_health: int = game.player.health.current
	audio_event_keys.clear()
	check(game._cast_skill(1), "heal skill starts at level 25")
	check(game.player.health.current > hurt_health, "heal skill restores health")
	check(audio_event_keys.has(&"sword_swing"), "strike-and-heal skill plays the generic melee attack SFX")
	await create_timer(game.player.visual.attack_duration + 0.35).timeout
	game.skill_cooldowns.clear()
	game.player.attack.cancel()
	game.player.attack.cooldown = 0.0
	var auto_target: CombatActor = splash_targets[4]
	auto_target.position = Vector3(0, 0, 3)
	game.target = auto_target
	check(game._auto_cast_skill() and game.skill_cooldowns.has("van_corte"), "auto combat casts a ready offensive skill")
	var elites: int = 0
	for candidate: CombatActor in game.enemies:
		if bool(candidate.get_meta("elite", false)) and str(candidate.get_meta("archetype", "")) in ["elite_raider", "tide_warden"]:
			elites += 1
	check(elites == 4, "ruins and coast each hold two elite variants")
	var effect_target: CombatActor = auto_target
	effect_target.health.configure(300)
	effect_target.status.clear()
	effect_target.resistances = {}
	check(effect_target.apply_effect({"kind": "burn", "chance": 1.0, "duration": 2.0, "power": 5}, game.combat_rng), "guaranteed hit applies burn")
	check(effect_target.status.effects.has("burn") and effect_target.nameplate.text.contains("queimando"), "burn shows on the enemy nameplate")
	effect_target.status.tick(1.0, effect_target.health)
	check(effect_target.health.current == 295, "burn damages the target over time")
	effect_target.resistances = {"burn": 0.5}
	effect_target.status.clear()
	effect_target.apply_effect({"kind": "burn", "chance": 1.0, "duration": 2.0, "power": 8}, game.combat_rng)
	check(is_equal_approx(float(effect_target.status.effects.burn.time), 1.0) and is_equal_approx(float(effect_target.status.effects.burn.power), 4.0), "resistance halves effect duration and power")
	effect_target.resistances = {}
	effect_target.status.clear()
	game.player.status.clear()
	game.player.health.restore()
	game.player.position = Vector3(0, 0, 5)
	game.player.status.apply_shield(20, 5.0)
	var shield_hit: CombatActor = effect_target
	shield_hit.position = Vector3(0, 0, 4.4)
	var shield_health: int = game.player.health.current
	game._resolve_hit(game.player, 15, false, shield_hit)
	check(game.player.health.current == shield_health and game.player.status.shield_amount == 5, "shield absorbs damage before health")
	game._resolve_hit(game.player, 10, false, shield_hit)
	check(game.player.health.current == shield_health - 5 and game.player.status.shield_amount == 0, "overflow past the shield reaches health")
	game.player.status.clear()
	game.player.attack.cancel()
	game.player.attack.cooldown = 0.0
	game.player.status.apply("stun", 1.0)
	game._attack(false)
	check(game.player.attack.cooldown == 0.0 and game.hud.notice.text.contains("Atordoado"), "stun blocks player attacks")
	game.player.status.clear()
	var boss_enemy: CombatActor = game.enemies[6]
	var boss_damage: int = int(boss_enemy.get_meta("base_damage", boss_enemy.damage))
	boss_enemy.health.current = roundi(float(boss_enemy.health.maximum) * 0.55)
	game._enemy_health_changed(0, 0, boss_enemy)
	check(int(boss_enemy.get_meta("phase_index", 0)) == 1 and boss_enemy.damage > boss_damage, "boss enters its enraged phase below sixty percent")
	var scout: CombatActor = effect_target
	scout.position = scout.spawn_position
	scout.set_meta("aggroed", false)
	game.player.position = scout.spawn_position + Vector3(0, 0, 2)
	game._update_enemy_ai(scout, 0.1)
	check(bool(scout.get_meta("aggroed", false)), "enemy wakes inside its aggro radius")
	scout.position = scout.spawn_position + Vector3(0, 0, 40)
	game._update_enemy_ai(scout, 0.1)
	check(bool(scout.get_meta("aggroed", false)) and bool(scout.get_meta("returning_to_spawn", false)) and scout.navigation_active, "enemy returns by navmesh after crossing its leash and clears aggro at spawn")
	game.player.status.apply("burn", 2.0, 1.0)
	game.hud.update_status(game.player.status.summary())
	check(game.hud.status_label.text.contains("queimando"), "hud shows player status")
	game.player.status.clear()
	game.hud.update_status(game.player.status.summary())
	check(game.hud.status_label.text.is_empty(), "hud clears player status")
	check(game.npcs.size() == 6 and game.npcs[0].node != null, "six npcs spawn in the world")
	var plaza_nodes: Array[Node] = game.get_tree().get_nodes_in_group("ashvale_plaza")
	check(plaza_nodes.size() == 1 and plaza_nodes[0].get_child_count() >= 20, "ashvale plaza spawns its props")
	var service_ids: Array[String] = []
	for npc: Dictionary in game.npcs:
		service_ids.append(str(npc.get("service", "")))
	check(service_ids.has("skills") and service_ids.has("potions") and service_ids.has("buffs") and service_ids.has("missions"), "plaza npcs cover every service")
	check(game.hud.potion_panel != null, "hud exposes the potion shop")
	game.player.position = Vector3(9.5, 0, 2.2)
	game._command("talk")
	await process_frame
	check(is_instance_valid(game.get("active_dialogue_balloon")) and game.hud.current_tab != "Habilidades", "nearby living player starts dialogue without opening service immediately")
	var first_balloon: Node = game.get("active_dialogue_balloon")
	game._command("talk")
	check(game.get("active_dialogue_balloon") == first_balloon, "talk does not spawn a second dialogue balloon")
	var vael_before: Dictionary = game.state.data.duplicate(true)
	var service_requests: Array[String] = []
	first_balloon.service_requested.connect(func(service: String) -> void: service_requests.append(service))
	first_balloon.responses_menu.response_selected.emit(first_balloon.responses_menu.responses[1])
	await create_timer(1.5).timeout
	check(first_balloon.responses_menu.responses.size() > 0 and first_balloon.responses_menu.responses[0].get_tag_value("service") == "skills", "Vael's final service choice carries the supported service tag")
	first_balloon.responses_menu.response_selected.emit(first_balloon.responses_menu.responses[0])
	await process_frame
	check(game.hud.current_tab == "Habilidades" and service_requests == ["skills"], "tagged Vael response opens the correct service exactly once")
	check(game.state.data == vael_before, "dialogue service handoff preserves campaign state")
	check(not is_instance_valid(game.get("active_dialogue_balloon")), "service selection closes dialogue")
	game.player.position = Vector3(11.2, 0, 14.9)
	game._command("talk")
	await process_frame
	check(game.get("active_dialogue_balloon") != null and game.hud.current_tab != "Poções", "Suri dialogue does not open service before selection")
	var suri_balloon: Node = game.get("active_dialogue_balloon")
	suri_balloon.responses_menu.response_selected.emit(suri_balloon.responses_menu.responses[0])
	await process_frame
	check(game.hud.current_tab != "Poções", "untagged Suri option does not open a service")
	var escape: InputEventKey = InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	suri_balloon._input(escape)
	check(game.get("active_dialogue_balloon") == null and game.hud.current_tab == "Habilidades", "Escape closes dialogue before the existing service panel")
	game.player.position = Vector3(-11.0, 0, 2.3)
	game._command("talk")
	await process_frame
	check(game.get("active_dialogue_balloon") != null and game.hud.current_tab != "Credo", "Corvo dialogue defers service until a tagged choice")
	game._close_dialogue()
	game.player.health.configure(game.player.health.maximum, true)
	game.player.health.apply_damage(60)
	var wounded: int = game.player.health.current
	check(game.session.buy_potion("potion_health") and game.session.drink_potion("potion_health").get("heal", 0) > 0, "potion purchase and drink commit")
	check(game.player.health.current > wounded, "drinking a health potion heals the player")
	game.player.position = Vector3(-5.5, 0, 13.5)
	game._command("talk")
	await process_frame
	check(game.get("active_dialogue_balloon") != null, "nearby Iara dialogue starts")
	game._command("talk")
	check(game.get("active_dialogue_balloon") != null, "duplicate interaction leaves current dialogue active")
	game._close_dialogue()
	game.player.position = Vector3(0, 0, 30)
	game._talk()
	check(game.get("active_dialogue_balloon") == null, "distant NPC starts no dialogue")
	game.player.position = Vector3(-5.5, 0, 13.5)
	game.player.health.current = 0
	game._command("talk")
	check(game.get("active_dialogue_balloon") == null, "dead player starts no dialogue")
	game.player.health.restore()
	game.hud.show_tab("Contratos")
	game.hud.refresh()
	check(game.hud.bounties.visible and game.hud.pane.visible, "contracts tab opens without overlap")
	check(game.hud.bounties.get_child_count() > 8 and game.hud.bounties.find_children("*", "Button", true, false).size() == 8, "contracts tab lists eight bounty buttons")
	game.hud.close_panel()
	check(not game._start_world_event(0) and not game.world_event_active, "world events stay locked before level 55")
	game.player.position = Vector3(0, 0, -87.5)
	game._command("talk")
	check(not game.arena_active and game.hud.notice.text.contains("nível 55"), "arena stays locked before level 55")
	game.state.data.classes.vanguard.level = 100
	game._sync_character()
	var raider_definition: Dictionary = game.state.catalog.enemy("raider")
	var scaled: CombatActor = game._spawn_enemy(Vector3(30, 0, 20), "raider")
	check(scaled.health.maximum > int(raider_definition.health) and scaled.damage > int(raider_definition.damage), "endgame scaling strengthens spawned enemies")
	check(is_equal_approx(game.state.catalog.endgame_scale(100), 2.125), "level 100 reaches the configured endgame scale")
	scaled.queue_free()
	check(game._start_world_event(0) and game.world_event_active and game.hud.notice.text.contains("Maré de cinzas"), "endgame world event activates with a notice")
	game.player.position = Vector3(0, 0, 5)
	game.player.status.clear()
	game.player.health.restore()
	var event_enemy: CombatActor = effect_target
	event_enemy.position = Vector3(0, 0, 4)
	var event_health: int = game.player.health.current
	game._resolve_hit(game.player, 100, false, event_enemy)
	check(game.player.health.current == event_health - 125, "ash tide increases enemy damage by a quarter")
	game._tick_world_event(46.0)
	check(not game.world_event_active, "world event expires after its duration")
	game.player.position = Vector3(0, 0, -87.5)
	game._command("talk")
	check(game.arena_active and game.hud.notice.text.contains("onda 1"), "arena starts at the crypt altar from level 55")
	var arena_first: int = 0
	for candidate: CombatActor in game.enemies:
		if is_instance_valid(candidate) and bool(candidate.get_meta("arena", false)) and candidate.health.current > 0:
			arena_first += 1
	check(arena_first == 2, "first arena wave spawns two opponents")
	for wave: int in 3:
		var alive: Array[CombatActor] = []
		for candidate: CombatActor in game.enemies:
			if is_instance_valid(candidate) and bool(candidate.get_meta("arena", false)) and candidate.health.current > 0:
				alive.append(candidate)
		for candidate: CombatActor in alive:
			candidate.health.apply_damage(9999)
	check(not game.arena_active and int(game.state.data.arena_clears) == 1 and game.hud.notice.text.contains("Vitória"), "three arena waves complete and record the clear")
	game.hud.show_tab("Metas")
	game.hud.refresh()
	check(game.hud.milestones.visible and game.hud.milestones.find_children("*", "Button", true, false).size() == 4, "metas tab lists four endgame milestones")
	check(game.state.catalog.milestones.size() == 4 and game.session.view().milestones.size() == 4, "view projects endgame milestones")
	game.hud.close_panel()
	check(game.hud.intro_panel.visible and game.hud.intro_title.text.contains("Prólogo"), "prologue overlay opens on a new campaign")
	check(game.hud.subtitle.text.contains("CAPÍTULO"), "header tracks the active chapter")
	game.hud._dismiss_intro()
	check(not game.hud.intro_panel.visible and game.state.story_seen("prologue"), "dismissing the prologue records the beat")
	game.hud.show_tab("Crônica")
	game.hud.refresh()
	check(game.hud.chronicle.visible and game.hud.chronicle.find_children("*", "Label", true, false).size() >= 10, "chronicle tab lists the opening and all chapters")
	check(game.session.view().chapters.size() == 8 and str(game.session.view().chapters[0].status) in ["current", "claimed"], "chronicle view exposes eight chapters")
	game.hud.close_panel()
	game.player.position = Vector3(0, 0, -50)
	game._update_region()
	check(game.active_region == "Vale das Cinzas" and game.hud.region_label.visible and game.hud.region_label.text.contains("Vale"), "region banner follows the player into the vale")
	check(game_audio.get("current_ambience_key") == &"forest_night" and game.player.footstep_surface == &"dirt", "vale transition selects forest ambience and dirt footsteps")
	game.player.position = Vector3(0, 0, -150)
	game._update_region()
	check(game.active_region == "Farol Submerso" and game.hud.region_label.text.contains("Farol"), "region banner tracks the submerged lighthouse")
	check(game_audio.get("current_ambience_key") == &"sea" and game.player.footstep_surface == &"stone", "lighthouse transition selects sea ambience and stone footsteps")
	game.state.world.character().presentation_id = "feminine"
	game._sync_character()
	game.respawn_time_scale = 0.05
	game.player.health.apply_damage(9999)
	check(game.player.visual.dead, "death animation activated")
	await create_timer(2.2 * game.respawn_time_scale).timeout
	check(game.player.health.current == game.player.health.maximum and not game.player.visual.dead and game.player.position.z > 0, "death respawns in village")
	check(game.player.visual.model.find_child("Female_Peasant_Body", true, false) != null, "respawn preserves the selected feminine appearance")
	print("GAMEPLAY TESTS: %d checks, %d failures" % [checks, failures])
	game_audio.call("set_ambience", &"", 0.0)
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
