extends SceneTree

const GAME: PackedScene = preload("res://features/world/main.tscn")
var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func boxes(node: Node, size: Vector3, found: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		var box: BoxMesh = node.mesh as BoxMesh
		if box != null and box.size.is_equal_approx(size):
			found.append(node)
	for child: Node in node.get_children():
		boxes(child, size, found)

func top(mesh: MeshInstance3D) -> float:
	var box: BoxMesh = mesh.mesh as BoxMesh
	return mesh.position.y + box.size.y * 0.5

func run() -> void:
	var game: Node3D = GAME.instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	for step: int in 40:
		await physics_frame
	var floor: Array[MeshInstance3D] = []
	var path: Array[MeshInstance3D] = []
	var stones: Array[MeshInstance3D] = []
	var platform: Array[MeshInstance3D] = []
	boxes(game, Vector3(120, 0.5, 160), floor)
	boxes(game, Vector3(5, 0.08, 62), path)
	boxes(game, Vector3(1.4, 0.08, 1.1), stones)
	boxes(game, Vector3(19, 0.3, 12), platform)
	var coast: Array[MeshInstance3D] = []
	var coast_path: Array[MeshInstance3D] = []
	var lighthouse: Array[MeshInstance3D] = []
	boxes(game, Vector3(90, 0.5, 60), coast)
	boxes(game, Vector3(5, 0.08, 90), coast_path)
	boxes(game, Vector3(20, 0.3, 14), lighthouse)
	var floor_top: float = top(floor[0])
	var path_top: float = top(path[0])
	var stone_top: float = top(stones[0])
	var platform_top: float = top(platform[0])
	check(floor.size() == 1 and path.size() == 1 and stones.size() == 126 and platform.size() == 1, "world surfaces found")
	check(coast.size() == 1 and coast_path.size() == 1 and lighthouse.size() == 1, "coast surfaces found")
	check(is_equal_approx(floor_top, 0.0), "collision floor top at actor plane: %.4f" % floor_top)
	check(absf(coast[0].position.y + 0.25) < 0.01, "coast floor shares the actor plane")
	check(absf((lighthouse[0].position.y + 0.15) - 0.005) < 0.01, "lighthouse platform rests at paving height")
	check(is_equal_approx(path_top, 0.005) and is_equal_approx(stone_top, 0.005) and is_equal_approx(platform_top, 0.005), "paving tops rest 5 mm above actor plane: %.4f %.4f %.4f" % [path_top, stone_top, platform_top])
	check(absf(game.player.position.y - floor_top) < 0.01 and game.player.is_on_floor(), "player settles on the floor: %.4f" % game.player.position.y)
	var boss: CombatActor = game.enemies[6]
	check(absf(boss.position.y - floor_top) < 0.01 and boss.is_on_floor(), "boss settles on the dais plane: %.4f" % boss.position.y)
	var sunk: float = maxf(path_top, maxf(stone_top, platform_top)) - game.player.position.y
	check(sunk <= 0.006, "decorative overlap stays under 6 mm: %.4f" % sunk)
	print("GROUND TESTS: %d checks, %d failures" % [checks, failures.size()])
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
