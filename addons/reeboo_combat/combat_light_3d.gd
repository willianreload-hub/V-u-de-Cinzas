@tool
class_name ReebooCombatLight3D
extends OmniLight3D
## REEBOO Labs Combat VFX - the flash light of an effect. Rises in `attack` seconds after `delay`, then decays over `life`.
## Takes the effect's core or main colour, its intensity and effect_scale (range); off when the effect's light_enabled is off.
## Shadows stay off (cheap; many hits at once).

@export var delay := 0.0
@export var life := 0.25
@export var attack := 0.02
@export var energy := 3.0
@export var base_range := 3.0
## 0 = core colour, 1 = main colour, 2 = edge colour.
@export_range(0, 2) var color_role := 1
## Sustained effects: the light holds while the effect plays and fades after stop().
@export var sustain := false
## Flicker amount for sustained fire / lightning lights.
@export_range(0.0, 1.0) var flicker := 0.0

var _stop_at := -1.0
var _scale := 1.0
var _fx_on := true


func cfx_reset(_fx: Node) -> void:
	light_energy = 0.0
	visible = false
	shadow_enabled = false


func cfx_look(fx: Node) -> void:
	light_color = [fx.color_core, fx.color_main, fx.color_edge][clampi(color_role, 0, 2)]
	_fx_on = fx.light_enabled


func cfx_start(fx: Node) -> void:
	_stop_at = -1.0
	_scale = fx.total_scale()
	_fx_on = fx.light_enabled
	omni_range = base_range * _scale


func cfx_stop(_fx: Node, t: float) -> void:
	_stop_at = t


func cfx_end_time(fx: Node) -> float:
	return delay + life + (fx.sustain_time if sustain else 0.0)


func cfx_update(fx: Node, t: float) -> bool:
	var local := t - delay
	var env := 0.0
	var alive := true
	if local < 0.0:
		env = 0.0
	elif sustain:
		env = minf(local / maxf(attack, 0.0001), 1.0)
		if _stop_at >= 0.0:
			var out := 1.0 - (t - maxf(_stop_at, delay)) / maxf(life, 0.0001)
			env = minf(env, out)
			alive = out > 0.0
	else:
		if local < attack:
			env = local / maxf(attack, 0.0001)
		else:
			var d := (local - attack) / maxf(life - attack, 0.0001)
			env = pow(maxf(1.0 - d, 0.0), 2.0)
			alive = d < 1.0
	if flicker > 0.0:
		env *= 1.0 - flicker * (0.5 + 0.5 * sin(t * 47.0) * sin(t * 29.0))
	light_energy = energy * env * fx.intensity
	visible = _fx_on and env > 0.001
	return alive
