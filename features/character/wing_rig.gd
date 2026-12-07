class_name WingRig
extends Node3D

const PRIMARY_FEATHERS: Array[Dictionary] = [
	{"angle": 6.0, "length": 1.42, "width": 0.27, "lift": 0.02},
	{"angle": 14.0, "length": 1.58, "width": 0.31, "lift": 0.035},
	{"angle": 23.0, "length": 1.68, "width": 0.34, "lift": 0.05},
	{"angle": 32.0, "length": 1.62, "width": 0.33, "lift": 0.055},
	{"angle": 41.0, "length": 1.49, "width": 0.30, "lift": 0.045},
	{"angle": 50.0, "length": 1.31, "width": 0.27, "lift": 0.03},
	{"angle": 59.0, "length": 1.10, "width": 0.23, "lift": 0.012}
]
const COVERT_FEATHERS: Array[Dictionary] = [
	{"angle": 9.0, "length": 0.64, "width": 0.17, "lift": 0.03},
	{"angle": 20.0, "length": 0.57, "width": 0.16, "lift": 0.045},
	{"angle": 32.0, "length": 0.51, "width": 0.15, "lift": 0.05},
	{"angle": 44.0, "length": 0.45, "width": 0.14, "lift": 0.04},
	{"angle": 56.0, "length": 0.38, "width": 0.12, "lift": 0.02}
]

var right_wing: Node3D
var left_wing: Node3D
var feather_count: int = 0
var state: int = FlightComponent.State.GROUND
var deploy: float = 0.0
var flap_phase: float = 0.0
var time: float = 0.0

var bone_material: StandardMaterial3D
var ash_material: StandardMaterial3D
var copper_material: StandardMaterial3D

func _ready() -> void:
	position = Vector3(0.0, 1.42, -0.28)
	bone_material = _material(Color("d8c9a8"), 0.78)
	ash_material = _material(Color("a79578"), 0.82)
	copper_material = _material(Color("8d5a33"), 0.5, 0.35, Color("2c170c"))
	right_wing = _build_wing(1.0)
	right_wing.name = "RightWing"
	add_child(right_wing)
	left_wing = _build_wing(-1.0)
	left_wing.name = "LeftWing"
	add_child(left_wing)
	visible = false

func set_state(value: int) -> void:
	var was_flying: bool = _is_flying(state)
	state = value
	if _is_flying(value):
		visible = true
		if not was_flying:
			deploy = 0.28
			flap_phase = 0.0
			time = 0.0

func tick(delta: float, flight_state: int = -1) -> void:
	if flight_state >= 0:
		state = flight_state
	var active: bool = _is_flying(state)
	deploy = move_toward(deploy, 1.0 if active else 0.0, delta * (5.5 if active else 7.5))
	visible = deploy > 0.01
	if not visible:
		return
	time += delta
	var flap_speed: float = 2.4
	var flap_amplitude: float = 0.09
	var sweep: float = 0.0
	if state == FlightComponent.State.TAKEOFF:
		flap_speed = 10.0
		flap_amplitude = 0.5
	elif state == FlightComponent.State.DIVE:
		flap_speed = 1.2
		flap_amplitude = 0.035
		sweep = 0.42
	flap_phase += delta * flap_speed
	var flap: float = sin(flap_phase) * flap_amplitude
	var fold: float = 1.0 - deploy
	var openness: float = smoothstep(0.0, 1.0, deploy)
	var bank: float = flap - fold * 0.75
	right_wing.rotation.y = sweep + fold * 0.85
	left_wing.rotation.y = -(sweep + fold * 0.85)
	right_wing.rotation.z = bank
	left_wing.rotation.z = -bank
	var span: float = lerpf(0.45, 1.0, openness)
	right_wing.scale = Vector3(span, lerpf(0.7, 1.0, openness), span)
	left_wing.scale = Vector3(span, lerpf(0.7, 1.0, openness), span)

func _is_flying(value: int) -> bool:
	return value == FlightComponent.State.TAKEOFF or value == FlightComponent.State.GLIDE or value == FlightComponent.State.DIVE

func _build_wing(side: float) -> Node3D:
	var wing: Node3D = Node3D.new()
	wing.position = Vector3(0.15 * side, 0.0, 0.0)
	var shoulder: MeshInstance3D = MeshInstance3D.new()
	var joint: SphereMesh = SphereMesh.new()
	joint.radius = 0.105
	joint.height = 0.18
	joint.radial_segments = 8
	joint.rings = 4
	shoulder.mesh = joint
	shoulder.material_override = copper_material
	shoulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(shoulder)
	var arm: MeshInstance3D = MeshInstance3D.new()
	var spar: CylinderMesh = CylinderMesh.new()
	spar.top_radius = 0.03
	spar.bottom_radius = 0.055
	spar.height = 0.86
	spar.radial_segments = 6
	spar.rings = 1
	arm.mesh = spar
	arm.material_override = copper_material
	arm.position = Vector3(0.46 * side, 0.025, -0.03)
	arm.rotation.z = -PI * 0.5 * side
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(arm)
	var claw: MeshInstance3D = MeshInstance3D.new()
	var hook: CylinderMesh = CylinderMesh.new()
	hook.top_radius = 0.0
	hook.bottom_radius = 0.045
	hook.height = 0.2
	hook.radial_segments = 5
	hook.rings = 1
	claw.mesh = hook
	claw.material_override = copper_material
	claw.position = Vector3(0.96 * side, 0.025, -0.05)
	claw.rotation.z = -PI * 0.5 * side
	claw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(claw)
	for index: int in PRIMARY_FEATHERS.size():
		var definition: Dictionary = PRIMARY_FEATHERS[index]
		var feather: MeshInstance3D = _feather(float(definition["length"]), float(definition["width"]), bone_material if index % 2 == 0 else ash_material)
		feather.position = Vector3((0.1 + index * 0.035) * side, 0.018 - index * 0.004, -0.015 - index * 0.012)
		var yaw: float = deg_to_rad(float(definition["angle"]))
		feather.rotation.y = yaw if side > 0.0 else PI - yaw
		feather.rotation.z = float(definition["lift"])
		wing.add_child(feather)
		feather_count += 1
	for index: int in COVERT_FEATHERS.size():
		var definition: Dictionary = COVERT_FEATHERS[index]
		var feather: MeshInstance3D = _feather(float(definition["length"]), float(definition["width"]), ash_material if index % 2 == 0 else bone_material)
		feather.position = Vector3((0.08 + index * 0.03) * side, 0.075, -0.02 - index * 0.018)
		var yaw: float = deg_to_rad(float(definition["angle"]))
		feather.rotation.y = yaw if side > 0.0 else PI - yaw
		feather.rotation.z = float(definition["lift"])
		wing.add_child(feather)
		feather_count += 1
	return wing

func _feather(length: float, width: float, material: Material) -> MeshInstance3D:
	var vertices: PackedVector3Array = PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(length * 0.3, 0.0, -width * 0.5),
		Vector3(length, 0.012, 0.0),
		Vector3(length * 0.42, 0.0, width * 0.5)
	])
	var normals: PackedVector3Array = PackedVector3Array([
		Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP
	])
	var indices: PackedInt32Array = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance

func _material(albedo: Color, roughness: float, metallic: float = 0.0, emission: Color = Color.TRANSPARENT) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = albedo
	material.roughness = roughness
	material.metallic = metallic
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission.a > 0.0:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 0.4
	return material
