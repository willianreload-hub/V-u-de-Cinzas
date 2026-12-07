@tool
class_name ReebooCombatFX3D
extends Node3D
## REEBOO Labs Combat VFX - the root node of every effect scene.
## Plays its layers (ReebooCombatLayer3D meshes, ReebooCombatParticles3D emitters, ReebooCombatLight3D lights) on one
## timeline, recolours them all from three colours (core, main, edge) or an element preset, and scales size and speed.
## Drop a scene from addons/reeboo_combat/effects into your level and press Play (autostart), or call play() from code.

## Emitted once per play at the contact moment of the effect (the hit lands). strength = design strength x intensity.
signal impact(strength: float)
## Emitted when every layer has finished (after stop() for sustained effects).
signal finished

enum Element { CUSTOM, FIRE, ICE, LIGHTNING, POISON, HOLY, SHADOW, ARCANE, WATER, WIND, EARTH, BLOOD, STEEL }

## Core (hottest), main and edge (coolest) colour of each element preset.
const PALETTES := {
	Element.FIRE: [Color(1.0, 0.94, 0.72), Color(1.0, 0.47, 0.1), Color(0.62, 0.08, 0.04)],
	Element.ICE: [Color(0.92, 0.99, 1.0), Color(0.42, 0.8, 1.0), Color(0.1, 0.27, 0.7)],
	Element.LIGHTNING: [Color(0.96, 0.97, 1.0), Color(0.55, 0.62, 1.0), Color(0.28, 0.14, 0.75)],
	Element.POISON: [Color(0.9, 1.0, 0.55), Color(0.42, 0.88, 0.2), Color(0.25, 0.1, 0.38)],
	Element.HOLY: [Color(1.0, 0.99, 0.86), Color(1.0, 0.8, 0.32), Color(0.75, 0.42, 0.1)],
	Element.SHADOW: [Color(0.9, 0.62, 1.0), Color(0.48, 0.16, 0.78), Color(0.12, 0.03, 0.22)],
	Element.ARCANE: [Color(1.0, 0.85, 0.98), Color(0.95, 0.3, 0.86), Color(0.36, 0.1, 0.62)],
	Element.WATER: [Color(0.88, 1.0, 1.0), Color(0.25, 0.7, 0.95), Color(0.05, 0.25, 0.55)],
	Element.WIND: [Color(0.95, 1.0, 0.97), Color(0.55, 0.95, 0.8), Color(0.15, 0.48, 0.5)],
	Element.EARTH: [Color(0.98, 0.86, 0.6), Color(0.7, 0.48, 0.25), Color(0.3, 0.18, 0.1)],
	Element.BLOOD: [Color(1.0, 0.7, 0.62), Color(0.85, 0.08, 0.1), Color(0.32, 0.0, 0.05)],
	Element.STEEL: [Color(1.0, 1.0, 1.0), Color(0.56, 0.74, 1.0), Color(0.2, 0.3, 0.62)],
}

@export_group("Look")
## Pick an element to recolour the whole effect; changing a colour by hand sets it back to Custom.
@export var element: Element = Element.CUSTOM:
	set(v):
		element = v
		if v != Element.CUSTOM and PALETTES.has(v):
			_preset_lock = true
			color_core = PALETTES[v][0]
			color_main = PALETTES[v][1]
			color_edge = PALETTES[v][2]
			_preset_lock = false
			_apply_look()
## Hottest colour (white-hot centres, the blade line, spark cores).
@export var color_core := Color(1.0, 0.94, 0.72):
	set(v):
		color_core = v
		_colour_changed()
## Body colour of the effect.
@export var color_main := Color(1.0, 0.47, 0.1):
	set(v):
		color_main = v
		_colour_changed()
## Coolest colour (outer edges, fading embers, smoke shadows).
@export var color_edge := Color(0.62, 0.08, 0.04):
	set(v):
		color_edge = v
		_colour_changed()
## Brightness of every glow layer and light (0 = invisible glow, 1 = as designed).
@export_range(0.0, 3.0, 0.01) var intensity := 1.0:
	set(v):
		intensity = v
		_apply_look()
## Turn the flash lights off (many effects at once, or a bright scene).
@export var light_enabled := true

@export_group("Size and timing")
## Size of the whole effect (also follows this node's own scale).
@export_range(0.1, 5.0, 0.01) var effect_scale := 1.0
## Playback speed (2 = twice as fast, 0.5 = slow motion).
@export_range(0.1, 4.0, 0.01) var speed := 1.0

@export_group("Playback")
## One-shot effects: play again after loop_delay. Sustained effects (auras, beams): keep going until stop().
@export var loop := false
@export_range(0.0, 5.0, 0.05) var loop_delay := 0.8
## Play when the node enters the scene tree (in a running game, not in the editor).
@export var autostart := true
## Free this node after it has finished (fire-and-forget effects spawned from code).
@export var free_when_finished := false
## Preview the effect in the editor.
@export_tool_button("Play", "Play") var preview_play := _editor_play

@export_group("Design")
## Seconds into the effect when the hit lands (impact signal, camera shake, hit-stop).
@export var impact_time := 0.0
## Design strength of the hit (0.2 light jab .. 2 huge explosion), sent with impact().
@export var impact_strength := 1.0
## Effect has sustained layers (aura, beam, projectile body).
@export var sustained := false
## A sustained effect with loop off stops itself after this many seconds.
@export var sustain_time := 2.0

enum { IDLE, PLAYING, WAITING }

var _state := IDLE
var _t := 0.0
var _stop_t := -1.0
var _impact_done := false
var _wait := 0.0
var _layers: Array[Node] = []
var _preset_lock := false
var _ready_done := false


func _ready() -> void:
	_ready_done = true
	_collect()
	_apply_look()
	set_process(false)
	for l in _layers:
		l.cfx_reset(self)
	if autostart and not Engine.is_editor_hint():
		play()


func _colour_changed() -> void:
	if not _preset_lock and element != Element.CUSTOM and PALETTES.has(element):
		var p: Array = PALETTES[element]
		if not (color_core.is_equal_approx(p[0]) and color_main.is_equal_approx(p[1]) and color_edge.is_equal_approx(p[2])):
			element = Element.CUSTOM
	_apply_look()


func _editor_play() -> void:
	play()


## Layer nodes of this effect (nested ReebooCombatFX3D children are effects of their own and not included).
func _collect() -> void:
	_layers.clear()
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c is ReebooCombatFX3D:
				continue
			if c.has_method("cfx_update"):
				_layers.append(c)
			stack.append(c)


## Writes the colours and intensity into every layer material and light.
func _apply_look() -> void:
	if not _ready_done:
		return
	for l in _layers:
		l.cfx_look(self)


## Plays the effect from the start (restarts it if it is playing).
func play() -> void:
	if not _ready_done:
		return
	_t = 0.0
	_stop_t = -1.0
	_impact_done = false
	_state = PLAYING
	_apply_look()
	for l in _layers:
		l.cfx_start(self)
	set_process(true)
	if impact_time <= 0.0:
		_send_impact()


## Ends the effect: sustained layers fade out, emitters stop spawning, live particles finish; no further loop.
func stop() -> void:
	if _state == WAITING:
		_state = IDLE
		set_process(false)
		return
	if _state != PLAYING or _stop_t >= 0.0:
		return
	_stop_t = _t
	for l in _layers:
		l.cfx_stop(self, _t)


func is_playing() -> bool:
	return _state == PLAYING


## Seconds of one play at the current speed (sustained effects: intro + sustain_time + fade out).
func duration() -> float:
	var end := 0.0
	for l in _layers:
		end = maxf(end, l.cfx_end_time(self))
	return end / maxf(speed, 0.01)


## Seconds into the effect (effect time, before speed) - used by the layers.
func effect_time() -> float:
	return _t


func stopped_at() -> float:
	return _stop_t


## Scale every layer applies on top of its own transform (effect_scale; world-space emitters also take the node scale).
func total_scale() -> float:
	return effect_scale


func _send_impact() -> void:
	_impact_done = true
	impact.emit(impact_strength * intensity)


func _process(delta: float) -> void:
	if _state == WAITING:
		_wait -= delta
		if _wait <= 0.0:
			play()
		return
	if _state != PLAYING:
		set_process(false)
		return
	_t += delta * speed
	if not _impact_done and _t >= impact_time:
		_send_impact()
	if sustained and not loop and _stop_t < 0.0 and _t >= sustain_time:
		stop()
	var alive := false
	for l in _layers:
		if l.cfx_update(self, _t):
			alive = true
	if not alive:
		_finish()


func _finish() -> void:
	var looped := loop and not sustained and _stop_t < 0.0
	_state = IDLE
	set_process(false)
	finished.emit()
	if looped:
		_state = WAITING
		_wait = loop_delay
		set_process(true)
	elif free_when_finished and not Engine.is_editor_hint():
		queue_free()
