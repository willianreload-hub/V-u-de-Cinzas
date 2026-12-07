extends Node3D

const CATALOG: GameCatalog = preload("res://features/progression/game_catalog.tres")
const DIALOGUE_BALLOON: PackedScene = preload("res://features/ui/dialogue_balloon.tscn")
const RideVisualScript = preload("res://features/character/ride_visual.gd")
const VILLAGER_MODEL: PackedScene = preload("res://assets/characters/villager/villager_m1.gltf")
const VILLAGER_ANIMATIONS: AnimationLibrary = preload("res://assets/animations/ual/villager.res")
const WORLD_EVENTS: Array[Dictionary] = [
	{"title": "Maré de cinzas", "description": "os ecos ferem com mais força", "damage": 1.25, "aggro": 1.2, "duration": 45.0},
	{"title": "Bruma faminta", "description": "as criaturas farejam mais longe", "damage": 1.1, "aggro": 1.6, "duration": 45.0}
]
const NAMEPLATE_RANGE: float = 12.0
const ELITE_NAMEPLATE_RANGE: float = 20.0

@export var persistence_enabled: bool = true

var respawn_time_scale: float = 1.0
var session: GameSession
var state: CampaignState
var player: CombatActor
var enemies: Array[CombatActor] = []
var camera: Camera3D
var hud: GameHUD
var controls: GameInput
var feedback: CombatFeedback
var target: CombatActor
var auto_combat: bool = false
var destination: Vector3
var traveling: bool = false
var active_class: String = ""
var active_presentation: String = ""
var last_level: int = 0
var ready_to_play: bool = false
var respawn_pending: bool = false
var combat_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var ride: Node3D
var wings: WingRig
var mounted: bool = false
var gliding: bool = false
var glide_cooldown: float = 0.0
var flight: FlightComponent
var active_skills: Array[Dictionary] = []
var skill_cooldowns: Dictionary = {}
var pending_splash: Array[Dictionary] = []
var pending_effect: Dictionary = {}
var npcs: Array[Dictionary] = []
var active_dialogue_balloon: Node
var world_event_active: bool = false
var world_event_index: int = 0
var world_event_active_index: int = 0
var world_event_timer: float = 0.0
var world_event_remaining: float = 0.0
var arena_active: bool = false
var arena_wave: int = 0
var arena_alive: int = 0
var alternate_basic: bool = false
var active_region: String = ""
const ARENA_ORIGIN: Vector3 = Vector3(0, 0, -87.5)

func _ready() -> void:
	session = GameSession.new(CATALOG, persistence_enabled)
	combat_rng.randomize()
	state = session.state
	var valid_save: bool = session.start_or_resume() if persistence_enabled else true
	var landscape: WorldBuilder = WorldBuilder.new()
	add_child(landscape)
	landscape.build()
	controls = GameInput.new()
	add_child(controls)
	controls.command.connect(_command)
	controls.world_clicked.connect(_world_click)
	feedback = CombatFeedback.new()
	feedback.name = "CombatFeedback"
	add_child(feedback)
	player = CombatActor.new()
	player.name = "Player"
	add_child(player)
	player.footsteps_enabled = true
	player.position = state.data.position
	player.position.y = 0.0
	if absf(player.position.x) > 38 or player.position.z < -162 or player.position.z > 30:
		player.position = Vector3(0, 0, 5)
	player.attack.hit_requested.connect(_resolve_hit.bind(player))
	player.health.depleted.connect(_player_died)
	ride = RideVisualScript.new()
	ride.name = "Ride"
	player.add_child(ride)
	wings = WingRig.new()
	wings.name = "Wings"
	player.visual.add_child(wings)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 48
	camera.position = player.position + FlightCamera.GROUND_OFFSET
	add_child(camera)
	var audio_listener: AudioListener3D = AudioListener3D.new()
	camera.add_child(audio_listener)
	audio_listener.make_current()
	camera.look_at(player.position + Vector3(0, 1, 0))
	var canvas: CanvasLayer = CanvasLayer.new()
	add_child(canvas)
	hud = GameHUD.new()
	canvas.add_child(hud)
	hud.configure(session)
	hud.attack_requested.connect(_attack)
	hud.skill_requested.connect(_cast_skill)
	hud.auto_requested.connect(_set_auto)
	hud.class_requested.connect(_switch_class)
	hud.travel_requested.connect(_travel)
	hud.menu_requested.connect(_return_to_menu)
	player.health.changed.connect(hud.update_health)
	session.changed.connect(_sync_character)
	session.potion_used.connect(_on_potion_used)
	flight = FlightComponent.new()
	flight.name = "Flight"
	add_child(flight)
	flight.setup(player, CATALOG)
	flight.state_changed.connect(_on_flight_state)
	flight.notice.connect(_on_flight_notice)
	_sync_character()
	for i: int in 6:
		enemies.append(_spawn_enemy(Vector3(-4 if i % 2 == 0 else 4, 0, -9 - i * 3), "elite_raider" if i == 2 or i == 5 else "raider"))
	enemies.append(_spawn_enemy(Vector3(0, 0, -31), "boss"))
	enemies.append(_spawn_enemy(Vector3(-7, 0, -27), "mini_gatekeeper"))
	for i: int in 4:
		enemies.append(_spawn_enemy(Vector3(-6 if i % 2 == 0 else 6, 0, -54 - i * 4), "vale_raider"))
	enemies.append(_spawn_enemy(Vector3(0, 0, -73), "mini_bonecaller"))
	enemies.append(_spawn_enemy(Vector3(0, 0, -84), "crypt_warden"))
	for i: int in 10:
		enemies.append(_spawn_enemy(Vector3(-6 if i % 2 == 0 else 6, 0, -108 - i * 3.5), "echo_raider"))
	enemies.append(_spawn_enemy(Vector3(0, 0, -122), "mini_herald"))
	enemies.append(_spawn_enemy(Vector3(-8, 0, -136), "tide_warden"))
	enemies.append(_spawn_enemy(Vector3(8, 0, -136), "tide_warden"))
	enemies.append(_spawn_enemy(Vector3(0, 0, -148), "echo_herald"))
	_spawn_npcs()
	if not valid_save:
		session.set_persistence_enabled(false)
		hud.show_notice("Save inválido preservado. Esta sessão não salva por cima dele.")
	ready_to_play = true

func _spawn_enemy(point: Vector3, archetype_id: String) -> CombatActor:
	var archetype: Dictionary = CATALOG.enemy(archetype_id)
	var is_boss: bool = bool(archetype.get("boss", false))
	var scale: float = CATALOG.endgame_scale(int(state.progress().level))
	var base_health: int = int(archetype.get("health", 75))
	var base_damage: int = int(archetype.get("damage", 11))
	var base_defense: int = int(archetype.get("defense", 3))
	if scale > 1.0:
		base_health = roundi(float(base_health) * scale)
		base_damage = roundi(float(base_damage) * (1.0 + (scale - 1.0) * 0.7))
		base_defense = roundi(float(base_defense) * (1.0 + (scale - 1.0) * 0.5))
	var enemy: CombatActor = CombatActor.new()
	match archetype_id:
		"boss":
			enemy.name = "Guardian"
		"crypt_warden":
			enemy.name = "Warden"
		"echo_herald":
			enemy.name = "Herald"
		"mini_gatekeeper":
			enemy.name = "GateSentinel"
		"mini_bonecaller":
			enemy.name = "Bonecaller"
		"mini_herald":
			enemy.name = "EchoSpeaker"
		"tide_warden":
			enemy.name = "TideWarden%d" % enemies.size()
		"vale_raider":
			enemy.name = "ValeRaider%d" % enemies.size()
		_:
			enemy.name = "Raider%d" % enemies.size()
	enemy.set_meta("archetype", archetype_id)
	enemy.set_meta("gate_quest", str(archetype.get("gate_quest", "")))
	enemy.set_meta("elite", bool(archetype.get("elite", false)))
	enemy.set_meta("aggro", float(archetype.get("aggro", 7.0)))
	enemy.set_meta("leash", float(archetype.get("leash", 16.0)))
	enemy.set_meta("phases", archetype.get("phases", []))
	enemy.set_meta("phase_index", 0)
	enemy.set_meta("attack_effect", archetype.get("effect", {}))
	enemy.set_meta("base_damage", base_damage)
	enemy.set_meta("base_speed", float(archetype.get("speed", 2.8)))
	add_child(enemy)
	enemy.position = point
	enemy.spawn_position = point
	enemy.boss = is_boss
	enemy.resistances = archetype.get("resistances", {})
	enemy.damage = base_damage
	enemy.defense = base_defense
	enemy.speed = float(archetype.get("speed", 2.8))
	enemy.configure(str(archetype.get("model", "Creep")), false, base_health, str(archetype.get("title", "")))
	enemy.set_nameplate_depth_test(true)
	enemy.set_nameplate_title_color(UIStyle.COPPER if bool(archetype.get("elite", false)) or is_boss else UIStyle.RED)
	enemy.nameplate.visible = false
	if bool(archetype.get("elite", false)):
		enemy.visual.scale = Vector3.ONE * 1.22
	elif is_boss:
		enemy.visual.scale = Vector3.ONE * (1.15 if archetype_id == "crypt_warden" else 1.1)
	enemy.attack.hit_requested.connect(_resolve_hit.bind(enemy))
	enemy.health.depleted.connect(_enemy_died.bind(enemy))
	enemy.health.changed.connect(_enemy_health_changed.bind(enemy))
	return enemy

func _spawn_npcs() -> void:
	for id: String in CATALOG.npcs:
		var definition: Dictionary = CATALOG.npcs[id]
		var actor: Node3D = Node3D.new()
		actor.name = "NPC_" + id
		add_child(actor)
		actor.position = definition.get("at", Vector3.ZERO)
		var villager: Node3D = VILLAGER_MODEL.instantiate()
		villager.name = "Villager"
		villager.rotation.y = atan2(-actor.position.x, -actor.position.z)
		actor.add_child(villager)
		_tint_hair(villager, _npc_color(str(definition.get("service", ""))))
		var anim: AnimationPlayer = AnimationPlayer.new()
		anim.name = "VillagerAnim"
		anim.add_animation_library(&"", VILLAGER_ANIMATIONS)
		actor.add_child(anim)
		anim.root_node = anim.get_path_to(villager)
		anim.play(&"UAL_Idle_Talking")
		var label: RichText3D = RichText3D.new()
		label.text = "[center][color=#bf946c][b]%s[/b][/color]\n[color=#96adb8][font_size=30]%s[/font_size][/color]\n[color=#80b8a3][font_size=26]E · falar[/font_size][/color][/center]" % [
			str(definition.get("name", id)),
			str(definition.get("title", ""))
		]
		label.font = UIStyle.BODY
		label.font_size = 44
		label.outline_size = 2
		label.outline_color = UIStyle.INK
		label.size = Vector2(3.2, 1.35)
		label.text_width = 340
		label.billboard_mode = 2
		var label_material: StandardMaterial3D = label.material_override
		label_material.no_depth_test = true
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.position.y = 2.9
		label.visible = false
		actor.add_child(label)
		npcs.append({
			"id": id,
			"name": str(definition.get("name", id)),
			"title": str(definition.get("title", "")),
			"label": label,
			"service": str(definition.get("service", "")),
			"dialogue": str(definition.get("dialogue", "")),
			"bounty": str(definition.get("bounty", "")),
			"node": actor
		})

func _npc_color(service: String) -> Color:
	match service:
		"skills":
			return Color("9a6b4f")
		"potions":
			return Color("4f7f6f")
		"buffs":
			return Color("6d5a86")
		"missions":
			return Color("6f7f74")
		_:
			return Color("7c6f5d")

func _tint_hair(model: Node3D, tint: Color) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_name: String = String(mesh.name)
		if mesh.mesh == null or not (mesh_name.begins_with("Hair") or mesh_name.begins_with("Eyebrows")):
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var base: Material = mesh.mesh.surface_get_material(surface)
			if base is BaseMaterial3D:
				var tinted: BaseMaterial3D = (base as BaseMaterial3D).duplicate()
				tinted.albedo_color = tint
				mesh.set_surface_override_material(surface, tinted)

func _nearest_npc() -> Dictionary:
	var nearest: Dictionary = {}
	var distance: float = 4.0
	for npc: Dictionary in npcs:
		var node: Node3D = npc.get("node")
		if not is_instance_valid(node):
			continue
		var current: float = player.position.distance_to(node.position)
		if current < distance:
			nearest = npc
			distance = current
	return nearest

func _refresh_npc_nameplates() -> void:
	var nearest: Dictionary = _nearest_npc()
	for npc: Dictionary in npcs:
		var label: RichText3D = npc.get("label")
		if is_instance_valid(label):
			label.visible = not nearest.is_empty() and str(nearest.get("id", "")) == str(npc.get("id", ""))

func _talk() -> void:
	if player.position.distance_to(ARENA_ORIGIN) <= 4.0:
		_start_arena()
		return
	if is_instance_valid(active_dialogue_balloon):
		return
	var npc: Dictionary = _nearest_npc()
	if npc.is_empty() or player.health.current <= 0:
		return
	var dialogue_path: String = NpcDialogue.resource_path(str(npc.get("id", "")))
	if dialogue_path.is_empty() or not ResourceLoader.exists(dialogue_path):
		hud.show_notice("%s: %s" % [str(npc.get("name", "")), "Não consigo conversar agora; o serviço continua disponível pelo menu."])
		return
	var resource: DialogueResource = load(dialogue_path) as DialogueResource
	var manager: Node = Engine.get_singleton("DialogueManager") as Node
	if resource == null or manager == null or not manager.has_method("show_dialogue_balloon_scene"):
		hud.show_notice("%s: %s" % [str(npc.get("name", "")), "Não consigo conversar agora; o serviço continua disponível pelo menu."])
		return
	active_dialogue_balloon = manager.show_dialogue_balloon_scene(
		DIALOGUE_BALLOON,
		resource,
		"start",
		[NpcDialogue.context_for(state, npc)]
	)
	if not is_instance_valid(active_dialogue_balloon):
		active_dialogue_balloon = null
		hud.show_notice("%s: %s" % [str(npc.get("name", "")), "Não consigo conversar agora; o serviço continua disponível pelo menu."])
		return
	hud.set_dialogue_active(true)
	active_dialogue_balloon.service_requested.connect(_on_dialogue_service_requested.bind(str(npc.get("id", ""))))
	active_dialogue_balloon.closed.connect(_on_dialogue_closed.bind(active_dialogue_balloon))

func _on_dialogue_service_requested(service: String, npc_id: String) -> void:
	if not CATALOG.npcs.has(npc_id):
		return
	var selected_service: String = str(CATALOG.npcs[npc_id].get("service", ""))
	if service.is_empty() or service != selected_service:
		return
	hud.open_service(service)
	_close_dialogue()

func _on_dialogue_closed(balloon: Node) -> void:
	if active_dialogue_balloon == balloon:
		active_dialogue_balloon = null
		hud.set_dialogue_active(false)

func _close_dialogue() -> void:
	if not is_instance_valid(active_dialogue_balloon):
		active_dialogue_balloon = null
		return
	var balloon: Node = active_dialogue_balloon
	active_dialogue_balloon = null
	if balloon.has_method("close"):
		balloon.close()
	else:
		balloon.queue_free()
	hud.set_dialogue_active(false)

func _on_potion_used(result: Dictionary) -> void:
	var heal: int = int(result.get("heal", 0))
	if heal > 0:
		player.health.heal(heal)

func _service_label(service: String) -> String:
	match service:
		"skills":
			return "treino de habilidades"
		"potions":
			return "poções e elixires"
		"buffs":
			return "bênçãos e credo"
		"missions":
			return "contratos e missões"
		_:
			return service

func _tick_world_event(delta: float) -> void:
	if int(state.progress().level) < CATALOG.endgame_level:
		return
	if world_event_active:
		world_event_remaining -= delta
		if world_event_remaining <= 0.0:
			world_event_active = false
			world_event_timer = 0.0
			hud.show_notice("O evento local se dissipa.")
		return
	world_event_timer += delta
	if world_event_timer >= 90.0:
		_start_world_event(world_event_index)

func _start_world_event(index: int) -> bool:
	if int(state.progress().level) < CATALOG.endgame_level:
		return false
	world_event_index = index
	world_event_active_index = index % WORLD_EVENTS.size()
	world_event_active = true
	world_event_timer = 0.0
	var event: Dictionary = WORLD_EVENTS[world_event_active_index]
	world_event_remaining = float(event.get("duration", 45.0))
	hud.show_notice("Evento local: %s — %s." % [str(event.get("title", "")), str(event.get("description", ""))])
	return true

func _start_arena() -> bool:
	if int(state.progress().level) < CATALOG.endgame_level:
		hud.show_notice("A Arena das Cinzas desperta apenas após o nível 55.")
		return false
	if arena_active:
		hud.show_notice("A arena já está em curso.")
		return false
	arena_active = true
	arena_wave = 0
	arena_alive = 0
	_spawn_arena_wave()
	return true

func _spawn_arena_wave() -> void:
	var total: int = 2 + arena_wave
	var offsets: Array[Vector3] = [Vector3(-3, 0, 3.5), Vector3(3, 0, 3.5), Vector3(0, 0, 4.5), Vector3(-3, 0, -3.5), Vector3(3, 0, -3.5)]
	for i: int in total:
		var archetype: String = "tide_warden" if arena_wave == 2 and i == 0 else "vale_raider"
		var enemy: CombatActor = _spawn_enemy(ARENA_ORIGIN + offsets[i], archetype)
		enemies.append(enemy)
		enemy.set_meta("arena", true)
		enemy.set_meta("gate_quest", "")
		enemy.set_meta("aggroed", true)
		arena_alive += 1
	hud.show_notice("Arena das Cinzas · onda %d de 3." % (arena_wave + 1))

func _finish_arena() -> void:
	arena_active = false
	player.health.heal(40)
	session.claim_arena_clear()
	hud.show_notice("A Arena das Cinzas se cala. Vitória registrada.")

func _abort_arena() -> void:
	if not arena_active:
		return
	arena_active = false
	for enemy: CombatActor in enemies.duplicate():
		if is_instance_valid(enemy) and bool(enemy.get_meta("arena", false)):
			enemy.queue_free()
	arena_alive = 0

func _physics_process(delta: float) -> void:
	if not ready_to_play:
		return
	flight.set_descend(controls.descend_held())
	flight.tick(delta, player.is_on_floor())
	gliding = flight.is_gliding()
	glide_cooldown = flight.cooldown
	player.gliding = gliding
	player.descending = flight.state == FlightComponent.State.DIVE
	player.movement.glide_gravity = CATALOG.fly_takeoff_gravity if flight.state == FlightComponent.State.TAKEOFF else CATALOG.fly_gravity
	player.movement.glide_fall_speed = CATALOG.fly_fall_speed
	player.movement.dive_gravity = CATALOG.fly_dive_gravity
	player.movement.dive_fall_speed = CATALOG.fly_dive_fall_speed
	wings.tick(delta, flight.state)
	_update_flight_pose(delta)
	for id: Variant in skill_cooldowns.keys():
		var remaining: float = float(skill_cooldowns[id]) - delta
		if remaining <= 0.0:
			skill_cooldowns.erase(id)
		else:
			skill_cooldowns[id] = remaining
	_tick_world_event(delta)
	player.speed = _movement_speed() * player.status.speed_multiplier()
	player.footsteps_enabled = not mounted
	var direction: Vector3 = controls.direction()
	if player.status.is_stunned():
		direction = Vector3.ZERO
	if player.health.current > 0:
		if direction.length_squared() > 0:
			traveling = false
		elif traveling:
			var difference: Vector3 = destination - player.position
			difference.y = 0
			if difference.length() > 0.6:
				direction = difference.normalized()
			else:
				traveling = false
		elif auto_combat:
			if not is_instance_valid(target) or target.health.current <= 0:
				target = _nearest_enemy()
			if is_instance_valid(target):
				var reach: float = float(CATALOG.classes[state.data.class_id].reach)
				var difference: Vector3 = target.position - player.position
				difference.y = 0
				if difference.length() > reach * 0.85:
					direction = difference.normalized()
				elif not _auto_cast_skill():
					_attack(false)
	player.desired_direction = direction
	for enemy: CombatActor in enemies:
		_update_enemy_ai(enemy, delta)
	_refresh_enemy_nameplates()
	_refresh_npc_nameplates()
	session.set_position(player.position)
	_update_region()
	var look_target: Vector3 = player.position + Vector3(0, 1, 0)
	if flight.is_flying():
		var flat_velocity: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
		if flat_velocity.length_squared() > 0.25:
			look_target += flat_velocity.normalized() * FlightCamera.look_ahead_for(flight.state)
	camera.position = camera.position.lerp(player.position + FlightCamera.offset_for(flight.state), minf(1.0, delta * 4.0))
	camera.look_at(look_target)
	camera.fov = lerpf(camera.fov, FlightCamera.fov_for(flight.state), minf(1.0, delta * 3.0))
	hud.update_skills(_skill_hud_entries())
	hud.update_status(player.status.summary())
	hud.update_flight(gliding, flight.stamina_ratio(), flight.cooldown, _flight_state_name())
	if is_instance_valid(target) and target.health.current > 0:
		hud.update_target("%s · %d vida" % [target.nameplate.get_meta("title"), target.health.current])
	else:
		hud.update_target("Nenhum alvo · T para selecionar")

func _update_enemy_ai(enemy: CombatActor, delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health.current <= 0:
		return
	if not _enemy_awake(enemy):
		enemy.desired_direction = Vector3.ZERO
		return
	if enemy.status.is_stunned():
		enemy.desired_direction = Vector3.ZERO
		return
	var home: Vector3 = enemy.spawn_position - enemy.position
	home.y = 0
	var home_distance: float = home.length()
	var leash: float = float(enemy.get_meta("leash", 16.0))
	if home_distance > leash:
		enemy.set_meta("aggroed", false)
		enemy.desired_direction = home.normalized()
		return
	var difference: Vector3 = player.position - enemy.position
	difference.y = 0
	var aggro: float = float(enemy.get_meta("aggro", 7.0))
	if world_event_active:
		aggro *= float(WORLD_EVENTS[world_event_active_index].get("aggro", 1.0))
	var aggroed: bool = bool(enemy.get_meta("aggroed", false))
	if not aggroed and player.health.current > 0 and player.position.z < 0 and difference.length() <= aggro:
		aggroed = true
		enemy.set_meta("aggroed", true)
	if aggroed and (player.health.current <= 0 or difference.length() > leash * 1.4):
		aggroed = false
		enemy.set_meta("aggroed", false)
		enemy.set_meta("telegraph_time", 0.0)
	if not aggroed:
		enemy.desired_direction = home.normalized() if home_distance > 0.5 else Vector3.ZERO
		return
	if difference.length() > 2.0:
		enemy.desired_direction = difference.normalized()
		return
	enemy.desired_direction = Vector3.ZERO
	if enemy.visual.attacking or enemy.attack.cooldown > 0.0:
		return
	if enemy.boss:
		var telegraph: float = float(enemy.get_meta("telegraph_time", 0.0))
		if telegraph <= 0.0:
			enemy.set_meta("telegraph_time", 0.55)
			enemy.attack.cooldown = 0.55
			_pop_text(enemy, "GOLPE IMINENTE", UIStyle.RED, 0.9, 36)
			return
		enemy.set_meta("telegraph_time", 0.0)
	_begin_enemy_attack(enemy)

func _refresh_enemy_nameplates() -> void:
	for enemy: CombatActor in enemies:
		if not is_instance_valid(enemy):
			continue
		var distance: float = player.global_position.distance_to(enemy.global_position)
		var reveal_range: float = ELITE_NAMEPLATE_RANGE if enemy.boss or bool(enemy.get_meta("elite", false)) else NAMEPLATE_RANGE
		enemy.nameplate.visible = enemy.health.current > 0 and (enemy == target or distance <= reveal_range)

func _begin_enemy_attack(enemy: CombatActor) -> void:
	if enemy.attack.begin(player, CombatMath.damage(enemy.damage, player.defense), false, 0):
		enemy.face(player.position)
		enemy.visual.start_attack()
		_play_sfx(&"sword_swing", enemy.global_position)

func _boss_awake() -> bool:
	return str(state.data.active_quest) == "main_03" and not bool(state.data.quest.get("claimed", false))

func _enemy_awake(enemy: CombatActor) -> bool:
	var gate: String = str(enemy.get_meta("gate_quest", ""))
	return gate.is_empty() or (str(state.data.active_quest) == gate and not bool(state.data.quest.get("claimed", false)))

func _region_name(z: float) -> String:
	if z > -7.0:
		return "Pouso da Bruma"
	if z > -37.0:
		return "Ruínas do Juramento"
	if z > -70.0:
		return "Vale das Cinzas"
	if z > -100.0:
		return "Cripta do Vale"
	if z > -142.0:
		return "Costa dos Ecos"
	return "Farol Submerso"

func _update_region() -> void:
	var current: String = _region_name(player.position.z)
	if current == active_region:
		return
	active_region = current
	var surface: StringName = _region_surface(current)
	if player.footstep_surface != surface:
		player.footstep_distance = 0.0
	player.footstep_surface = surface
	_set_ambience(_region_ambience(current))
	hud.show_region(current)

func _region_surface(region: String) -> StringName:
	match region:
		"Pouso da Bruma", "Ruínas do Juramento", "Cripta do Vale", "Farol Submerso":
			return &"stone"
		_:
			return &"dirt"

func _region_ambience(region: String) -> StringName:
	match region:
		"Pouso da Bruma", "Ruínas do Juramento", "Vale das Cinzas":
			return &"forest_night"
		"Cripta do Vale":
			return &"cave"
		"Costa dos Ecos", "Farol Submerso":
			return &"sea"
		_:
			return &""

func _movement_speed() -> float:
	var base: float = float(CATALOG.classes[state.data.class_id].speed)
	if mounted:
		base *= 1.0 + state.mount_ride_speed()
	if gliding:
		base *= CATALOG.fly_speed
	return base

func _toggle_mount() -> void:
	if player.health.current <= 0:
		return
	if not flight.is_grounded():
		hud.show_notice("Toque o chão para montar.")
		return
	if mounted:
		_dismount(true)
		return
	if state.mount_id().is_empty():
		hud.show_notice("Nenhuma montaria ativa. Invoque e ative um contrato de montaria.")
		return
	if flight.is_gliding():
		flight.reset()
	mounted = true
	var id: String = state.mount_id()
	var rarity: int = clampi(int(CATALOG.contracts[id].get("rarity", 0)), 0, CATALOG.RARITY_COLORS.size() - 1)
	ride.set_mounted(true, CATALOG.RARITY_COLORS[rarity], state.mount_id())
	player.visual.position.y = 0.85
	hud.show_notice("%s responde ao chamado. M desmonta · G abre o planador." % state.mount_name())

func _dismount(notify: bool) -> void:
	if not mounted:
		return
	mounted = false
	ride.set_mounted(false)
	player.visual.position.y = 0.0
	if notify:
		hud.show_notice("Você desmonta.")

func _toggle_glide() -> void:
	if player.health.current <= 0:
		return
	if mounted:
		_dismount(false)
	var heading: Vector3 = controls.direction()
	if heading.length_squared() < 0.001:
		heading = Vector3(sin(player.visual.rotation.y), 0.0, cos(player.visual.rotation.y))
	var base_speed: float = float(CATALOG.classes[state.data.class_id].speed)
	flight.toggle_glide(heading.normalized(), base_speed)

func _jump() -> void:
	if player.health.current <= 0 or mounted:
		return
	flight.request_jump()

func _on_flight_state(value: int) -> void:
	var flying: bool = value == FlightComponent.State.TAKEOFF or value == FlightComponent.State.GLIDE or value == FlightComponent.State.DIVE
	gliding = flying
	if is_instance_valid(player):
		player.gliding = flying
		player.descending = value == FlightComponent.State.DIVE
	if is_instance_valid(wings):
		wings.set_state(value)
	if flight != null:
		glide_cooldown = flight.cooldown

func _on_flight_notice(text: String) -> void:
	if hud != null:
		hud.show_notice(text)

func _flight_state_name() -> String:
	if flight == null:
		return ""
	match flight.state:
		FlightComponent.State.TAKEOFF:
			return "DECOLANDO"
		FlightComponent.State.GLIDE:
			return "PLANEIO"
		FlightComponent.State.DIVE:
			return "MERGULHO"
		FlightComponent.State.AIR:
			return "QUEDA"
		_:
			return "EM SOLO"

func _update_flight_pose(delta: float) -> void:
	if not is_instance_valid(player) or player.visual == null:
		return
	var pitch: float = 0.0
	var roll: float = 0.0
	if flight != null and flight.is_flying():
		match flight.state:
			FlightComponent.State.TAKEOFF:
				pitch = 0.16
			FlightComponent.State.GLIDE:
				pitch = 0.3
			FlightComponent.State.DIVE:
				pitch = 0.8
		var flat: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
		if flat.length_squared() > 0.25:
			var yaw_error: float = wrapf(atan2(flat.x, flat.z) - player.visual.rotation.y, -PI, PI)
			roll = clampf(yaw_error * 0.9, -0.55, 0.55)
	player.visual.rotation.x = lerpf(player.visual.rotation.x, pitch, minf(1.0, delta * 5.0))
	player.visual.rotation.z = lerpf(player.visual.rotation.z, roll, minf(1.0, delta * 5.0))

func _attack(skill: bool) -> void:
	if player.health.current <= 0:
		return
	if player.status.is_stunned():
		if not auto_combat:
			hud.show_notice("Atordoado: aguarde o efeito passar.")
		return
	if skill:
		_cast_skill(0)
		return
	if not flight.is_grounded():
		if not auto_combat:
			hud.show_notice("Recolha o planador antes de atacar." if gliding else "Toque o chão antes de atacar.")
		return
	if mounted:
		_dismount(false)
	if not is_instance_valid(target) or target.health.current <= 0:
		target = _nearest_enemy()
	if not is_instance_valid(target):
		hud.show_notice("Nenhum inimigo por perto. Siga para as ruínas.")
		return
	if target.boss and not _enemy_awake(target):
		if not auto_combat:
			hud.show_notice("O guardião dorme até que o contrato dele o desperte.")
		return
	var definition: Dictionary = CATALOG.classes[state.data.class_id]
	if player.position.distance_to(target.position) > float(definition.reach):
		if not auto_combat:
			hud.show_notice("Alvo fora do alcance. Aproxime-se ou use auto combate.")
		return
	if player.visual.attacking:
		return
	var stats: Dictionary = state.stats()
	var multiplier: float = float(definition.skill_factor) * (1.0 + float(stats.skill_power)) if skill else 1.0
	var strike: Dictionary = CombatMath.strike(int(stats.attack), target.defense, multiplier, float(stats.critical), float(stats.get("critical_factor", 1.6)), combat_rng)
	var interval: float = float(definition.get("attack_interval", 1.0)) / (1.0 + float(stats.attack_speed))
	if player.attack.begin(target, int(strike.damage), skill, float(definition.skill_cooldown), maxf(0.2, interval), bool(strike.critical)):
		player.face(target.position)
		alternate_basic = not alternate_basic
		player.visual.start_attack(alternate_basic)
		_play_player_attack_sfx()

func _auto_cast_skill() -> bool:
	if player.visual.attacking:
		return true
	if not is_instance_valid(target) or target.health.current <= 0:
		return false
	var class_definition: Dictionary = CATALOG.classes[state.data.class_id]
	if player.position.distance_to(target.position) > float(class_definition.reach):
		return false
	for slot: int in active_skills.size():
		var definition: Dictionary = active_skills[slot].definition
		if str(definition.get("type", "strike")) == "heal":
			continue
		if float(skill_cooldowns.get(str(active_skills[slot].id), 0.0)) > 0.0:
			continue
		if _cast_skill(slot):
			return true
	return false

func _skill_at(slot: int) -> Dictionary:
	if slot < 0 or slot >= active_skills.size():
		return {}
	return active_skills[slot]

func _cast_skill(slot: int) -> bool:
	if player.health.current <= 0:
		return false
	if player.status.is_stunned():
		if not auto_combat:
			hud.show_notice("Atordoado: aguarde o efeito passar.")
		return false
	if not flight.is_grounded():
		if not auto_combat:
			hud.show_notice("Recolha o planador antes de usar habilidades." if gliding else "Toque o chão antes de usar habilidades.")
		return false
	if mounted:
		_dismount(false)
	var row: Dictionary = _skill_at(slot)
	if row.is_empty():
		return false
	var id: String = str(row.id)
	var definition: Dictionary = row.definition
	var unlock_level: int = int(definition.get("unlock_level", 1))
	if int(state.progress().level) < unlock_level:
		if not auto_combat:
			hud.show_notice("%s desbloqueia no nível %d." % [str(definition.name), unlock_level])
		return false
	if float(skill_cooldowns.get(id, 0.0)) > 0.0:
		if not auto_combat:
			hud.show_notice("%s ainda está em recarga." % str(definition.name))
		return false
	if player.visual.attacking:
		return false
	if not is_instance_valid(target) or target.health.current <= 0:
		target = _nearest_enemy()
	if not is_instance_valid(target):
		if not auto_combat:
			hud.show_notice("Nenhum inimigo por perto. Siga para as ruínas.")
		return false
	if target.boss and not _enemy_awake(target):
		if not auto_combat:
			hud.show_notice("O guardião dorme até que o contrato dele o desperte.")
		return false
	var class_definition: Dictionary = CATALOG.classes[state.data.class_id]
	if player.position.distance_to(target.position) > float(class_definition.reach):
		if not auto_combat:
			hud.show_notice("Alvo fora do alcance. Aproxime-se ou use auto combate.")
		return false
	var stats: Dictionary = state.stats()
	var factor: float = state.skill_factor(id) * (1.0 + float(stats.skill_power))
	var strike: Dictionary = CombatMath.strike(int(stats.attack), target.defense, factor, float(stats.critical), float(stats.get("critical_factor", 1.6)), combat_rng)
	var interval: float = float(class_definition.get("attack_interval", 1.0)) / (1.0 + float(stats.attack_speed))
	var guaranteed: bool = bool(definition.get("critical", false))
	pending_splash.clear()
	pending_effect = {}
	if not player.attack.begin(target, int(strike.damage), true, 0.0, maxf(0.2, interval), guaranteed or bool(strike.critical)):
		return false
	player.face(target.position)
	player.visual.start_attack()
	_play_player_attack_sfx()
	skill_cooldowns[id] = float(definition.get("cooldown", 6.0))
	var kind: String = str(definition.get("type", "strike"))
	var effect: Dictionary = definition.get("effect", {}).duplicate(true)
	var shield_applied: int = 0
	if not effect.is_empty():
		if str(effect.get("kind", "")) == "shield":
			shield_applied = roundi(float(player.health.maximum) * float(effect.get("power", 0.25)))
			player.status.apply_shield(shield_applied, float(effect.get("duration", 6.0)))
		else:
			if str(effect.get("kind", "")) == "burn":
				effect.power = roundi(float(stats.attack) * float(effect.power))
			pending_effect = effect
	if kind == "splash":
		_prepare_splash(id, target)
	elif kind == "heal":
		var heal: int = roundi(float(player.health.maximum) * (float(definition.get("heal", 0.15)) + 0.02 * float(state.skill_rank(id) - 1)))
		player.health.heal(heal)
		if not auto_combat:
			var suffix: String = " · escudo %d" % shield_applied if shield_applied > 0 else ""
			hud.show_notice("%s: +%d vida%s." % [str(definition.name), heal, suffix])
	return true

func _prepare_splash(id: String, primary: CombatActor) -> void:
	var definition: Dictionary = CATALOG.skills[id]
	var stats: Dictionary = state.stats()
	var factor: float = state.skill_factor(id) * float(definition.get("splash", 0.6)) * (1.0 + float(stats.skill_power))
	var radius: float = float(definition.get("radius", 4.5))
	for enemy: CombatActor in enemies:
		if enemy == primary or not is_instance_valid(enemy) or enemy.health.current <= 0 or not _enemy_awake(enemy):
			continue
		if enemy.position.distance_to(primary.position) > radius:
			continue
		var strike: Dictionary = CombatMath.strike(int(stats.attack), enemy.defense, factor, float(stats.critical), float(stats.get("critical_factor", 1.6)), combat_rng)
		pending_splash.append({"target": enemy, "amount": int(strike.damage)})

func _skill_hud_entries() -> Array:
	var rows: Array[Dictionary] = []
	var level: int = int(state.progress().level)
	for row: Dictionary in active_skills:
		var id: String = str(row.id)
		var definition: Dictionary = row.definition
		rows.append({
			"name": str(definition.get("name", id)),
			"icon": str(definition.get("icon", "skill")),
			"cooldown": float(skill_cooldowns.get(id, 0.0)),
			"cooldown_max": float(definition.get("cooldown", 0.0)),
			"unlocked": level >= int(definition.get("unlock_level", 1)),
			"unlock_level": int(definition.get("unlock_level", 1))
		})
	return rows

func _resolve_hit(victim: Node3D, amount: int, empowered: bool, attacker: CombatActor) -> void:
	var reach: float = float(CATALOG.classes[state.data.class_id].reach) if attacker == player else 2.8
	if not is_instance_valid(attacker) or attacker.health.current <= 0 or attacker.position.distance_to(victim.position) > reach:
		return
	if victim is CombatActor and victim.health.current > 0:
		var effect: Dictionary = {}
		if attacker == player:
			effect = pending_effect.duplicate(true)
			pending_effect = {}
		var incoming: int = amount
		if attacker != player and world_event_active:
			incoming = roundi(float(incoming) * float(WORLD_EVENTS[world_event_active_index].get("damage", 1.0)))
		incoming = victim.status.absorb(incoming)
		if incoming > 0:
			victim.health.apply_damage(incoming)
			_play_sfx(_impact_sound_key(attacker), victim.global_position + Vector3(0, 1.15, 0))
			var critical: bool = bool(attacker.attack.pending_critical)
			_pop_damage(victim, incoming, empowered, critical)
			var hit_point: Vector3 = victim.position + Vector3(0, 1.15, 0)
			var incoming_direction: Vector3 = victim.position - attacker.position
			victim.visual.react_to_hit(hit_point, incoming_direction, float(incoming))
			feedback.play_impact(hit_point, incoming_direction, critical, victim.boss)
		else:
			_pop_text(victim, "bloqueado", UIStyle.MUTED, 0.7, 34)
		if victim.health.current > 0:
			if attacker == player:
				if not effect.is_empty():
					victim.apply_effect(effect, combat_rng)
			else:
				var enemy_effect: Dictionary = attacker.get_meta("attack_effect", {})
				if not enemy_effect.is_empty():
					victim.apply_effect(enemy_effect, combat_rng)
					if victim == player and str(enemy_effect.get("kind", "")) == "stun" and not auto_combat:
						hud.show_notice("Você foi atordoado pelo golpe.")
		if attacker == player and empowered and not pending_splash.is_empty():
			var splash: Array = pending_splash.duplicate()
			pending_splash.clear()
			for row: Dictionary in splash:
				var extra: CombatActor = row.target
				if is_instance_valid(extra) and extra.health.current > 0 and player.position.distance_to(extra.position) <= reach * 1.6:
					var splash_damage: int = maxi(0, int(row.amount))
					if splash_damage <= 0:
						continue
					extra.health.apply_damage(splash_damage)
					_play_sfx(_impact_sound_key(attacker), extra.global_position + Vector3(0, 1.15, 0))
					_pop_damage(extra, splash_damage, false, false)
					if not effect.is_empty():
						extra.apply_effect(effect, combat_rng)

func _play_player_attack_sfx() -> void:
	var sound: StringName = &"bow_shot" if str(state.data.class_id) == "ranger" else &"sword_swing"
	_play_sfx(sound, player.global_position)

func _impact_sound_key(attacker: CombatActor) -> StringName:
	return &"bow_impact" if attacker == player and str(state.data.class_id) == "ranger" else &"sword_impact"

func _play_sfx(key: StringName, position: Vector3) -> void:
	var audio: Node = get_node_or_null("/root/GameAudio")
	if audio != null:
		audio.call("play_random_sfx", key, position)

func _set_ambience(key: StringName, fade_seconds: float = 1.0) -> void:
	var audio: Node = get_node_or_null("/root/GameAudio")
	if audio != null:
		audio.call("set_ambience", key, fade_seconds)

func _pop_damage(victim: Node3D, amount: int, empowered: bool, critical: bool) -> void:
	_pop_text(victim, str(amount) + ("!" if empowered or critical else ""), UIStyle.COPPER if empowered or critical else UIStyle.PAPER, 0.7, 58 if empowered or critical else 44)

func _pop_text(victim: Node3D, text: String, color: Color, duration: float, size: int = 44) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = size
	label.modulate = color
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	label.position = victim.position + Vector3(0, 2.5, 0)
	var tween: Tween = create_tween()
	tween.set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 1.3, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(label.queue_free)

func _enemy_health_changed(_current: int, _maximum: int, enemy: CombatActor) -> void:
	if not is_instance_valid(enemy) or not enemy.boss or enemy.health.current <= 0:
		return
	var phases: Array = enemy.get_meta("phases", [])
	var index: int = int(enemy.get_meta("phase_index", 0))
	if index >= phases.size():
		return
	var phase: Dictionary = phases[index]
	if float(enemy.health.current) / float(enemy.health.maximum) > float(phase.get("at", 0.5)):
		return
	enemy.set_meta("phase_index", index + 1)
	enemy.damage = roundi(float(enemy.get_meta("base_damage", enemy.damage)) * float(phase.get("damage", 1.0)))
	enemy.speed = float(enemy.get_meta("base_speed", enemy.speed)) * float(phase.get("speed", 1.0))
	enemy.set_meta("attack_effect", phase.get("effect", enemy.get_meta("attack_effect", {})))
	enemy.attack.cancel()
	enemy.attack.cooldown = maxf(enemy.attack.cooldown, 1.2)
	enemy.set_meta("telegraph_time", 0.0)
	hud.show_notice(str(phase.get("notice", "O guardião muda de postura.")))
	_pop_text(enemy, "FÚRIA", UIStyle.COPPER, 1.1, 52)

func _enemy_died(enemy: CombatActor) -> void:
	enemy.set_meta("aggroed", false)
	enemy.set_meta("telegraph_time", 0.0)
	var elite: bool = bool(enemy.get_meta("elite", false))
	var rewarded: bool = session.reward_enemy(enemy.boss, str(enemy.get_meta("archetype", "")), elite)
	if player.health.current > 0:
		player.health.heal(22)
	if elite and rewarded:
		hud.show_notice("Variante ancestral derrotada: espólio reforçado.")
	elif enemy.boss and rewarded:
		hud.show_notice("Guardião derrotado. Equipamento raro recolhido; o caminho está aberto.")
	if bool(enemy.get_meta("arena", false)):
		arena_alive = maxi(0, arena_alive - 1)
		if arena_alive == 0:
			if arena_wave < 2:
				arena_wave += 1
				_spawn_arena_wave()
			else:
				_finish_arena()
	_respawn_enemy(enemy)

func _respawn_enemy(enemy: CombatActor) -> void:
	if bool(enemy.get_meta("arena", false)):
		await _create_respawn_timer(2.0).timeout
		if is_instance_valid(enemy):
			enemy.queue_free()
		return
	var hold: float = maxf(2.0, enemy.visual.death_duration) if enemy.boss else 2.0
	await _create_respawn_timer(hold).timeout
	if not is_instance_valid(enemy):
		return
	enemy.visible = false
	var hidden: float = 24.0 - (hold - 2.0) if enemy.boss else 10.0
	await _create_respawn_timer(hidden).timeout
	if not is_instance_valid(enemy):
		return
	enemy.position = enemy.spawn_position
	enemy.visible = true
	var archetype: Dictionary = CATALOG.enemy(str(enemy.get_meta("archetype", "raider")))
	enemy.damage = int(archetype.get("damage", 11))
	enemy.speed = float(archetype.get("speed", 2.8))
	enemy.set_meta("phase_index", 0)
	enemy.set_meta("aggroed", false)
	enemy.set_meta("telegraph_time", 0.0)
	enemy.set_meta("attack_effect", archetype.get("effect", {}))
	enemy.status.clear()
	enemy.configure(str(archetype.get("model", "Creep")), false, int(archetype.get("health", 75)), str(archetype.get("title", "")))
	enemy.set_nameplate_depth_test(true)
	enemy.nameplate.visible = false

func _create_respawn_timer(seconds: float) -> SceneTreeTimer:
	var scale: float = maxf(0.001, respawn_time_scale)
	return get_tree().create_timer(maxf(0.001, seconds * scale))

func _player_died() -> void:
	if respawn_pending:
		return
	respawn_pending = true
	flight.reset()
	_dismount(false)
	player.visual.rotation.x = 0.0
	player.visual.rotation.z = 0.0
	_abort_arena()
	skill_cooldowns.clear()
	pending_splash.clear()
	pending_effect.clear()
	player.status.clear()
	hud.show_notice("Você caiu. Retornando ao pouso; sem perda de progresso neste protótipo.")
	await _create_respawn_timer(2.0).timeout
	player.position = Vector3(0, 0, 5)
	var player_character: Dictionary = state.world.character()
	player.configure(
		str(CATALOG.classes[state.data.class_id].model),
		state.data.class_id == "ranger",
		int(state.stats().health),
		str(CATALOG.classes[state.data.class_id].name),
		str(player_character.get("presentation_id", PlayerAppearanceCatalog.DEFAULT_PRESENTATION))
	)
	player.health.restore()
	traveling = false
	target = null
	respawn_pending = false
	session.set_position(player.position)
	session.save_now()

func _nearest_enemy() -> CombatActor:
	var nearest: CombatActor
	var distance: float = 40.0
	for enemy: CombatActor in enemies:
		if not is_instance_valid(enemy) or enemy.health.current <= 0:
			continue
		if not _enemy_awake(enemy):
			continue
		var current: float = player.position.distance_to(enemy.position)
		if current < distance:
			nearest = enemy
			distance = current
	return nearest

func _sync_character() -> void:
	var player_character: Dictionary = state.world.character()
	var presentation_id: String = str(player_character.get("presentation_id", PlayerAppearanceCatalog.DEFAULT_PRESENTATION))
	var changed_class: bool = active_class != state.data.class_id
	var changed_appearance: bool = active_presentation != presentation_id
	var level: int = int(state.progress().level)
	var definition: Dictionary = CATALOG.classes[state.data.class_id]
	if changed_class or changed_appearance:
		active_class = state.data.class_id
		active_presentation = presentation_id
		player.configure(str(definition.model), active_class == "ranger", int(state.stats().health), str(definition.name), active_presentation)
		player.attack.cancel()
		player.status.clear()
	player.health.configure(int(state.stats().health), changed_class or level != last_level)
	last_level = level
	player.damage = int(state.stats().attack)
	player.defense = int(state.stats().defense)
	player.speed = float(definition.speed)
	active_skills = state.skills_for_class()

func _switch_class(id: String) -> void:
	if player.position.z < 0 or player.health.current <= 0 or player.visual.attacking:
		hud.show_notice("Troque de classe no pouso, fora de combate.")
		return
	session.switch_class(id)

func _travel(place: String) -> void:
	if player.health.current <= 0:
		return
	flight.reset()
	player.visual.rotation.x = 0.0
	player.visual.rotation.z = 0.0
	if place == "home":
		player.position = Vector3(0, 0, 5)
		player.attack.cancel()
		player.health.restore()
		player.status.clear()
		pending_effect.clear()
		pending_splash.clear()
		traveling = false
		target = null
		auto_combat = false
		hud.auto_enabled = false
		hud.auto_button.text = "5  Auto: desligado"
		session.set_position(player.position)
		session.save_now()
	elif place == "boss":
		destination = Vector3(0, 0, -26)
		traveling = true
		hud.close_panel()
	elif place == "vale":
		destination = Vector3(0, 0, -50)
		traveling = true
		hud.close_panel()
	elif place == "dungeon":
		destination = Vector3(0, 0, -72)
		traveling = true
		hud.close_panel()
	elif place == "coast":
		destination = Vector3(0, 0, -104)
		traveling = true
		hud.close_panel()
	elif place == "lighthouse":
		destination = Vector3(0, 0, -140)
		traveling = true
		hud.close_panel()
	else:
		destination = Vector3(0, 0, -14)
		traveling = true
		hud.close_panel()

func _set_auto(enabled: bool) -> void:
	auto_combat = enabled
	traveling = false

func _command(action: String) -> void:
	match action:
		"attack": _attack(false)
		"skill": _attack(true)
		"skill_1": _cast_skill(0)
		"skill_2": _cast_skill(1)
		"skill_3": _cast_skill(2)
		"auto": hud._toggle_auto()
		"target": target = _nearest_enemy()
		"inventory": hud.show_tab("Inventário")
		"character": hud.show_tab("Personagem")
		"summon": hud.show_tab("Invocação")
		"collection": hud.show_tab("Coleções")
		"mount": _toggle_mount()
		"glide": _toggle_glide()
		"jump": _jump()
		"talk": _talk()
		"close":
			if is_instance_valid(active_dialogue_balloon):
				_close_dialogue()
			else:
				hud.close_panel()

func _world_click(point: Vector2) -> void:
	var start: Vector3 = camera.project_ray_origin(point)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start + camera.project_ray_normal(point) * 150.0, 2)
	query.exclude = [player.get_rid()]
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if result.get("collider") is CombatActor:
		target = result.collider
		_attack(false)

func _return_to_menu() -> void:
	if ready_to_play:
		session.save_now()
	_set_ambience(&"", 0.6)
	get_tree().change_scene_to_file("res://features/menu/main_menu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and ready_to_play:
		session.save_now()
