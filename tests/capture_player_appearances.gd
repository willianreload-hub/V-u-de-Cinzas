extends SceneTree

const OUTPUT_DIR: String = "C:/Users/PC/AppData/Local/Temp/veu-appearance-qa"
const COMBINATIONS: Array[Dictionary] = [
	{"class_id": "vanguard", "presentation": "masculine", "model": "Iron", "label": "Vanguarda · Masculina · Peasant"},
	{"class_id": "vanguard", "presentation": "feminine", "model": "Iron", "label": "Vanguarda · Feminina · Peasant"},
	{"class_id": "ranger", "presentation": "masculine", "model": "Ranger", "label": "Patrulheiro · Masculina · Ranger"},
	{"class_id": "ranger", "presentation": "feminine", "model": "Ranger", "label": "Patrulheiro · Feminina · Ranger"}
]

func _init() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1600, 900)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage: Node3D = Node3D.new()
	viewport.add_child(stage)
	_add_lighting(stage)
	var camera: Camera3D = Camera3D.new()
	camera.position = Vector3(0, 2.5, 10.5)
	camera.fov = 30.0
	stage.add_child(camera)
	camera.look_at(Vector3(0, 1.05, 0), Vector3.UP)
	var actors: Array[CharacterVisual] = []
	for index: int in COMBINATIONS.size():
		var row: Dictionary = COMBINATIONS[index]
		var actor: CharacterVisual = CharacterVisual.new()
		actor.configure(str(row.model), row.class_id == "ranger", str(row.presentation))
		actor.position.x = (float(index) - 1.5) * 2.15
		stage.add_child(actor)
		actor.tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actor.tree.advance(0.0)
		actors.append(actor)
		var label: Label3D = Label3D.new()
		var class_label: String = "VANGUARDA" if row.class_id == "vanguard" else "PATRULHEIRO"
		var presentation_label: String = "MASCULINA" if row.presentation == "masculine" else "FEMININA"
		label.text = class_label + "\n" + presentation_label
		label.position = actor.position + Vector3(0, 2.55, 0)
		label.font_size = 36
		label.pixel_size = 0.003
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stage.add_child(label)
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(10, 8)
	ground.mesh = plane
	ground.position = Vector3(0, -0.025, 0)
	var ground_material: StandardMaterial3D = StandardMaterial3D.new()
	ground_material.albedo_color = Color("343b43")
	ground_material.roughness = 0.9
	ground.material_override = ground_material
	stage.add_child(ground)
	await _draw_frames(viewport, 3)
	for actor: CharacterVisual in actors:
		actor.tree.advance(0.7)
	await _draw_frames(viewport, 2)
	_save(viewport, "idle.png")
	for actor: CharacterVisual in actors:
		actor.start_attack()
		actor.tree.advance(0.0)
		actor.tree.advance(actor.attack_duration * 0.45)
		print("POSE ", actor.model.name, " state=", actor.playback.get_current_node(), " duration=", actor.attack_duration)
	await _draw_frames(viewport, 2)
	_save(viewport, "attack_45pct.png")
	print("APPEARANCE_QA_DIR: ", OUTPUT_DIR)
	quit()

func _add_lighting(stage: Node3D) -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("202831")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("b7c3d1")
	environment.ambient_light_energy = 0.8
	world.environment = environment
	stage.add_child(world)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, -25, -15)
	key.light_energy = 2.0
	stage.add_child(key)

func _draw_frames(viewport: SubViewport, count: int) -> void:
	for index: int in count:
		await process_frame
		await RenderingServer.frame_post_draw

func _save(viewport: SubViewport, filename: String) -> void:
	var image: Image = viewport.get_texture().get_image()
	var path: String = OUTPUT_DIR.path_join(filename)
	var result: Error = image.save_png(path)
	print("CAPTURE: ", path, " ", error_string(result))
