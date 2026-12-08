extends SceneTree
func _init() -> void:
	call_deferred("run")
func run() -> void:
	var scene: Node3D = Node3D.new()
	root.add_child(scene)
	var cam: Camera3D = Camera3D.new()
	cam.position = Vector3(0, 4.5, 11)
	scene.add_child(cam)
	cam.look_at(Vector3(0, 1, 0))
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -30, 0)
	scene.add_child(light)
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(24, 24)
	ground.mesh = plane
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = Color("3c4a42")
	ground.material_override = gmat
	scene.add_child(ground)
	var vfx: SkillVfx = SkillVfx.new()
	scene.add_child(vfx)
	await process_frame
	vfx.shockwave(Vector3(-3, 0, 0), 4.5, 3)
	vfx.fire_burst(Vector3(0, 0, 0), 2)
	vfx.zap(Vector3(3, 0, 0))
	vfx.blood(Vector3(0, 0, 2.5))
	for i: int in 18:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/home/hatch/workspace/your_files/veu-etapa8-efeitos.png")
	print("CAPTURE saved")
	quit(0)
