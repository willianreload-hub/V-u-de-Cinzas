@tool
class_name VillagerLite
extends CharacterBody3D
## Village NPC Kit Lite: a villager that idles and wanders on a navmesh.
## Full version (schedules, work, carry, talk, sit, flee, cower, IK hooks):
## https://dangalg.itch.io/village-npc-kit

const LIBRARY_PATH := "res://assets/animations/ual/villager.res"
## Speed the UAL Jog_Fwd clip was authored at (m/s). Moving at this speed avoids foot sliding.
const WALK_CLIP_SPEED := 1.04

enum State { IDLE, WANDER }

## Rigged Quaternius-compatible character (Universal Animation Library skeleton).
@export var character_scene: PackedScene
## Villager wanders within this radius of its start position.
@export var wander_radius: float = 8.0
## Optional wander targets; if set, these are used instead of random points.
@export var wander_points: Array[Node3D] = []
## Seconds spent idling between walks (random in range).
@export var idle_time: Vector2 = Vector2(2.0, 6.0)
@export var walk_speed: float = WALK_CLIP_SPEED
@export var turn_speed: float = 8.0
@export var random_seed: int = 0
## Tint for hair/eyebrow meshes (Quaternius hair textures are light grey). Alpha 0 = leave as is.
@export var hair_color: Color = Color(0.32, 0.2, 0.11, 1.0)

var state: State = State.IDLE
var model: Node3D
var anim: AnimationPlayer

@onready var agent: NavigationAgent3D = $NavigationAgent3D

var _rng := RandomNumberGenerator.new()
var _home := Vector3.ZERO
var _timer := 0.0
var _stuck := 0.0
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))


func _ready() -> void:
	_setup_model()
	if Engine.is_editor_hint():
		return
	if random_seed != 0:
		_rng.seed = random_seed
	else:
		_rng.randomize()
	_home = global_position
	_enter_idle()


func _setup_model() -> void:
	model = get_node_or_null("Model") as Node3D
	if model == null and character_scene != null:
		model = character_scene.instantiate() as Node3D
		model.name = "Model"
		add_child(model)
	if model == null or Engine.is_editor_hint():
		return
	if hair_color.a > 0.0:
		_tint_hair()
	anim = AnimationPlayer.new()
	anim.name = "VillagerAnim"
	anim.add_animation_library(&"", load(LIBRARY_PATH) as AnimationLibrary)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	add_child(anim)
	anim.root_node = anim.get_path_to(model)
	anim.play(&"UAL_Idle")


func _enter_idle() -> void:
	state = State.IDLE
	_timer = _rng.randf_range(idle_time.x, idle_time.y)
	if anim:
		anim.play(&"UAL_Idle", 0.3)


func _enter_wander() -> void:
	state = State.WANDER
	_stuck = 0.0
	agent.target_position = _pick_point()
	if anim:
		anim.play(&"UAL_Jog_Fwd", 0.3)


func _pick_point() -> Vector3:
	var p: Vector3
	if not wander_points.is_empty():
		p = wander_points[_rng.randi() % wander_points.size()].global_position
	else:
		var a := _rng.randf() * TAU
		p = _home + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(2.0, wander_radius)
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		p = NavigationServer3D.map_get_closest_point(map, p)
	return p


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var want := Vector3.ZERO
	match state:
		State.IDLE:
			_timer -= delta
			if _timer <= 0.0:
				_enter_wander()
		State.WANDER:
			var to := agent.target_position - global_position
			to.y = 0.0
			if to.length() < 0.35 or (agent.is_navigation_finished() and to.length() < 1.2):
				_enter_idle()
			else:
				var dir := agent.get_next_path_position() - global_position
				dir.y = 0.0
				if dir.length() > 0.001:
					want = dir.normalized() * walk_speed
				# No progress for 2 s: give up and idle.
				_stuck = _stuck + delta if get_real_velocity().length() < walk_speed * 0.15 else 0.0
				if _stuck > 2.0:
					_enter_idle()
	velocity.x = want.x
	velocity.z = want.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	if want.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(want.x, want.z), clampf(turn_speed * delta, 0.0, 1.0))
	if anim and state == State.WANDER:
		# Keep the feet planted: playback speed follows actual ground speed.
		var v := Vector2(velocity.x, velocity.z).length()
		anim.speed_scale = clampf(v / WALK_CLIP_SPEED, 0.6, 1.5)
	elif anim:
		anim.speed_scale = 1.0


func _tint_hair() -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.begins_with("Hair") or nm.begins_with("Eyebrows")) or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m is BaseMaterial3D:
				var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.albedo_color = hair_color
				mi.set_surface_override_material(s, d)
