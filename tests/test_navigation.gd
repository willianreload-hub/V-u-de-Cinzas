extends SceneTree

const WorldBuilderScript = preload("res://features/world/world_builder.gd")

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func run() -> void:
	var world: Node3D = WorldBuilderScript.new()
	root.add_child(world)
	world.build()
	for frame: int in 4:
		await physics_frame

	var map: RID = world.get_world_3d().navigation_map
	check(world.navigation_ready, "global navigation mesh is baked")
	check(world.navigation_bake_count == 1, "the world performs exactly one navigation bake")
	check(NavigationServer3D.map_get_iteration_id(map) > 0, "world navigation map is synchronized")
	var origin: Vector3 = Vector3(0, 0, 5)
	var mission_area: Vector3 = Vector3(0, 0, -50)
	var closest_mission_point: Vector3 = NavigationServer3D.map_get_closest_point(map, mission_area)
	check(closest_mission_point.distance_to(mission_area) <= 2.0, "mission-area ground belongs to the world navmesh")
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, origin, mission_area, true)
	check(path.size() >= 2, "a continuous route connects the plaza to the vale")
	var path_length: float = 0.0
	if path.size() >= 2:
		for index: int in range(1, path.size()):
			path_length += path[index - 1].distance_to(path[index])
		check(path_length > 20.0, "the cross-region route has a meaningful length")
	var wall_start: Vector3 = Vector3(-6, 0, -65)
	var wall_goal: Vector3 = Vector3(6, 0, -73)
	var wall_path: PackedVector3Array = NavigationServer3D.map_get_path(map, wall_start, wall_goal, true)
	check(wall_path.size() >= 2, "a route exists between both sides of the ruin wall")
	var stayed_clear: bool = true
	for point: Vector3 in wall_path:
		if point.z >= -70.0 and point.z <= -68.0 and absf(point.x) >= 2.0 and absf(point.x) <= 13.8:
			stayed_clear = false
	check(stayed_clear, "the wall route stays inside the central opening or goes around the wall ends")
	check(world.navigation_bake_ms > 0.0, "one-time world bake duration is recorded")
	var off_map: Vector3 = Vector3(250, 0, 250)
	check(NavigationServer3D.map_get_closest_point(map, off_map).distance_to(off_map) > 100.0, "an unreachable off-map destination remains outside navigable ground")

	print("NAVIGATION TESTS: %d checks, %d failures · plaza→vale %.1f m · bake %.1f ms · %d polygons" % [
		checks, failures.size(), path_length, world.navigation_bake_ms, world.navigation_region.navigation_mesh.get_polygon_count()
	])
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
