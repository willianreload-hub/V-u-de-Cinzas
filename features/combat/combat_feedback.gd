class_name CombatFeedback
extends Node3D

const HIT_SCENE: PackedScene = preload("res://addons/reeboo_combat/effects/impacts/hit_critical.tscn")
const SLASH_SCENE: PackedScene = preload("res://addons/reeboo_combat/effects/slashes/slash_steel_horizontal.tscn")
const MAX_ACTIVE: int = 14

var active: Array[Node3D] = []

func play_impact(point: Vector3, incoming: Vector3, critical: bool, boss: bool = false) -> void:
	_prune()
	if active.size() >= MAX_ACTIVE:
		return
	var fx = (HIT_SCENE if critical else SLASH_SCENE).instantiate()
	fx.autostart = false
	fx.free_when_finished = true
	fx.effect_scale = 1.15 if critical else (0.85 if boss else 0.55)
	fx.speed = 1.15
	add_child(fx)
	fx.global_position = point
	if incoming.length_squared() > 0.0001:
		var facing: Vector3 = point + incoming.normalized()
		if absf(incoming.normalized().dot(Vector3.UP)) < 0.99:
			fx.look_at(facing)
	fx.play()
	active.append(fx)

func active_count() -> int:
	_prune()
	return active.size()

func _prune() -> void:
	var kept: Array[Node3D] = []
	for node: Node3D in active:
		if is_instance_valid(node):
			kept.append(node)
	active = kept
