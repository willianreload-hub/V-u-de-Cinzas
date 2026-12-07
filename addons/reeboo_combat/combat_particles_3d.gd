@tool
class_name ReebooCombatParticles3D
extends GPUParticles3D
## REEBOO Labs Combat VFX - one particle layer of an effect (sparks, embers, puffs, debris, motes ...).
## Its parent ReebooCombatFX3D starts it `delay` seconds into the effect: a one-shot burst (restart), or, with `sustain`,
## a stream that keeps spawning until the effect stops. The draw pass shader (material_override) takes the effect colours.
## Particles in local coordinates follow the node (size, speed and gravity scale with effect_scale and the node scale);
## world-space emitters (trails) get their particle size scaled when the effect is scaled.

## Seconds after the effect starts.
@export var delay := 0.0
## Keep spawning until the effect stops (trails, auras, beams); off = one burst.
@export var sustain := false

var _base := Transform3D.IDENTITY
var _has_base := false
var _mat: ShaderMaterial
var _started := false
var _stop_at := -1.0
var _pm_orig: ParticleProcessMaterial
var _pm_scaled := 1.0


func cfx_reset(_fx: Node) -> void:
	if not _has_base:
		_base = transform
		_has_base = true
	_mat = material_override as ShaderMaterial
	emitting = false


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
	_started = false
	_stop_at = -1.0
	emitting = false
	speed_scale = fx.speed
	var k: float = fx.total_scale()
	transform = Transform3D(Basis(_base.basis.x * k, _base.basis.y * k, _base.basis.z * k), _base.origin * k)
	if not local_coords:
		var node_k: float = fx.global_basis.get_scale().length() / sqrt(3.0)
		_scale_particles(k * node_k)


## World-space emitters: particle size does not follow the node, so scale the process material (own copy).
func _scale_particles(k: float) -> void:
	var pm := process_material as ParticleProcessMaterial
	if pm == null or is_equal_approx(k, _pm_scaled):
		return
	if _pm_orig == null:
		_pm_orig = pm
	var copy := _pm_orig.duplicate() as ParticleProcessMaterial
	copy.scale_min = _pm_orig.scale_min * k
	copy.scale_max = _pm_orig.scale_max * k
	process_material = copy
	_pm_scaled = k


func cfx_stop(_fx: Node, t: float) -> void:
	_stop_at = t
	if sustain:
		emitting = false


func cfx_end_time(fx: Node) -> float:
	if sustain:
		return delay + fx.sustain_time + lifetime
	return delay + lifetime


func cfx_update(_fx: Node, t: float) -> bool:
	if not _started:
		if _stop_at >= 0.0 and sustain:
			return false
		if t >= delay:
			_started = true
			if sustain:
				emitting = true
			else:
				restart()
		return true
	if sustain:
		return _stop_at < 0.0 or t < _stop_at + lifetime
	return t < delay + lifetime
