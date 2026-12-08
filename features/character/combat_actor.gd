class_name CombatActor
extends CharacterBody3D

const StatusScript = preload("res://features/combat/status_component.gd")

var health: HealthComponent
var movement: MovementComponent
var visual: CharacterVisual
var attack: AttackComponent
var status
var navigation_agent: NavigationAgent3D
var navigation_active: bool = false
var navigation_destination: Vector3
var resistances: Dictionary = {}
var desired_direction: Vector3 = Vector3.ZERO
var speed: float = 5.0
var defense: int = 5
var damage: int = 18
var boss: bool = false
var gliding: bool = false
var descending: bool = false
var spawn_position: Vector3
var nameplate: RichText3D
var collision: CollisionShape3D
var footsteps_enabled: bool = false
var footstep_surface: StringName = &"dirt"
var footstep_distance: float = 0.0

func _ready() -> void:
	health = HealthComponent.new()
	movement = MovementComponent.new()
	visual = CharacterVisual.new()
	attack = AttackComponent.new()
	status = StatusScript.new()
	add_child(health)
	add_child(movement)
	add_child(visual)
	add_child(attack)
	add_child(status)
	navigation_agent = NavigationAgent3D.new()
	navigation_agent.name = "NavigationAgent"
	navigation_agent.radius = 0.5
	navigation_agent.path_desired_distance = 0.55
	navigation_agent.target_desired_distance = 0.65
	navigation_agent.path_max_distance = 1.5
	navigation_agent.avoidance_enabled = false
	add_child(navigation_agent)
	collision = CollisionShape3D.new()
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 2.0
	collision.shape = shape
	collision.position.y = 1.0
	add_child(collision)
	collision_layer = 2
	collision_mask = 1
	visual.impact.connect(attack.resolve_impact)
	health.depleted.connect(_on_death)
	health.changed.connect(_update_nameplate)
	status.changed.connect(_refresh_nameplate)
	nameplate = RichText3D.new()
	nameplate.position.y = 2.8
	nameplate.font = UIStyle.BODY
	nameplate.font_size = 58
	nameplate.outline_size = 5
	nameplate.outline_color = UIStyle.INK
	nameplate.size = Vector2(5.0, 2.1)
	nameplate.text_width = 560
	nameplate.billboard_mode = 2
	nameplate.set_meta("title_color", UIStyle.PAPER.to_html(false))
	var plate_material: StandardMaterial3D = nameplate.material_override
	plate_material.no_depth_test = true
	nameplate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nameplate)

func configure(model_name: String, ranged: bool, maximum: int, title: String, presentation_id: String = "") -> void:
	visual.configure(model_name, ranged, presentation_id)
	var shape: CapsuleShape3D = collision.shape
	shape.radius = 0.55 if model_name == "Creep" else 0.42
	shape.height = 2.2 if model_name == "Creep" else 2.0
	collision.position.y = shape.height * 0.5
	nameplate.position.y = 2.9 if model_name == "Creep" else (3.3 if model_name == "Bronthak" else (4.0 if boss else 2.8))
	nameplate.text = title
	nameplate.set_meta("title", title)
	health.configure(maximum)

func set_nameplate_title_color(color: Color) -> void:
	nameplate.set_meta("title_color", color.to_html(false))
	_refresh_nameplate()

func set_nameplate_depth_test(enabled: bool) -> void:
	var plate_material: StandardMaterial3D = nameplate.material_override
	plate_material.no_depth_test = not enabled

func _physics_process(delta: float) -> void:
	attack.tick(delta)
	status.tick(delta, health)
	var direction: Vector3 = desired_direction
	if navigation_active:
		if navigation_agent.is_navigation_finished():
			direction = Vector3.ZERO
		else:
			var next_position: Vector3 = navigation_agent.get_next_path_position()
			direction = next_position - global_position
			direction.y = 0.0
			direction = direction.normalized()
	if health.current <= 0 or visual.attacking or status.is_stunned():
		direction = Vector3.ZERO
	var previous_position: Vector3 = global_position
	movement.move_body(self, direction, speed * status.speed_multiplier(), delta, gliding, descending)
	var traveled: Vector3 = global_position - previous_position
	traveled.y = 0.0
	tick_footsteps(traveled.length(), footstep_surface, is_on_floor(), direction.length_squared() > 0.01)
	if direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 12.0))
	visual.locomotion(direction.length_squared() > 0.01 and not gliding, delta)

func navigate_to(point: Vector3) -> void:
	if not navigation_active or navigation_destination.distance_to(point) > 0.35:
		navigation_destination = point
		navigation_agent.target_position = point
	navigation_active = true

func stop_navigation() -> void:
	navigation_active = false
	desired_direction = Vector3.ZERO

func navigation_finished() -> bool:
	return navigation_active and navigation_agent.is_navigation_finished()

func tick_footsteps(distance: float, surface: StringName, grounded: bool, moving: bool) -> void:
	if not footsteps_enabled or health.current <= 0 or gliding or not grounded or not moving or distance <= 0.01:
		footstep_distance = 0.0
		return
	footstep_distance += distance
	var current_speed: float = speed * status.speed_multiplier()
	var stride: float = 1.8 if current_speed >= 6.5 else 1.45
	if footstep_distance < stride:
		return
	footstep_distance = fmod(footstep_distance, stride)
	var pace: StringName = &"run" if current_speed >= 6.5 else &"walk"
	var audio: Node = get_node_or_null("/root/GameAudio")
	if audio != null:
		audio.call("play_random_sfx", StringName("footstep_%s_%s" % [surface, pace]), global_position)

func apply_effect(effect: Dictionary, rng: RandomNumberGenerator) -> bool:
	var kind: String = str(effect.get("kind", ""))
	if kind.is_empty():
		return false
	if rng.randf() > clampf(float(effect.get("chance", 1.0)), 0.0, 1.0):
		return false
	var resistance: float = float(resistances.get(kind, 1.0))
	if resistance <= 0.0:
		return false
	return status.apply(kind, float(effect.get("duration", 2.0)) * resistance, float(effect.get("power", 0.0)) * resistance)

func face(point: Vector3) -> void:
	var direction: Vector3 = point - global_position
	visual.rotation.y = atan2(direction.x, direction.z)

func _on_death() -> void:
	stop_navigation()
	desired_direction = Vector3.ZERO
	attack.cancel()
	status.clear()
	visual.show_death()

func _update_nameplate(current: int, maximum: int) -> void:
	if nameplate != null:
		_refresh_nameplate()

func _refresh_nameplate() -> void:
	if nameplate == null or status == null:
		return
	var tag: String = status.summary()
	var status_line: String = "" if tag.is_empty() else "\n[color=#c97970][font_size=24]%s[/font_size][/color]" % tag
	nameplate.text = "[center][color=#fff3df][b][font_size=50]%s[/font_size][/b][/color]\n[color=#e2edf2][font_size=36]%d / %d vida[/font_size][/color]%s[/center]" % [
		str(nameplate.get_meta("title", "")),
		health.current,
		health.maximum,
		status_line
	]
