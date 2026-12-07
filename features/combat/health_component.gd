class_name HealthComponent
extends Node

signal changed(current: int, maximum: int)
signal depleted

var maximum: int = 100
var current: int = 100

func configure(value: int, refill: bool = true) -> void:
	maximum = maxi(1, value)
	current = maximum if refill else mini(current, maximum)
	changed.emit(current, maximum)

func apply_damage(amount: int) -> void:
	if current <= 0:
		return
	current = maxi(0, current - maxi(0, amount))
	changed.emit(current, maximum)
	if current == 0:
		depleted.emit()

func heal(amount: int) -> void:
	if current > 0:
		current = mini(maximum, current + maxi(0, amount))
		changed.emit(current, maximum)

func restore() -> void:
	current = maximum
	changed.emit(current, maximum)
