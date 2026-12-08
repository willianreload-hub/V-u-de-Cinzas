class_name WorldBuilder
extends Node3D

const PROP_STALL: PackedScene = preload("res://assets/props/quaternius/Stall_Empty.gltf")
const PROP_BARREL: PackedScene = preload("res://assets/props/quaternius/Barrel_Apples.gltf")
const PROP_BENCH: PackedScene = preload("res://assets/props/quaternius/Bench.gltf")
const PROP_CRATE: PackedScene = preload("res://assets/props/quaternius/Crate_Wooden.gltf")
const PROP_LANTERN: PackedScene = preload("res://assets/props/quaternius/Lantern_Wall.gltf")
const PROP_TORCH: PackedScene = preload("res://assets/props/quaternius/Torch_Metal.gltf")
const PROP_WEAPON_STAND: PackedScene = preload("res://assets/props/quaternius/WeaponStand.gltf")
const PROP_BANNER: PackedScene = preload("res://assets/props/quaternius/Banner_1.gltf")
const PROP_CAULDRON: PackedScene = preload("res://assets/props/quaternius/Cauldron.gltf")
const PROP_POTION: PackedScene = preload("res://assets/props/quaternius/Potion_1.gltf")
const PROP_BOTTLE: PackedScene = preload("res://assets/props/quaternius/SmallBottle.gltf")
const PROP_TABLE: PackedScene = preload("res://assets/props/quaternius/Table_Large.gltf")
const PROP_CHAIR: PackedScene = preload("res://assets/props/quaternius/Chair_1.gltf")
const NATURE_LOG: PackedScene = preload("res://assets/environment/avramania/mdvl_nature_log_01.glb")
const NATURE_STUMP: PackedScene = preload("res://assets/environment/avramania/mdvl_nature_stump_01.glb")
const QUAT_TREE_COMMON_1: PackedScene = preload("res://assets/quaternius/stylized_nature/CommonTree_1.gltf")
const QUAT_TREE_COMMON_2: PackedScene = preload("res://assets/quaternius/stylized_nature/CommonTree_2.gltf")
const QUAT_TREE_COMMON_3: PackedScene = preload("res://assets/quaternius/stylized_nature/CommonTree_3.gltf")
const QUAT_TREE_DEAD: PackedScene = preload("res://assets/quaternius/stylized_nature/DeadTree_1.gltf")
const QUAT_TREE_TWISTED: PackedScene = preload("res://assets/quaternius/stylized_nature/TwistedTree_1.gltf")
const QUAT_ROCK_1: PackedScene = preload("res://assets/quaternius/stylized_nature/Rock_Medium_1.gltf")
const QUAT_ROCK_2: PackedScene = preload("res://assets/quaternius/stylized_nature/Rock_Medium_2.gltf")
const QUAT_BUSH: PackedScene = preload("res://assets/quaternius/stylized_nature/Bush_Common.gltf")
const QUAT_BUSH_FLOWERS: PackedScene = preload("res://assets/quaternius/stylized_nature/Bush_Common_Flowers.gltf")
const QUAT_FERN: PackedScene = preload("res://assets/quaternius/stylized_nature/Fern_1.gltf")
const QUAT_GRASS: PackedScene = preload("res://assets/quaternius/stylized_nature/Grass_Common_Tall.gltf")
const QUAT_FLOWERS: PackedScene = preload("res://assets/quaternius/stylized_nature/Flower_3_Group.gltf")
const QUAT_MUSHROOMS: PackedScene = preload("res://assets/quaternius/stylized_nature/Mushroom_Common.gltf")
const GRAVE_OBELISK: PackedScene = preload("res://assets/environment/polyy/grave_03_tapering_obelisk.glb")
const GRAVE_QUATREFOIL: PackedScene = preload("res://assets/environment/polyy/grave_05_gothic_arch_quatrefoil.glb")
const GRAVE_TOPPLED: PackedScene = preload("res://assets/environment/polyy/grave_25_toppled_broken_stone.glb")
const PROP_HAY: PackedScene = preload("res://assets/environment/literock/Hay_Bale.glb")
const PROP_GRAIN_SACKS: PackedScene = preload("res://assets/environment/literock/Grain_Sacks.glb")
const VILLAGER_SCENE: PackedScene = preload("res://addons/village_npc_kit_lite/villager_lite.tscn")
const VILLAGER_MODEL: PackedScene = preload("res://assets/characters/villager/villager_m1.gltf")
const DUNGEON_CHEST: PackedScene = preload("res://assets/environment/kaykit_dungeon/chest.gltf")
const DUNGEON_CHEST_GOLD: PackedScene = preload("res://assets/environment/kaykit_dungeon/chest_gold.gltf")
const DUNGEON_CRATES: PackedScene = preload("res://assets/environment/kaykit_dungeon/crates_stacked.gltf")
const DUNGEON_BARREL: PackedScene = preload("res://assets/environment/kaykit_dungeon/barrel_large.gltf")
const DUNGEON_BARREL_STACK: PackedScene = preload("res://assets/environment/kaykit_dungeon/barrel_small_stack.gltf")
const DUNGEON_TORCH: PackedScene = preload("res://assets/environment/kaykit_dungeon/torch_mounted.gltf")
const DUNGEON_RUBBLE_LARGE: PackedScene = preload("res://assets/environment/kaykit_dungeon/rubble_large.gltf")
const DUNGEON_RUBBLE_HALF: PackedScene = preload("res://assets/environment/kaykit_dungeon/rubble_half.gltf")
const TOOL_ANVIL: PackedScene = preload("res://assets/environment/kaykit_tools/anvil.gltf")
const TOOL_GRINDSTONE: PackedScene = preload("res://assets/environment/kaykit_tools/grindstone.gltf")
const TOOL_HAMMER: PackedScene = preload("res://assets/environment/kaykit_tools/hammer.gltf")
const TOOL_LANTERN: PackedScene = preload("res://assets/environment/kaykit_tools/lantern.gltf")
const TOOL_ROPE: PackedScene = preload("res://assets/environment/kaykit_tools/rope_bundle_A.gltf")
const TOOL_PICKAXE: PackedScene = preload("res://assets/environment/kaykit_tools/pickaxe.gltf")
const GOODS_PALLET: PackedScene = preload("res://assets/environment/kaykit_resources/Pallet_Wood.gltf")
const GOODS_LOGS: PackedScene = preload("res://assets/environment/kaykit_resources/Wood_Log_Stack.gltf")
const GOODS_PLANKS: PackedScene = preload("res://assets/environment/kaykit_resources/Wood_Planks_Stack_Medium.gltf")
const GOODS_IRON: PackedScene = preload("res://assets/environment/kaykit_resources/Iron_Bars_Stack_Medium.gltf")
const GOODS_COPPER: PackedScene = preload("res://assets/environment/kaykit_resources/Copper_Bars_Stack_Small.gltf")
const GOODS_SILVER: PackedScene = preload("res://assets/environment/kaykit_resources/Silver_Bars_Stack_Small.gltf")
const GOODS_GOLD: PackedScene = preload("res://assets/environment/kaykit_resources/Gold_Bars_Stack_Small.gltf")
const GOODS_BRICKS: PackedScene = preload("res://assets/environment/kaykit_resources/Stone_Bricks_Stack_Medium.gltf")
const GOODS_TEXTILES: PackedScene = preload("res://assets/environment/kaykit_resources/Textiles_Stack_Small.gltf")
const VILLAGE_WALL: PackedScene = preload("res://assets/quaternius/medieval_village/Wall_Plaster_Straight.gltf")
const VILLAGE_WALL_DOOR: PackedScene = preload("res://assets/quaternius/medieval_village/Wall_Plaster_Door_Flat.gltf")
const VILLAGE_WALL_WINDOW: PackedScene = preload("res://assets/quaternius/medieval_village/Wall_Plaster_Window_Wide_Flat.gltf")
const VILLAGE_ROOF: PackedScene = preload("res://assets/quaternius/medieval_village/Roof_RoundTiles_6x8.gltf")
const VILLAGE_SCALE: float = 1.25
const GRAVE_POINTS: Array[Vector3] = [
	Vector3(10.6, 0, -72.5), Vector3(12.1, 0, -75.2), Vector3(10.9, 0, -78.1),
	Vector3(12.3, 0, -81.0), Vector3(10.4, 0, -84.0), Vector3(12.0, 0, -86.9),
	Vector3(-10.6, 0, -73.4), Vector3(-12.2, 0, -76.2), Vector3(-10.8, 0, -79.0),
	Vector3(-12.3, 0, -82.1), Vector3(-10.5, 0, -85.0), Vector3(-11.9, 0, -87.7),
]
const VILLAGER_POINTS: Array[Vector3] = [Vector3(4.8, 0, 19.5), Vector3(-5.2, 0, 18.5), Vector3(0.8, 0, 8.0)]
const VILLAGER_SEEDS: Array[int] = [21, 34, 55]

var materials: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var plaza: Node3D
var window_glass: StandardMaterial3D
var navigation_region: NavigationRegion3D
var navigation_ready: bool = false
var navigation_bake_ms: float = 0.0
var navigation_bake_count: int = 0

func build() -> void:
	rng.seed = 8142
	var environment: WorldEnvironment = WorldEnvironment.new()
	var settings: Environment = Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("293e49")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("a5c2cb")
	settings.ambient_light_energy = 0.65
	# Metais precisam de reflexos ambientais mesmo com fundo de cor sólida.
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("687d8b")
	sky_material.sky_horizon_color = Color("b4c5c5")
	sky_material.ground_bottom_color = Color("344137")
	sky_material.ground_horizon_color = Color("9da89d")
	settings.sky = Sky.new()
	settings.sky.sky_material = sky_material
	settings.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var game_settings: GameSettings = GameSettings.new()
	game_settings.load_settings()
	settings.fog_enabled = game_settings.fog_enabled()
	settings.fog_light_color = Color("3c5260")
	settings.fog_density = 0.006
	environment.environment = settings
	add_child(environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("ffe2b4")
	sun.light_energy = 1.35
	sun.shadow_enabled = game_settings.shadows_enabled()
	add_child(sun)
	# Tops sit 5 mm above the collision plane so feet rest on the paving without z-fighting.
	_box(Vector3(0, -0.25, -25), Vector3(120, 0.5, 160), "425449", true)
	_box(Vector3(0, -0.035, -12), Vector3(5, 0.08, 62), "646962")
	_box(Vector3(0, -0.035, -60), Vector3(5, 0.08, 36), "5f6459")
	for i: int in 42:
		var z: float = -32.0 + i * 1.4
		for x: float in [-1.6, 0.0, 1.6]:
			_box(Vector3(x + rng.randf_range(-0.15, 0.15), -0.035, z), Vector3(1.4, 0.08, 1.1), "777c70")
	_village_house(Vector3(-10.2, 0, 8.5), 0.0, "HouseWestOne")
	_village_house(Vector3(-10.2, 0, 15.0), 0.0, "HouseWestTwo")
	_village_house(Vector3(10.2, 0, 9.0), PI, "HouseEast")
	_box(Vector3(0, -0.055, 26), Vector3(10, 0.06, 7), "555d57")
	_box(Vector3(0, -0.03, 23.35), Vector3(2.2, 0.14, 0.7), "6f746e")
	_village_house(Vector3(0, 0, 25.5), PI * 0.5, "HouseNorth")
	for x: float in [-8, 8]:
		for z: float in [-13, -21, -29]:
			_pillar(Vector3(x, 0, z))
		_box(Vector3(x, 0.7, -25), Vector3(1.7, 1.4, 6), "6c7571", true)
	_box(Vector3(0, -0.145, -32), Vector3(19, 0.3, 12), "5b6260")
	for i: int in 90:
		var x: float = rng.randf_range(-42, 42)
		var z: float = rng.randf_range(-45, 34)
		if absf(x) < 13.0:
			continue
		_tree(Vector3(x, 0, z), rng.randf_range(0.8, 1.4))
	for i: int in 40:
		var point: Vector3 = Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-40, 28))
		if absf(point.x) < 11:
			continue
		_rock(point)
	for point: Vector3 in [Vector3(-3, 0, 3), Vector3(3, 0, 3), Vector3(-3, 0, -10), Vector3(3, 0, -10), Vector3(-4, 0, -30), Vector3(4, 0, -30)]:
		_torch(point)
	_label("POUSO DA BRUMA", Vector3(-1, 4.4, 7), Color("dec49f"))
	_label("RUÍNAS DO JURAMENTO", Vector3(0, 4.4, -24), Color("c2c7c4"))
	_build_plaza()
	_build_vale()
	_build_coast()
	_build_ground_cover()
	_build_graveyard()
	_build_crypt_props()
	_build_farm()
	_build_forge()
	_build_market_goods()
	_build_villagers()
	_build_region_details()
	_build_navigation()
	var shrine: MeshInstance3D = MeshInstance3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 1.2
	ring.outer_radius = 1.38
	shrine.mesh = ring
	shrine.material_override = _material("ac875e")
	shrine.rotation_degrees.x = 90
	shrine.position = Vector3(-4.5, 2, 6)
	add_child(shrine)

func _build_plaza() -> void:
	plaza = Node3D.new()
	plaza.name = "Plaza"
	plaza.add_to_group("ashvale_plaza")
	add_child(plaza)
	_box(Vector3(0, -0.055, 10), Vector3(27, 0.06, 24), "555d57")
	for x: float in [-13.2, 13.2]:
		_box(Vector3(x, -0.02, 10), Vector3(0.5, 0.1, 24), "6e756d")
	for z: float in [-1.8, 21.8]:
		_box(Vector3(0, -0.02, z), Vector3(27, 0.1, 0.5), "6e756d")
	_cylinder(Vector3(0, 0.002, 16), 2.5, 2.5, 0.052, "676f67")
	_fountain(Vector3(0, 0, 16))
	_build_stall(PROP_STALL, Vector3(8.6, 0, 3.0), 2.25, "PlazaStallSkills")
	_build_stall(PROP_STALL, Vector3(10.0, 0, 15.0), 1.67, "PlazaStallPotions")
	_build_stall(PROP_STALL, Vector3(-10.0, 0, 3.0), -2.18, "PlazaStallBuffs")
	_prop(PROP_TABLE, Vector3(7.7, 0, 3.8), 2.25, "PlazaTableSkills")
	_prop(PROP_TABLE, Vector3(8.8, 0, 15.1), 1.67, "PlazaTablePotions")
	_prop(PROP_TABLE, Vector3(-9.0, 0, 3.7), -2.18, "PlazaTableBuffs")
	_prop(PROP_WEAPON_STAND, Vector3(7.75, 0.81, 3.85), 2.25, "PlazaWeaponStand")
	_prop(PROP_POTION, Vector3(8.68, 0.82, 15.32), 0.4, "PlazaPotionA")
	_prop(PROP_POTION, Vector3(8.96, 0.82, 14.92), 1.2, "PlazaPotionB")
	_prop(PROP_BOTTLE, Vector3(8.55, 0.82, 14.85), 0.2, "PlazaBottleA")
	_prop(PROP_CAULDRON, Vector3(-8.2, 0, 2.6), 0.0, "PlazaCauldron")
	_prop(PROP_BANNER, Vector3(-6.5, 2.5, 16.0), 0.0, "PlazaBanner")
	_prop(PROP_BENCH, Vector3(-3.8, 0, 21.0), 0.0, "PlazaBenchWest")
	_prop(PROP_BENCH, Vector3(3.8, 0, 21.0), 0.0, "PlazaBenchEast")
	_prop(PROP_CHAIR, Vector3(-10.2, 0, 4.9), -2.18, "PlazaChairBuffs")
	_prop(PROP_CRATE, Vector3(10.5, 0, 1.6), 0.3, "PlazaCrateA")
	_prop(PROP_CRATE, Vector3(11.1, 0, 2.4), -0.4, "PlazaCrateB")
	_prop(PROP_BARREL, Vector3(10.9, 0, 16.6), 0.0, "PlazaBarrelA")
	_prop(PROP_BARREL, Vector3(-11.5, 0, 4.8), 0.0, "PlazaBarrelB")
	_prop(PROP_LANTERN, Vector3(-8.65, 2.1, 8.5), -PI * 0.5, "PlazaLanternWest")
	_prop(PROP_LANTERN, Vector3(8.65, 2.1, 9.0), PI * 0.5, "PlazaLanternEast")
	_market_light(Vector3(6.7, 0, 2.2))
	_market_light(Vector3(8.3, 0, 17.0))
	_market_light(Vector3(-11.3, 0, 2.0))
	_label("PRAÇA DE ASHVAL", Vector3(0, 5.0, 20.5), Color("dec49f"))
	_label("HABILIDADES", Vector3(7.4, 3.4, 3.0), Color("c9a477"), 24)
	_label("POÇÕES E ELIXIRES", Vector3(8.8, 3.4, 14.3), Color("8fb6a7"), 24)
	_label("BÊNÇÃOS", Vector3(-9.4, 3.4, 2.6), Color("b7a3c9"), 24)

func _fountain(point: Vector3) -> void:
	_cylinder(point + Vector3(0, 0.3, 0), 2.0, 2.2, 0.6, "6e7770")
	_cylinder(point + Vector3(0, 0.64, 0), 1.55, 1.75, 0.2, "58615c")
	var water: MeshInstance3D = _cylinder(point + Vector3(0, 0.69, 0), 1.4, 1.4, 0.04, "4f7f8a")
	var water_material: StandardMaterial3D = _material("4f7f8a").duplicate()
	water_material.emission_enabled = true
	water_material.emission = Color("6aa6b2")
	water_material.emission_energy_multiplier = 0.6
	water.material_override = water_material
	_cylinder(point + Vector3(0, 1.55, 0), 0.22, 0.36, 1.8, "7d8580")
	_cylinder(point + Vector3(0, 2.48, 0), 0.85, 1.05, 0.2, "6e7770")
	_cylinder(point + Vector3(0, 2.61, 0), 0.72, 0.72, 0.04, "5d929e")
	_cylinder_collider(point + Vector3(0, 0.5, 0), 2.1, 1.0)

func _build_stall(prop: PackedScene, point: Vector3, yaw: float, node_name: String) -> void:
	_prop(prop, point, yaw, node_name)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name + "Body"
	body.position = point + Vector3(0, 1.2, 0)
	body.rotation.y = yaw
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.85, 2.4, 1.0)
	shape.shape = box
	body.add_child(shape)
	plaza.add_child(body)

func _prop(prop: PackedScene, point: Vector3, yaw: float, node_name: String) -> Node3D:
	var node: Node3D = prop.instantiate()
	node.name = node_name
	node.position = point
	node.rotation.y = yaw
	plaza.add_child(node)
	return node

func _market_light(point: Vector3) -> void:
	_cylinder(point + Vector3(0, 1.0, 0), 0.1, 0.15, 2.0, "4e453b")
	_prop(PROP_TORCH, point + Vector3(0, 2.0, 0), 0.0, "PlazaTorch")
	var light: OmniLight3D = OmniLight3D.new()
	light.position = point + Vector3(0, 2.35, 0)
	light.light_color = Color("ffd08b")
	light.light_energy = 1.5
	light.omni_range = 6.5
	add_child(light)

func _cylinder_collider(point: Vector3, radius: float, height: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = point
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	body.add_child(shape)
	add_child(body)

func _build_vale() -> void:
	for point: Vector3 in [Vector3(-4, 0, -46), Vector3(4, 0, -56), Vector3(-4, 0, -66)]:
		_torch(point)
	for i: int in 26:
		var x: float = rng.randf_range(-34, 34)
		var z: float = rng.randf_range(-68, -40)
		if absf(x) < 8.0:
			continue
		_tree(Vector3(x, 0, z), rng.randf_range(0.9, 1.5))
	for i: int in 18:
		var point: Vector3 = Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-70, -42))
		if absf(point.x) < 7.0:
			continue
		_rock(point)
	_box(Vector3(0, -0.145, -80), Vector3(26, 0.3, 22), "4d5452")
	for x: float in [-13.0, 13.0]:
		_box(Vector3(x, 2, -80), Vector3(1.2, 4, 22), "5b6360", true)
	_box(Vector3(0, 2, -91), Vector3(26, 4, 1.2), "5b6360", true)
	for x: float in [-7.5, 7.5]:
		_box(Vector3(x, 2, -69), Vector3(11, 4, 1.2), "5b6360", true)
	_box(Vector3(0, 3.4, -69), Vector3(4, 1.2, 1.2), "5b6360", true)
	for x: float in [-8.0, 8.0]:
		for z: float in [-74.0, -80.0, -86.0]:
			_pillar(Vector3(x, 0, z))
	_torch(Vector3(-9, 0, -73))
	_torch(Vector3(9, 0, -73))
	_torch(Vector3(-9, 0, -87))
	_torch(Vector3(9, 0, -87))
	_box(Vector3(0, 0.25, -87.5), Vector3(3.2, 0.5, 2.2), "6c706c", true)
	_cylinder(Vector3(0, 1.1, -87.5), 0.35, 0.5, 1.3, "8d7a5c")
	var altar: MeshInstance3D = MeshInstance3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.6
	ring.outer_radius = 0.74
	altar.mesh = ring
	altar.material_override = _material("b98d5e")
	altar.rotation_degrees.x = 90
	altar.position = Vector3(0, 1.9, -87.5)
	add_child(altar)
	_label("VALE DAS CINZAS", Vector3(0, 4.4, -53), Color("cdbf9e"))
	_label("CRIPTA DO VALE", Vector3(0, 4.6, -76), Color("b9a68a"))
	_label("ARENA DAS CINZAS", Vector3(0, 4.6, -84), Color("d3a76d"))

func _build_coast() -> void:
	_box(Vector3(0, -0.25, -135), Vector3(90, 0.5, 60), "3d4a4c", true)
	_box(Vector3(0, -0.035, -121), Vector3(5, 0.08, 90), "5a625c")
	for i: int in 44:
		var x: float = rng.randf_range(-38, 38)
		var z: float = rng.randf_range(-160, -104)
		if absf(x) < 7.5:
			continue
		_tree(Vector3(x, 0, z), rng.randf_range(0.7, 1.3))
	for i: int in 34:
		var point: Vector3 = Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-162, -104))
		if absf(point.x) < 6.0:
			continue
		_rock(point)
	for point: Vector3 in [Vector3(-4, 0, -104), Vector3(4, 0, -116), Vector3(-4, 0, -128), Vector3(4, 0, -140)]:
		_torch(point)
	_box(Vector3(0, -0.145, -148), Vector3(20, 0.3, 14), "4b5554")
	for x: float in [-10.0, 10.0]:
		_box(Vector3(x, 2, -148), Vector3(1.2, 4, 14), "56605d", true)
	_box(Vector3(0, 2, -156), Vector3(20, 4, 1.2), "56605d", true)
	for x: float in [-7.5, 7.5]:
		for z: float in [-143.0, -149.0, -154.0]:
			_pillar(Vector3(x, 0, z))
	_cylinder(Vector3(0, 6.5, -153), 4.2, 5.4, 13.0, "4a5554")
	_cylinder(Vector3(0, 13.6, -153), 1.4, 4.4, 2.2, "3b4747")
	for point: Vector3 in [Vector3(-9, 0, -143), Vector3(9, 0, -143), Vector3(-9, 0, -153), Vector3(9, 0, -153)]:
		_torch(point)
	_box(Vector3(0, 0.25, -145.5), Vector3(3.2, 0.5, 2.2), "6c706c", true)
	var beacon: MeshInstance3D = MeshInstance3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.8
	ring.outer_radius = 0.96
	beacon.mesh = ring
	beacon.material_override = _material("7fb6bd")
	beacon.rotation_degrees.x = 90
	beacon.position = Vector3(0, 1.9, -145.5)
	add_child(beacon)
	_label("COSTA DOS ECOS", Vector3(0, 4.4, -112), Color("b7cfd1"))
	_label("FAROL SUBMERSO", Vector3(0, 4.6, -139), Color("9fb7b9"))

func _material(hex: String) -> StandardMaterial3D:
	if not materials.has(hex):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(hex)
		material.roughness = 0.85
		materials[hex] = material
	return materials[hex]

func _box(point: Vector3, size: Vector3, color: String, collision: bool = false) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = _material(color)
	mesh.position = point
	add_child(mesh)
	if collision:
		var body: StaticBody3D = StaticBody3D.new()
		body.collision_layer = 1
		var collider: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = size
		collider.shape = box
		body.add_child(collider)
		mesh.add_child(body)
	return mesh

func _cylinder(point: Vector3, top: float, bottom: float, height: float, color: String) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 7
	mesh.mesh = cylinder
	mesh.position = point
	mesh.material_override = _material(color)
	add_child(mesh)
	return mesh

func _village_house(point: Vector3, yaw: float, node_name: String) -> void:
	var house: Node3D = Node3D.new()
	house.name = node_name
	house.position = point
	house.rotation.y = yaw
	house.scale = Vector3.ONE * VILLAGE_SCALE
	house.add_to_group("environment_houses")
	add_child(house)
	var architecture: Node3D = Node3D.new()
	architecture.position.y = -1.37
	house.add_child(architecture)
	_village_module(architecture, VILLAGE_WALL_DOOR, Vector3(1.0, 1.5, 0.0), PI * 0.5)
	_village_module(architecture, VILLAGE_WALL, Vector3(-1.0, 1.5, 0.0), -PI * 0.5)
	for z: float in [-2.0, 2.0]:
		_village_module(architecture, VILLAGE_WALL_WINDOW, Vector3(0.0, 1.5, z), 0.0)
		_window_pane(architecture, Vector3(0.0, 1.78, z))
	_village_module(architecture, VILLAGE_ROOF, Vector3(0.0, 2.2, 0.0), 0.0, Vector3(0.25, 0.32, 0.42))
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.2, 3.0, 4.4)
	shape.shape = box
	shape.position = Vector3(0.0, 1.5, 0.0)
	body.add_child(shape)
	house.add_child(body)

func _village_module(parent: Node3D, scene: PackedScene, point: Vector3, yaw: float, module_scale: Vector3 = Vector3.ONE) -> Node3D:
	var module: Node3D = scene.instantiate()
	module.position = point
	module.rotation.y = yaw
	module.scale = module_scale
	parent.add_child(module)
	return module

func _window_pane(parent: Node3D, point: Vector3) -> void:
	if window_glass == null:
		window_glass = StandardMaterial3D.new()
		var tint: Color = Color("a8b4c6")
		tint.a = 0.62
		window_glass.albedo_color = tint
		window_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		window_glass.roughness = 0.22
	var pane: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.08, 0.82, 0.035)
	pane.mesh = mesh
	pane.material_override = window_glass
	pane.position = point
	parent.add_child(pane)

func _pillar(point: Vector3) -> void:
	_box(point + Vector3(0, 0.2, 0), Vector3(2.1, 0.4, 2.1), "89918a")
	_cylinder(point + Vector3(0, 2.5, 0), 0.65, 0.8, rng.randf_range(3.8, 5.5), "7a8480")
	_box(point + Vector3(0, 4.4, 0), Vector3(1.8, 0.5, 1.8), "89918a")

func _tree(point: Vector3, size: float) -> void:
	var species: Array[PackedScene] = [QUAT_TREE_COMMON_1, QUAT_TREE_COMMON_2, QUAT_TREE_COMMON_3, QUAT_TREE_DEAD, QUAT_TREE_TWISTED]
	var pick: int = int(absf(point.x * 7.3 + point.z * 3.1)) % species.size()
	var tree: Node3D = species[pick].instantiate()
	tree.position = point
	tree.rotation.y = fposmod(point.x * 2.4 + point.z * 1.7, TAU)
	var s: float = size * (0.34 if pick == 4 else 0.78)
	tree.scale = Vector3(s, s * (0.94 + absf(fposmod(point.z, 1.3)) * 0.09), s)
	tree.position.y += 0.28 * s
	tree.add_to_group("environment_trees")
	add_child(tree)

func _rock(point: Vector3) -> void:
	var species: Array[PackedScene] = [QUAT_ROCK_1, QUAT_ROCK_2]
	var pick: int = int(absf(point.x * 5.1 + point.z * 9.7)) % species.size()
	var rock: Node3D = species[pick].instantiate()
	rock.position = point
	rock.rotation.y = fposmod(point.x * 1.9 + point.z * 2.6, TAU)
	var s: float = 0.62 + absf(fposmod(point.x * 0.7 + point.z * 0.4, 1.0)) * 0.42
	rock.scale = Vector3(s, s * 0.9, s)
	rock.position.y += 0.2 * s
	rock.add_to_group("environment_rocks")
	add_child(rock)

func _build_ground_cover() -> void:
	var cover_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	cover_rng.seed = 991
	for i: int in 104:
		var x: float = cover_rng.randf_range(-44, 44)
		var z: float = cover_rng.randf_range(-100, 30)
		if absf(x) < 6.6 or (absf(x) < 14.6 and z > -3.0 and z < 22.5):
			continue
		_cover(Vector3(x, 0, z), cover_rng)
	for i: int in 34:
		var x: float = cover_rng.randf_range(-9.4, 9.4)
		var z: float = cover_rng.randf_range(-66, -92)
		if absf(x) < 3.2:
			continue
		_cover(Vector3(x, 0, z), cover_rng)
	for i: int in 42:
		var x: float = cover_rng.randf_range(-38, 38)
		var z: float = cover_rng.randf_range(-162, -104)
		if absf(x) < 5.5:
			continue
		_cover(Vector3(x, 0, z), cover_rng)

func _cover(point: Vector3, cover_rng: RandomNumberGenerator) -> void:
	var kinds: Array[PackedScene] = [QUAT_GRASS, QUAT_GRASS, QUAT_FERN, QUAT_FLOWERS, QUAT_BUSH, QUAT_BUSH_FLOWERS, QUAT_MUSHROOMS, NATURE_LOG, NATURE_STUMP]
	var pick: int = cover_rng.randi() % kinds.size()
	var plant: Node3D = kinds[pick].instantiate()
	plant.position = point + Vector3.UP * (0.04 if pick < 7 else 0.0)
	plant.rotation.y = cover_rng.randf() * TAU
	var s: float = cover_rng.randf_range(0.5, 0.85) if pick < 7 else cover_rng.randf_range(0.9, 1.2)
	plant.scale = Vector3(s, s * cover_rng.randf_range(0.9, 1.15), s)
	plant.add_to_group("environment_cover")
	add_child(plant)

func _build_graveyard() -> void:
	var graves: Array[PackedScene] = [GRAVE_OBELISK, GRAVE_QUATREFOIL, GRAVE_TOPPLED]
	for i: int in GRAVE_POINTS.size():
		var grave: Node3D = graves[i % graves.size()].instantiate()
		grave.name = "GraveAddress%d" % (i + 1)
		var s: float = 1.7 + float(i % 3) * 0.16
		grave.scale = Vector3(s, s, s)
		grave.rotation.y = fposmod(float(i) * 1.71, TAU)
		grave.position = GRAVE_POINTS[i]
		var mesh: MeshInstance3D = _first_mesh(grave)
		if mesh != null:
			grave.position.y = 0.005 - mesh.get_aabb().position.y * s
		grave.add_to_group("environment_graves")
		add_child(grave)

func _build_farm() -> void:
	var farm: Node3D = Node3D.new()
	farm.name = "EastFarm"
	farm.add_to_group("environment_farm")
	add_child(farm)
	_lod_prop(PROP_HAY, Vector3(14.6, 0, 4.8), 0.35, "FarmHayA", farm)
	_lod_prop(PROP_HAY, Vector3(16.0, 0, 5.7), -0.2, "FarmHayB", farm)
	_lod_prop(PROP_HAY, Vector3(14.9, 0, 8.8), 1.1, "FarmHayC", farm)
	_lod_prop(PROP_GRAIN_SACKS, Vector3(16.1, 0, 8.3), 0.6, "FarmSacksA", farm)
	_lod_prop(PROP_GRAIN_SACKS, Vector3(14.2, 0, 10.1), -0.9, "FarmSacksB", farm)

func _lod_prop(prop: PackedScene, point: Vector3, yaw: float, node_name: String, parent: Node3D) -> void:
	var node: Node3D = prop.instantiate()
	node.name = node_name
	node.position = point
	node.rotation.y = yaw
	for child: Node in node.get_children():
		if child is MeshInstance3D and ("_LOD1" in String(child.name) or "_LOD2" in String(child.name)):
			(child as MeshInstance3D).visible = false
	parent.add_child(node)

func _build_crypt_props() -> void:
	var crypt: Node3D = Node3D.new()
	crypt.name = "CryptProps"
	add_child(crypt)
	_grounded_prop(DUNGEON_CHEST, Vector3(3.2, 0, -85.4), 0.35, "CryptChest", crypt, "environment_crypt")
	_grounded_prop(DUNGEON_CHEST_GOLD, Vector3(-3.0, 0, -86.2), -0.4, "CryptGold", crypt, "environment_crypt")
	_grounded_prop(DUNGEON_CRATES, Vector3(5.8, 0, -70.4), 0.2, "CryptCrates", crypt, "environment_crypt")
	_grounded_prop(DUNGEON_BARREL, Vector3(-6.0, 0, -70.6), 0.0, "CryptBarrel", crypt, "environment_crypt")
	_grounded_prop(DUNGEON_BARREL_STACK, Vector3(6.2, 0, -75.2), 0.9, "CryptBarrelStack", crypt, "environment_crypt")
	_grounded_prop(DUNGEON_RUBBLE_LARGE, Vector3(7.0, 0, -83.2), 0.7, "CryptRubbleLarge", crypt, "environment_crypt")
	_grounded_prop(DUNGEON_RUBBLE_HALF, Vector3(-7.2, 0, -82.6), -0.4, "CryptRubbleHalf", crypt, "environment_crypt")
	var torches: Array[Array] = [
		[Vector3(-12.85, 1.9, -76.0), PI * 0.5, 0.45],
		[Vector3(12.85, 1.9, -84.0), -PI * 0.5, -0.45],
	]
	for i: int in torches.size():
		var torch: Node3D = DUNGEON_TORCH.instantiate()
		torch.name = "CryptTorch%d" % (i + 1)
		torch.position = torches[i][0]
		torch.rotation.y = torches[i][1]
		torch.add_to_group("environment_crypt_wall")
		crypt.add_child(torch)
		var light: OmniLight3D = OmniLight3D.new()
		light.position = torch.position + Vector3(torches[i][2], 0.35, 0)
		light.light_color = Color("ffd08b")
		light.light_energy = 1.7
		light.omni_range = 6.5
		crypt.add_child(light)

func _build_forge() -> void:
	var forge: Node3D = Node3D.new()
	forge.name = "ForgeProps"
	add_child(forge)
	_grounded_prop(TOOL_ANVIL, Vector3(5.9, 0, 1.1), 0.6, "ForgeAnvil", forge, "environment_forge")
	_grounded_prop(TOOL_GRINDSTONE, Vector3(6.6, 0, 2.3), -0.4, "ForgeGrindstone", forge, "environment_forge")
	_grounded_prop(TOOL_HAMMER, Vector3(6.45, 0, 0.9), 1.1, "ForgeHammer", forge, "environment_forge")
	_grounded_prop(TOOL_ROPE, Vector3(5.5, 0, 2.9), 0.3, "ForgeRope", forge, "environment_forge")
	_grounded_prop(TOOL_PICKAXE, Vector3(5.7, 0, 0.3), -0.8, "ForgePickaxe", forge, "environment_forge")
	_grounded_prop(TOOL_LANTERN, Vector3(7.0, 0, 1.6), 0.0, "ForgeLantern", forge, "environment_forge")

func _build_market_goods() -> void:
	var goods: Node3D = Node3D.new()
	goods.name = "MarketGoods"
	add_child(goods)
	_grounded_prop(GOODS_PALLET, Vector3(12.4, 0, 16.2), 0.0, "MarketPallet", goods, "environment_market")
	_grounded_prop(GOODS_LOGS, Vector3(12.2, 0, 17.6), 0.4, "MarketLogs", goods, "environment_market")
	_grounded_prop(GOODS_PLANKS, Vector3(11.3, 0, 18.5), -0.3, "MarketPlanks", goods, "environment_market")
	_grounded_prop(GOODS_BRICKS, Vector3(12.4, 0, 19.0), 0.2, "MarketBricks", goods, "environment_market")
	_grounded_prop(GOODS_IRON, Vector3(11.3, 0, 20.0), 0.8, "MarketIron", goods, "environment_market")
	_grounded_prop(GOODS_COPPER, Vector3(12.4, 0, 20.4), -0.5, "MarketCopper", goods, "environment_market")
	_grounded_prop(GOODS_SILVER, Vector3(10.8, 0, 19.4), 0.6, "MarketSilver", goods, "environment_market")
	_grounded_prop(GOODS_GOLD, Vector3(11.6, 0, 21.0), -0.2, "MarketGold", goods, "environment_market")
	_grounded_prop(GOODS_TEXTILES, Vector3(10.9, 0, 20.7), 0.1, "MarketTextiles", goods, "environment_market")

func _grounded_prop(prop: PackedScene, point: Vector3, yaw: float, node_name: String, parent: Node3D, group: String, size: float = 1.0) -> Node3D:
	var node: Node3D = prop.instantiate()
	node.name = node_name
	node.position = point
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	parent.add_child(node)
	var low: float = INF
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		var relative: Transform3D = node.global_transform.affine_inverse() * mesh.global_transform
		low = minf(low, (relative * mesh.mesh.get_aabb()).position.y)
	if low < INF:
		node.position.y = 0.005 - low
	node.add_to_group(group)
	return node

func _build_villagers() -> void:
	for i: int in VILLAGER_POINTS.size():
		var villager: VillagerLite = VILLAGER_SCENE.instantiate()
		villager.name = "AmbientVillager%d" % (i + 1)
		villager.character_scene = VILLAGER_MODEL
		villager.wander_radius = 3.0
		villager.random_seed = VILLAGER_SEEDS[i]
		villager.hair_color = [Color("3b2a1c"), Color("6b4a2a"), Color("4a4a44")][i]
		villager.position = VILLAGER_POINTS[i]
		villager.rotation.y = atan2(-VILLAGER_POINTS[i].x, -VILLAGER_POINTS[i].z)
		villager.add_to_group("ambient_villagers")
		add_child(villager)

func _build_navigation() -> void:
	navigation_ready = false
	navigation_region = NavigationRegion3D.new()
	navigation_region.name = "WorldNavigation"
	var navmesh: NavigationMesh = NavigationMesh.new()
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1
	navmesh.agent_radius = 0.5
	navmesh.agent_height = 2.0
	navmesh.agent_max_climb = 0.25
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navmesh.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE
	navigation_region.navigation_mesh = navmesh
	add_child(navigation_region)
	var started_usec: int = Time.get_ticks_usec()
	var source_geometry: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navmesh, source_geometry, self)
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source_geometry)
	navigation_bake_ms = float(Time.get_ticks_usec() - started_usec) / 1000.0
	navigation_bake_count += 1
	navigation_ready = not navmesh.get_vertices().is_empty()

func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and node.mesh != null:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _first_mesh(child)
		if found != null:
			return found
	return null

func _torch(point: Vector3) -> void:
	_cylinder(point + Vector3(0, 1, 0), 0.13, 0.18, 2, "584d41")
	var light: OmniLight3D = OmniLight3D.new()
	light.position = point + Vector3(0, 2.3, 0)
	light.light_color = Color("ffd08b")
	light.light_energy = 2.3
	light.omni_range = 7
	add_child(light)
	var flame: MeshInstance3D = _cylinder(point + Vector3(0, 2.1, 0), 0, 0.22, 0.65, "edba70")
	var material: StandardMaterial3D = _material("edba70").duplicate()
	material.emission_enabled = true
	material.emission = Color("ffbf67")
	material.emission_energy_multiplier = 2
	flame.material_override = material

func _label(text: String, point: Vector3, color: Color, font_size: int = 38) -> void:
	var label: RichText3D = RichText3D.new()
	label.text = "[center][color=#%s][b]%s[/b][/color][/center]" % [color.to_html(false), text]
	label.position = point
	label.font_size = font_size
	label.font = UIStyle.DISPLAY
	label.outline_size = 2
	label.outline_color = UIStyle.INK
	label.size = Vector2(6.0, 0.85)
	label.text_width = 800
	label.billboard_mode = 2
	var label_material: StandardMaterial3D = label.material_override
	label_material.no_depth_test = true
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)

func _build_region_details() -> void:
	# Fogueiras (equivalente Free Fire), estátuas (equivalente Necropoly),
	# placas de madeira (equivalente Medieval Props) e vento com folhas.
	for point: Vector3 in [Vector3(-6, 0, 6), Vector3(6, 0, -18), Vector3(-6, 0, -52), Vector3(6, 0, -112), Vector3(-5, 0, -136)]:
		_campfire(point)
	for point: Vector3 in [Vector3(-9, 0, -24), Vector3(9, 0, -24), Vector3(-10, 0, -80), Vector3(10, 0, -80), Vector3(-8, 0, -148), Vector3(8, 0, -148)]:
		_statue(point)
	for row: Array in [["Ruínas →", Vector3(3.2, 0, -2)], ["Vale →", Vector3(3.2, 0, -40)], ["Cripta →", Vector3(3.2, 0, -68)], ["Costa →", Vector3(3.2, 0, -98)], ["Farol →", Vector3(3.2, 0, -132)]]:
		_signpost(str(row[0]), row[1])
	for point: Vector3 in [Vector3(0, 0, 10), Vector3(0, 0, -30), Vector3(0, 0, -58), Vector3(0, 0, -118)]:
		_wind_leaves(point)

func _campfire(point: Vector3) -> void:
	for i: int in 5:
		var log_mesh: MeshInstance3D = _cylinder(point + Vector3(cos(i * 1.26) * 0.35, 0.12, sin(i * 1.26) * 0.35), 0.07, 0.09, 0.9, "4a3826")
		log_mesh.rotation_degrees = Vector3(90, i * 72, 0)
	var flame: GPUParticles3D = GPUParticles3D.new()
	flame.amount = 36
	flame.lifetime = 0.9
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.direction = Vector3(0, 1, 0)
	process.spread = 18.0
	process.initial_velocity_min = 0.8
	process.initial_velocity_max = 1.6
	process.gravity = Vector3(0, 0.6, 0)
	process.scale_min = 0.08
	process.scale_max = 0.18
	process.color = Color("ff9a3a")
	flame.process_material = process
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.3, 0.3)
	var quad_mat: StandardMaterial3D = StandardMaterial3D.new()
	quad_mat.albedo_color = Color("ff9a3a")
	quad_mat.emission_enabled = true
	quad_mat.emission = Color("ff7a1a")
	quad_mat.emission_energy_multiplier = 2.0
	quad_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = quad_mat
	flame.draw_pass_1 = quad
	flame.position = point + Vector3(0, 0.35, 0)
	add_child(flame)
	flame.emitting = true
	var light: OmniLight3D = OmniLight3D.new()
	light.position = point + Vector3(0, 1.1, 0)
	light.light_color = Color("ffb35c")
	light.light_energy = 1.8
	light.omni_range = 8.0
	add_child(light)

func _statue(point: Vector3) -> void:
	_box(point + Vector3(0, 0.5, 0), Vector3(1.1, 1.0, 1.1), "5b6360", true)
	_cylinder(point + Vector3(0, 1.9, 0), 0.32, 0.45, 1.8, "6c7571")
	var head: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.34
	sphere.height = 0.68
	head.mesh = sphere
	head.material_override = _material("77807b")
	head.position = point + Vector3(0, 3.05, 0)
	add_child(head)
	for side: float in [-1.0, 1.0]:
		var wing: MeshInstance3D = _box(point + Vector3(side * 0.65, 2.45, -0.25), Vector3(0.85, 1.15, 0.12), "646e69")
		wing.rotation_degrees = Vector3(-12, side * 28, side * 18)

func _signpost(text: String, point: Vector3) -> void:
	_cylinder(point + Vector3(0, 0.9, 0), 0.06, 0.08, 1.8, "5a4630")
	_box(point + Vector3(0.45, 1.55, 0), Vector3(1.15, 0.34, 0.08), "7a5c38")
	_label(text, point + Vector3(0.45, 1.62, 0.12), Color("ffe9bb"), 30)

func _wind_leaves(point: Vector3) -> void:
	var leaves: GPUParticles3D = GPUParticles3D.new()
	leaves.amount = 42
	leaves.lifetime = 3.2
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(9, 2.2, 9)
	process.direction = Vector3(1, 0.15, 0.3)
	process.spread = 24.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 2.6
	process.gravity = Vector3(0, -0.35, 0)
	process.scale_min = 0.03
	process.scale_max = 0.07
	process.color = Color("c9b37a")
	leaves.process_material = process
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var quad_mat: StandardMaterial3D = StandardMaterial3D.new()
	quad_mat.albedo_color = Color("c9b37a")
	quad_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = quad_mat
	leaves.draw_pass_1 = quad
	leaves.position = point + Vector3(0, 2.2, 0)
	add_child(leaves)
	leaves.emitting = true
