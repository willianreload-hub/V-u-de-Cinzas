class_name SkillVfx
extends Node3D

## Efeitos próprios equivalentes aos packs Vefects (shockwave, fogo, raio,
## sangue, rastro), sem redistribuir assets de terceiros no repo público.

const RARITY_COLORS: Array[Color] = [Color("cfd8e3"), Color("78afe1"), Color("b291da"), Color("ffd76a")]
const STATUS_COLORS: Dictionary = {"burn": Color("ff7a2a"), "slow": Color("7fd4ff"), "stun": Color("ffe08a"), "shield": Color("9ad7ff")}

var _tweens: Array[Tween] = []

func _material(color: Color, alpha: float = 0.85) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = false
	return mat

func _particles(color: Color, amount: int, velocity: float, lifetime: float = 0.7) -> GPUParticles3D:
	var burst: GPUParticles3D = GPUParticles3D.new()
	burst.amount = amount
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.lifetime = lifetime
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.direction = Vector3(0, 1, 0)
	process.spread = 70.0
	process.initial_velocity_min = velocity * 0.5
	process.initial_velocity_max = velocity
	process.gravity = Vector3(0, -3.5, 0)
	process.scale_min = 0.04
	process.scale_max = 0.1
	process.color = color
	burst.process_material = process
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	var quad_mat: StandardMaterial3D = _material(color)
	quad_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = quad_mat
	burst.draw_pass_1 = quad
	return burst

func _spawn(node: Node3D, at: Vector3, life: float) -> void:
	node.position = at
	add_child(node)
	if node is GPUParticles3D:
		(node as GPUParticles3D).emitting = true
	get_tree().create_timer(life).timeout.connect(node.queue_free)

func shockwave(at: Vector3, radius: float, rarity: int) -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.material_override = _material(RARITY_COLORS[clampi(rarity, 0, 3)], 0.8)
	ring.scale = Vector3(0.4, 0.25, 0.4)
	_spawn(ring, at + Vector3(0, 0.25, 0), 0.65)
	var tween: Tween = create_tween()
	tween.tween_property(ring, "scale", Vector3(radius, 0.25, radius), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tweens.append(tween)
	_spawn(_particles(RARITY_COLORS[clampi(rarity, 0, 3)], 28, 3.2), at + Vector3(0, 0.6, 0), 1.1)

func fire_burst(at: Vector3, rarity: int) -> void:
	_spawn(_particles(Color("ff7a2a"), 42, 3.8, 0.9), at + Vector3(0, 0.8, 0), 1.4)
	_spawn(_particles(RARITY_COLORS[clampi(rarity, 0, 3)], 16, 2.4, 0.6), at + Vector3(0, 1.0, 0), 1.0)

func zap(at: Vector3) -> void:
	var bolt: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.09, 4.2, 0.09)
	bolt.mesh = box
	bolt.material_override = _material(Color("bfe6ff"), 0.95)
	bolt.rotation_degrees = Vector3(6, 0, 9)
	_spawn(bolt, at + Vector3(0, 2.1, 0), 0.22)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("9ad7ff")
	light.light_energy = 2.4
	light.omni_range = 7.0
	_spawn(light, at + Vector3(0, 1.6, 0), 0.25)
	_spawn(_particles(Color("bfe6ff"), 22, 3.0, 0.45), at + Vector3(0, 0.8, 0), 0.8)

func blood(at: Vector3) -> void:
	var splat: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.15, 1.15)
	quad.orientation = PlaneMesh.FACE_Y
	splat.mesh = quad
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.04, 0.05, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splat.material_override = mat
	splat.rotation.y = randf() * TAU
	_spawn(splat, Vector3(at.x, 0.04, at.z), 6.0)
	_spawn(_particles(Color("8a1420"), 14, 2.0, 0.5), at + Vector3(0, 0.9, 0), 0.9)

func heal_glow(at: Vector3) -> void:
	_spawn(_particles(Color("7fe6a8"), 34, 2.2, 1.0), at + Vector3(0, 0.7, 0), 1.5)

func status_aura(actor: Node3D, kind: String) -> void:
	var existing: Node = actor.get_node_or_null("StatusAura")
	if existing != null:
		existing.queue_free()
	if kind.is_empty() or not STATUS_COLORS.has(kind):
		return
	var aura: GPUParticles3D = _particles(STATUS_COLORS[kind], 20, 1.1, 0.8)
	aura.name = "StatusAura"
	aura.one_shot = false
	aura.explosiveness = 0.0
	aura.position = Vector3(0, 0.9, 0)
	actor.add_child(aura)
	aura.emitting = true
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		if is_instance_valid(aura):
			aura.queue_free())

func shield_bubble(actor: Node3D) -> void:
	var bubble: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.95
	sphere.height = 1.9
	bubble.mesh = sphere
	bubble.material_override = _material(Color("9ad7ff"), 0.18)
	bubble.position = Vector3(0, 1.0, 0)
	actor.add_child(bubble)
	get_tree().create_timer(4.0).timeout.connect(bubble.queue_free)
