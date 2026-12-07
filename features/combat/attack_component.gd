class_name AttackComponent
extends Node

signal hit_requested(target: Node3D, amount: int, empowered: bool)

var cooldown: float = 0.0
var skill_cooldown: float = 0.0
var target: WeakRef
var pending_damage: int = 0
var pending_empowered: bool = false
var pending_critical: bool = false

func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	skill_cooldown = maxf(0.0, skill_cooldown - delta)

func begin(victim: Node3D, amount: int, skill: bool, skill_delay: float, interval: float = 1.0, critical: bool = false) -> bool:
	if cooldown > 0.0 or (skill and skill_cooldown > 0.0):
		return false
	cooldown = maxf(0.2, interval)
	if skill:
		skill_cooldown = skill_delay
	target = weakref(victim)
	pending_damage = amount
	pending_empowered = skill
	pending_critical = critical
	return true

func resolve_impact() -> void:
	if target == null or pending_damage <= 0:
		return
	var victim: Node3D = target.get_ref()
	var amount: int = pending_damage
	pending_damage = 0
	if is_instance_valid(victim):
		hit_requested.emit(victim, amount, pending_empowered)

func cancel() -> void:
	target = null
	pending_damage = 0
