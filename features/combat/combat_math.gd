class_name CombatMath
extends RefCounted

static func damage(attack: int, defense: int, multiplier: float = 1.0) -> int:
	return maxi(1, roundi(float(attack) * multiplier - float(defense) * 0.45))

static func strike(attack: int, defense: int, multiplier: float, critical_chance: float, critical_factor: float, rng: RandomNumberGenerator) -> Dictionary:
	var critical: bool = rng.randf() < clampf(critical_chance, 0.0, 1.0)
	var factor: float = multiplier * maxf(1.0, critical_factor) if critical else multiplier
	return {
		"damage": damage(attack, defense, factor),
		"critical": critical
	}
