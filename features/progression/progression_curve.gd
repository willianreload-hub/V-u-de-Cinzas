class_name ProgressionCurve
extends Resource

@export var base_xp: int = 20
@export var breakpoint_level: int = 55
@export var post_breakpoint_growth: float = 0.08
@export var post_breakpoint_exponent: float = 1.5

const MAX_XP: int = 9000000000000000000

func xp_to_next(level: int) -> int:
	var safe_level: int = maxi(1, level)
	var value: float = float(base_xp) * float(safe_level) * float(safe_level)
	if safe_level >= breakpoint_level:
		var offset: float = float(safe_level - (breakpoint_level - 1))
		value *= 1.0 + post_breakpoint_growth * pow(offset, post_breakpoint_exponent)
	if value >= float(MAX_XP):
		return MAX_XP
	return int(round(value))
