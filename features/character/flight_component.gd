class_name FlightComponent
extends Node

signal state_changed(state: int)
signal notice(text: String)

enum State { GROUND, AIR, TAKEOFF, GLIDE, DIVE }

var state: int = State.GROUND
var body: CharacterBody3D
var catalog: GameCatalog

var stamina: float = 100.0
var cooldown: float = 0.0
var ceiling_y: float = 0.0
var grounded: bool = false
var descend: bool = false
var takeoff_timer: float = 0.0
var buffered_jump: float = 0.0
var coyote: float = 0.0
var ceiling_notice: bool = false

func setup(target: CharacterBody3D, definitions: GameCatalog) -> void:
	body = target
	catalog = definitions
	stamina = catalog.fly_stamina
	state = State.GROUND
	cooldown = 0.0

func reset() -> void:
	state = State.GROUND
	stamina = catalog.fly_stamina if catalog != null else 100.0
	cooldown = 0.0
	descend = false
	takeoff_timer = 0.0
	buffered_jump = 0.0
	coyote = 0.0
	ceiling_notice = false
	if body != null:
		body.velocity.y = 0.0
	state_changed.emit(state)

func is_flying() -> bool:
	return state == State.TAKEOFF or state == State.GLIDE or state == State.DIVE

func is_gliding() -> bool:
	return is_flying()

func is_grounded() -> bool:
	return state == State.GROUND

func stamina_ratio() -> float:
	if catalog == null or catalog.fly_stamina <= 0.0:
		return 0.0
	return clampf(stamina / catalog.fly_stamina, 0.0, 1.0)

func cooldown_ratio() -> float:
	if catalog == null or catalog.fly_cooldown <= 0.0:
		return 0.0
	return clampf(cooldown / catalog.fly_cooldown, 0.0, 1.0)

func request_jump() -> bool:
	if catalog == null or body == null or is_flying():
		return false
	if state == State.AIR and coyote <= 0.0:
		return false
	buffered_jump = catalog.jump_buffer
	return true

func set_descend(active: bool) -> void:
	descend = active if is_flying() else false
	if state == State.GLIDE and descend:
		state = State.DIVE
		state_changed.emit(state)
	elif state == State.DIVE and not descend:
		state = State.GLIDE
		state_changed.emit(state)

func toggle_glide(heading: Vector3, base_speed: float) -> bool:
	if catalog == null or body == null:
		return false
	if is_flying():
		_close(State.AIR)
		notice.emit("Planador recolhido. Você está caindo.")
		return true
	if cooldown > 0.0:
		notice.emit("O planador ainda se recompõe.")
		return false
	if state != State.GROUND and state != State.AIR:
		return false
	if stamina < catalog.fly_min_stamina:
		notice.emit("Vigor insuficiente para abrir o planador.")
		return false
	state = State.TAKEOFF
	descend = false
	takeoff_timer = catalog.fly_takeoff_time
	ceiling_y = body.position.y + catalog.fly_ceiling
	ceiling_notice = false
	body.velocity.y = maxf(body.velocity.y, catalog.fly_impulse)
	var flat: Vector3 = Vector3(heading.x, 0.0, heading.z)
	if flat.length_squared() > 0.001:
		flat = flat.normalized()
		var speed: float = base_speed * catalog.fly_speed * catalog.fly_takeoff_boost
		body.velocity.x = flat.x * speed
		body.velocity.z = flat.z * speed
	state_changed.emit(state)
	notice.emit("Planador aberto. Pouse ou pressione G para recolher.")
	return true

func tick(delta: float, grounded_now: bool) -> void:
	if catalog == null or body == null:
		return
	cooldown = maxf(0.0, cooldown - delta)
	buffered_jump = maxf(0.0, buffered_jump - delta)
	grounded = grounded_now
	if state == State.GROUND and not grounded_now:
		state = State.AIR
		state_changed.emit(state)
	if grounded_now and state == State.AIR and body.velocity.y <= 0.0:
		state = State.GROUND
		state_changed.emit(state)
	if grounded_now:
		coyote = catalog.jump_coyote
	else:
		coyote = maxf(0.0, coyote - delta)
	if state == State.GROUND:
		stamina = minf(catalog.fly_stamina, stamina + catalog.fly_stamina_regen * delta)
		if buffered_jump > 0.0:
			_jump()
	elif state == State.AIR and buffered_jump > 0.0 and coyote > 0.0:
		_jump()
	if state == State.TAKEOFF:
		takeoff_timer -= delta
		if takeoff_timer <= 0.0:
			state = State.GLIDE
			state_changed.emit(state)
	if state == State.GLIDE or state == State.DIVE:
		stamina = maxf(0.0, stamina - catalog.fly_stamina_drain * delta)
		if stamina <= 0.0:
			_close(State.AIR)
			notice.emit("O vigor do voo acabou. O planador se recolhe.")
	_apply_ceiling()
	if grounded_now and is_flying() and body.velocity.y <= 0.0:
		_land()

func _jump() -> void:
	state = State.AIR
	buffered_jump = 0.0
	coyote = 0.0
	body.velocity.y = catalog.jump_impulse
	state_changed.emit(state)

func _close(next_state: int) -> void:
	state = next_state
	descend = false
	cooldown = catalog.fly_cooldown
	state_changed.emit(state)

func _land() -> void:
	state = State.GROUND
	descend = false
	cooldown = catalog.fly_cooldown
	state_changed.emit(state)
	notice.emit("Pouso concluído. O planador se recompõe.")

func _apply_ceiling() -> void:
	if not is_flying():
		return
	if body.position.y < ceiling_y:
		return
	body.position.y = ceiling_y
	if body.velocity.y > 0.0:
		body.velocity.y = 0.0
	if not ceiling_notice:
		ceiling_notice = true
		notice.emit("O véu impõe um limite de altura. Desça para continuar.")
