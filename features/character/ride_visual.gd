class_name RideVisual
extends Node3D

const SPECIES: Dictionary = {
	"mount_0": {"tag": "deer", "coat": Color("b7c7c2"), "body_scale": Vector3(0.82, 0.9, 1.12), "leg_height": 0.92},
	"mount_1": {"tag": "horse", "coat": Color("9b6749"), "body_scale": Vector3(0.95, 1.0, 1.22), "leg_height": 0.82},
	"mount_2": {"tag": "wolf", "coat": Color("69747b"), "body_scale": Vector3(1.08, 0.82, 1.12), "leg_height": 0.66},
	"mount_3": {"tag": "griffin", "coat": Color("b8874e"), "body_scale": Vector3(0.96, 1.0, 1.18), "leg_height": 0.82},
	"mount_4": {"tag": "lion", "coat": Color("b47b39"), "body_scale": Vector3(1.08, 0.93, 1.15), "leg_height": 0.76},
	"mount_5": {"tag": "drake", "coat": Color("6b7970"), "body_scale": Vector3(1.0, 0.88, 1.2), "leg_height": 0.72}
}

var mount_root: Node3D
var mount_material: StandardMaterial3D
var trim_material: StandardMaterial3D
var dark_material: StandardMaterial3D
var detail_material: StandardMaterial3D
var species_id: String = "mount_2"
var feature_tags: Array[String] = []
var leg_pivots: Array[Node3D] = []
var wing_pivots: Array[Node3D] = []
var time: float = 0.0

func _ready() -> void:
	mount_root = Node3D.new()
	mount_root.name = "Mount"
	add_child(mount_root)
	_build_mount(species_id, Color("927c59"))
	mount_root.visible = false
	_refresh_process()

func set_mounted(value: bool, tint: Color = Color("927c59"), contract_id: String = "") -> void:
	if not contract_id.is_empty() and contract_id != species_id:
		_build_mount(contract_id, tint)
	elif trim_material != null:
		trim_material.albedo_color = tint
	mount_root.visible = value
	_refresh_process()

func _refresh_process() -> void:
	set_process(mount_root != null and mount_root.visible)

func _process(delta: float) -> void:
	time += delta
	mount_root.position.y = sin(time * 5.0) * 0.035
	for index: int in leg_pivots.size():
		var phase: float = time * 7.0 + (PI if index % 2 == 0 else 0.0)
		leg_pivots[index].rotation.x = sin(phase) * 0.24
	for index: int in wing_pivots.size():
		var side: float = -1.0 if index == 0 else 1.0
		wing_pivots[index].rotation.z = side * (0.15 + sin(time * 3.5) * 0.09)

func _build_mount(contract_id: String, rarity_tint: Color) -> void:
	if mount_root == null:
		return
	for child: Node in mount_root.get_children():
		child.free()
	species_id = contract_id if SPECIES.has(contract_id) else "mount_2"
	var profile: Dictionary = SPECIES[species_id]
	feature_tags.clear()
	leg_pivots.clear()
	wing_pivots.clear()

	var coat: Color = profile["coat"]
	mount_material = _material(coat)
	trim_material = _material(rarity_tint)
	dark_material = _material(coat.darkened(0.38))
	detail_material = _material(Color("e1c89b"))
	_tag(str(profile["tag"]))

	var body: CapsuleMesh = CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.12
	body.radial_segments = 12
	body.rings = 4
	_part(mount_root, "Body", body, Vector3(0, 1.02, 0), mount_material, Vector3(profile["body_scale"]), Vector3(PI * 0.5, 0, 0))

	var neck: CylinderMesh = CylinderMesh.new()
	neck.top_radius = 0.13
	neck.bottom_radius = 0.22
	neck.height = 0.78
	neck.radial_segments = 10
	_part(mount_root, "Neck", neck, Vector3(0, 1.42, 0.48), mount_material, Vector3(1, 1, 1), Vector3(0.32, 0, 0))
	_add_sphere(mount_root, "Head", Vector3(0, 1.84, 0.78), Vector3(0.23, 0.23, 0.28), mount_material)
	_add_sphere(mount_root, "Muzzle", Vector3(0, 1.75, 1.02), Vector3(0.15, 0.12, 0.2), detail_material)
	for side: float in [-1.0, 1.0]:
		_add_sphere(mount_root, "Eye", Vector3(side * 0.19, 1.86, 0.91), Vector3(0.035, 0.04, 0.035), dark_material)
		var ear: CylinderMesh = CylinderMesh.new()
		ear.top_radius = 0.0
		ear.bottom_radius = 0.09
		ear.height = 0.28
		ear.radial_segments = 7
		_part(mount_root, "Ear", ear, Vector3(side * 0.15, 2.08, 0.67), dark_material, Vector3.ONE, Vector3(0.15, 0, side * -0.2))

	_add_saddle()
	_add_legs(float(profile["leg_height"]))
	_add_tail()
	match str(profile["tag"]):
		"deer":
			_add_antlers()
		"horse":
			_add_mane()
		"wolf":
			_add_wolf_features()
		"griffin":
			_add_wings("griffin")
			_add_beak()
		"lion":
			_add_lion_features()
		"drake":
			_add_wings("drake")
			_add_drake_features()
	_refresh_process()

func _add_saddle() -> void:
	var saddle: BoxMesh = BoxMesh.new()
	saddle.size = Vector3(0.5, 0.1, 0.52)
	_part(mount_root, "Saddle", saddle, Vector3(0, 1.32, -0.02), trim_material)
	var chest: BoxMesh = BoxMesh.new()
	chest.size = Vector3(0.42, 0.1, 0.12)
	_part(mount_root, "ChestStrap", chest, Vector3(0, 1.08, 0.47), trim_material)

func _add_legs(height: float) -> void:
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			var pivot: Node3D = Node3D.new()
			pivot.name = "LegPivot"
			pivot.position = Vector3(side * 0.22, height, front * 0.46)
			mount_root.add_child(pivot)
			leg_pivots.append(pivot)
			var leg: CapsuleMesh = CapsuleMesh.new()
			leg.radius = 0.085
			leg.height = 0.55
			leg.radial_segments = 8
			leg.rings = 3
			_part(pivot, "LowerLeg", leg, Vector3(0, -0.25, 0), mount_material, Vector3.ONE)
			var hoof: CylinderMesh = CylinderMesh.new()
			hoof.top_radius = 0.105
			hoof.bottom_radius = 0.12
			hoof.height = 0.13
			hoof.radial_segments = 7
			_part(pivot, "Hoof", hoof, Vector3(0, -0.54, 0.015), dark_material)

func _add_tail() -> void:
	var tail: CylinderMesh = CylinderMesh.new()
	tail.top_radius = 0.045
	tail.bottom_radius = 0.11
	tail.height = 0.72
	tail.radial_segments = 8
	_part(mount_root, "Tail", tail, Vector3(0, 0.98, -0.72), dark_material, Vector3.ONE, Vector3(-0.9, 0, 0))
	_add_sphere(mount_root, "TailTuft", Vector3(0, 0.62, -0.98), Vector3(0.13, 0.2, 0.14), trim_material)

func _add_mane() -> void:
	for index: int in 4:
		_add_sphere(mount_root, "Mane", Vector3(0, 1.65 - index * 0.12, 0.52 - index * 0.12), Vector3(0.14, 0.13, 0.18), dark_material)
	_tag("mane")

func _add_antlers() -> void:
	for side: float in [-1.0, 1.0]:
		_add_cone("Antler", Vector3(side * 0.13, 2.24, 0.71), 0.28, 0.055, detail_material, Vector3(-0.25, 0, side * -0.25))
		for branch: int in 2:
			_add_cone("AntlerBranch", Vector3(side * (0.2 + branch * 0.04), 2.3 + branch * 0.12, 0.69), 0.22, 0.035, detail_material, Vector3(0.1, 0, side * (0.55 + branch * 0.2)))
	_tag("antlers")

func _add_wolf_features() -> void:
	_add_cone("WolfEar", Vector3(-0.15, 2.05, 0.7), 0.3, 0.095, dark_material, Vector3(0, 0, -0.12))
	_add_cone("WolfEar", Vector3(0.15, 2.05, 0.7), 0.3, 0.095, dark_material, Vector3(0, 0, 0.12))
	_add_sphere(mount_root, "WolfShoulder", Vector3(0, 1.16, 0.4), Vector3(0.32, 0.33, 0.34), mount_material)
	_tag("wolf_ears")

func _add_beak() -> void:
	_add_cone("Beak", Vector3(0, 1.72, 1.08), 0.26, 0.11, trim_material, Vector3(PI * 0.5, 0, 0))
	_tag("beak")

func _add_lion_features() -> void:
	_add_sphere(mount_root, "Mane", Vector3(0, 1.43, 0.42), Vector3(0.42, 0.44, 0.42), dark_material)
	_add_sphere(mount_root, "ManeFace", Vector3(0, 1.78, 0.68), Vector3(0.27, 0.27, 0.28), mount_material)
	_tag("mane")

func _add_drake_features() -> void:
	for side: float in [-1.0, 1.0]:
		_add_cone("Horn", Vector3(side * 0.13, 2.12, 0.69), 0.32, 0.075, detail_material, Vector3(-0.45, 0, side * -0.25))
		for index: int in 4:
			_add_cone("BackSpine", Vector3(0, 1.39, 0.36 - index * 0.2), 0.16, 0.06, detail_material, Vector3(-0.2, 0, 0))
	_tag("horns")
	_tag("spines")

func _add_wings(kind: String) -> void:
	for side: float in [-1.0, 1.0]:
		var pivot: Node3D = Node3D.new()
		pivot.name = "WingPivot"
		pivot.position = Vector3(side * 0.3, 1.48, 0.03)
		mount_root.add_child(pivot)
		wing_pivots.append(pivot)
		var wing: SphereMesh = SphereMesh.new()
		wing.radius = 0.42 if kind == "griffin" else 0.36
		wing.height = 0.16
		wing.radial_segments = 10
		wing.rings = 4
		_part(pivot, "Wing", wing, Vector3(side * 0.3, 0.04, -0.12), trim_material, Vector3(0.68, 0.9, 1.5), Vector3(0, 0, side * 0.35))
		for feather: int in 3:
			_add_sphere(pivot, "Feather", Vector3(side * (0.45 + feather * 0.12), -0.02, -0.28 - feather * 0.1), Vector3(0.09, 0.055, 0.25), detail_material)
	_tag("wings")

func _add_cone(part_name: String, at: Vector3, height: float, radius: float, material: Material, rotation: Vector3) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 7
	return _part(mount_root, part_name, mesh, at, material, Vector3.ONE, rotation)

func _add_sphere(parent: Node3D, part_name: String, at: Vector3, scale: Vector3, material: Material) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _part(parent, part_name, mesh, at, material, scale)

func _part(parent: Node3D, part_name: String, mesh: Mesh, at: Vector3, material: Material, scale: Vector3 = Vector3.ONE, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.scale = scale
	instance.rotation = rotation
	parent.add_child(instance)
	return instance

func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return material

func _tag(value: String) -> void:
	if not feature_tags.has(value):
		feature_tags.append(value)
