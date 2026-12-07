class_name StatusComponent
extends Node

signal changed
signal expired(kind: String)

var effects: Dictionary = {}
var shield_amount: int = 0
var shield_time: float = 0.0

func tick(delta: float, health: HealthComponent) -> void:
	if shield_time > 0.0:
		shield_time = maxf(0.0, shield_time - delta)
		if shield_time == 0.0:
			shield_amount = 0
			changed.emit()
	for kind: Variant in effects.keys():
		var effect: Dictionary = effects[kind]
		effect.time -= delta
		if str(kind) == "burn" and health != null and health.current > 0:
			effect.accum = float(effect.get("accum", 0.0)) + delta
			while float(effect.accum) >= 1.0 and health.current > 0:
				effect.accum = float(effect.accum) - 1.0
				health.apply_damage(maxi(1, roundi(float(effect.get("power", 1.0)))))
		if float(effect.time) <= 0.0:
			effects.erase(kind)
			expired.emit(str(kind))
	changed.emit()

func apply(kind: String, duration: float, power: float = 0.0) -> bool:
	if kind.is_empty() or duration <= 0.0:
		return false
	var current: Dictionary = effects.get(kind, {})
	var kept_accum: float = float(current.get("accum", 0.0))
	effects[kind] = {
		"time": maxf(duration, float(current.get("time", 0.0))),
		"power": maxf(power, float(current.get("power", 0.0))),
		"accum": kept_accum
	}
	changed.emit()
	return true

func apply_shield(amount: int, duration: float) -> void:
	shield_amount = maxi(0, amount)
	shield_time = maxf(0.0, duration)
	changed.emit()

func absorb(amount: int) -> int:
	if shield_amount <= 0:
		return amount
	var absorbed: int = mini(shield_amount, amount)
	shield_amount -= absorbed
	if shield_amount == 0:
		shield_time = 0.0
	changed.emit()
	return amount - absorbed

func is_stunned() -> bool:
	return effects.has("stun")

func speed_multiplier() -> float:
	if is_stunned():
		return 0.0
	if effects.has("slow"):
		return 1.0 - clampf(float(effects.slow.get("power", 0.3)), 0.0, 0.8)
	return 1.0

func summary() -> String:
	var tags: Array[String] = []
	if is_stunned():
		tags.append("atordoado")
	if effects.has("burn"):
		tags.append("queimando")
	if effects.has("slow"):
		tags.append("lento")
	if shield_amount > 0:
		tags.append("escudo %d" % shield_amount)
	return " · ".join(tags)

func clear() -> void:
	effects.clear()
	shield_amount = 0
	shield_time = 0.0
	changed.emit()
