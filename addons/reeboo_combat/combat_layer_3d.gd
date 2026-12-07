@tool
class_name ReebooCombatLayer3D
extends MeshInstance3D
## REEBOO Labs Combat VFX - one mesh layer of an effect (flash, ring, slash arc, pillar, orb, ground mark ...).
## Its parent ReebooCombatFX3D drives it: after `delay` it lives for `life` seconds, grows from size_start to size_end,
## spins and moves, and writes age / fade / seed / roll into its shader (addons/reeboo_combat/shaders/cfx_*.gdshader).

enum Mode { ONCE, REPEAT, SUSTAIN }
enum Ease { LINEAR, OUT, OUT_STRONG, IN, IN_OUT, OVERSHOOT }

## Seconds after the effect starts.
@export var delay := 0.0
## Seconds the layer lives (Repeat: one cycle; Sustain: the intro grow time).
@export var life := 0.5
## Once: one life. Repeat: cycles until the effect stops. Sustain: grows, then holds until stop(), then fades out.
@export var mode: Mode = Mode.ONCE
@export var size_start := Vector3.ONE
@export var size_end := Vector3.ONE
@export var size_ease: Ease = Ease.OUT
## Total turn over the life (degrees, around local Y; camera-facing layers turn around the view axis).
@export var spin_degrees := 0.0
## Offset over the life (metres, in the effect's space).
@export var move := Vector3.ZERO
## Random start angle for camera-facing layers.
@export var random_roll := true
## Sustain: shader age while holding; fade in / out seconds.
@export_range(0.0, 1.0) var hold_age := 0.3
@export var fade_in := 0.08
@export var fade_out := 0.3

var _base := Transform3D.IDENTITY
var _has_base := false
var _mat: ShaderMaterial
var _roll0 := 0.0
var _stop_at := -1.0
var _scale := 1.0


func cfx_reset(_fx: Node) -> void:
	if not _has_base:
		_base = transform
		_has_base = true
	_mat = material_override as ShaderMaterial
	visible = false


func cfx_look(fx: Node) -> void:
	if _mat == null:
		_mat = material_override as ShaderMaterial
	if _mat:
		_mat.set_shader_parameter("col_core", fx.color_core)
		_mat.set_shader_parameter("col_main", fx.color_main)
		_mat.set_shader_parameter("col_edge", fx.color_edge)
		_mat.set_shader_parameter("intensity", fx.intensity)


func cfx_start(fx: Node) -> void:
	if not _has_base:
		cfx_reset(fx)
	_stop_at = -1.0
	_scale = fx.total_scale()
	_roll0 = randf() * TAU if random_roll else 0.0
	if _mat:
		_mat.set_shader_parameter("seed", randf() * 100.0)
		_mat.set_shader_parameter("ground_h", _base.origin.y * _scale)
	visible = false


func cfx_stop(_fx: Node, t: float) -> void:
	_stop_at = t


func cfx_end_time(fx: Node) -> float:
	if mode == Mode.SUSTAIN:
		return delay + life + fx.sustain_time + fade_out
	if mode == Mode.REPEAT:
		return delay + maxf(life, fx.sustain_time)
	return delay + life


static func ease_value(x: float, e: int) -> float:
	x = clampf(x, 0.0, 1.0)
	match e:
		Ease.LINEAR:
			return x
		Ease.OUT:
			return 1.0 - pow(1.0 - x, 2.2)
		Ease.OUT_STRONG:
			return 1.0 - pow(1.0 - x, 4.5)
		Ease.IN:
			return x * x
		Ease.IN_OUT:
			return x * x * (3.0 - 2.0 * x)
		Ease.OVERSHOOT:
			var c := 2.2
			return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)
	return x


## Returns true while the layer is waiting or alive.
func cfx_update(fx: Node, t: float) -> bool:
	var local := t - delay
	if local < 0.0:
		visible = false
		return _stop_at < 0.0 or mode == Mode.ONCE
	var a := 0.0
	var f := 1.0
	var alive := true
	match mode:
		Mode.ONCE:
			a = local / maxf(life, 0.0001)
			if a >= 1.0:
				visible = false
				return false
		Mode.REPEAT:
			var cyc := floorf(local / maxf(life, 0.0001))
			a = fposmod(local, maxf(life, 0.0001)) / maxf(life, 0.0001)
			if _stop_at >= 0.0 and cyc > floorf((_stop_at - delay) / maxf(life, 0.0001)):
				visible = false
				return false
		Mode.SUSTAIN:
			a = minf(local / maxf(life, 0.0001), 1.0)
			f = minf(local / maxf(fade_in, 0.0001), 1.0)
			if _stop_at >= 0.0:
				var out := 1.0 - (t - maxf(_stop_at, delay)) / maxf(fade_out, 0.0001)
				f = minf(f, out)
				if out <= 0.0:
					visible = false
					return false
	var e := ease_value(a, size_ease)
	var s := size_start.lerp(size_end, e) * _scale
	var base := _base
	if fx.has_method("beam_base"):
		base = fx.beam_base(self, _base)
	var b := base.basis
	if spin_degrees != 0.0:
		b = b * Basis(Vector3.UP, deg_to_rad(spin_degrees) * e)
	transform = Transform3D(b * Basis.from_scale(s), (base.origin + move * e) * _scale)
	visible = f > 0.0005
	if _mat:
		_mat.set_shader_parameter("age", a if mode != Mode.SUSTAIN else hold_age * a)
		_mat.set_shader_parameter("fade", f)
		_mat.set_shader_parameter("roll", _roll0 + deg_to_rad(spin_degrees) * e)
	return alive
