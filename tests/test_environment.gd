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

func first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and node.mesh != null:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = first_mesh(child)
		if found != null:
			return found
	return null

func bottom_of(node: Node3D) -> float:
	var low: float = INF
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		var relative: Transform3D = node.global_transform.affine_inverse() * mesh.global_transform
		low = minf(low, (relative * mesh.mesh.get_aabb()).position.y)
	return node.global_position.y + low

func world_bounds(node: Node3D) -> AABB:
	var bounds: AABB = AABB()
	var found: bool = false
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		var box: AABB = mesh.global_transform * mesh.mesh.get_aabb()
		bounds = box if not found else bounds.merge(box)
		found = true
	return bounds

func run() -> void:
	var game: Node3D = GAME.instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	for step: int in 40:
		await physics_frame
	var plaza_label_found: bool = false
	var rich_labels: Array[Node] = game.find_children("*", "RichText3D", true, false)
	var all_text_render_on_demand: bool = not rich_labels.is_empty()
	for candidate: Node in rich_labels:
		if not candidate is RichText3D:
			continue
		var rich_label: RichText3D = candidate as RichText3D
		all_text_render_on_demand = all_text_render_on_demand and not rich_label.render_continuously
		var label: RichText3D = rich_label
		if label.text.contains("POUSO DA BRUMA"):
			var material: StandardMaterial3D = label.material_override
			plaza_label_found = label.text.contains("[b]") and label.outline_size > 0 and label.mesh is PlaneMesh and material != null
	check(plaza_label_found, "world placename signs use the RichText3D plane with outlined BBCode hierarchy")
	check(all_text_render_on_demand, "RichText3D labels render on content changes, not continuously")
	check(game.npcs.size() > 0 and game.npcs.all(func(npc: Dictionary) -> bool: return str(npc.get("id", "")) == game._active_quest_npc_id() or not (npc.get("label") as RichText3D).visible), "NPC labels stay quiet except the active quest giver marker")
	if not game.npcs.is_empty():
		var nearby_npc: Dictionary = game.npcs[0]
		game.player.global_position = (nearby_npc.get("node") as Node3D).global_position
		game._refresh_npc_nameplates()
		var visible_npc_labels: int = 0
		for npc: Dictionary in game.npcs:
			if (npc.get("label") as RichText3D).visible:
				visible_npc_labels += 1
		check(visible_npc_labels == 1 and (nearby_npc.get("label") as RichText3D).visible, "only the nearest interactable NPC gets a visible nameplate")
		game.hud.show_notice("Notificação de teste")
		game._talk()
		check(is_instance_valid(game.active_dialogue_balloon) and not game.hud.notice.visible, "dialogue hides transient HUD notices")
		game._close_dialogue()
		check(not game.hud.dialogue_active, "closing dialogue restores HUD notice mode")
		var approach_npc: Node3D = nearby_npc.get("node")
		var approach_point: Vector3 = game._npc_approach_point(approach_npc)
		var approach_start: Vector3 = game.player.global_position
		game.player.navigate_to(approach_point)
		for step: int in 45:
			await physics_frame
		check(game.player.global_position.distance_to(approach_start) > 0.5 and game.player.global_position.distance_to(approach_point) < 1.1, "the player follows a navigable approach point instead of the NPC center")
		game.player.stop_navigation()
	var trees: Array[Node] = get_nodes_in_group("environment_trees")
	var rocks: Array[Node] = get_nodes_in_group("environment_rocks")
	var cover: Array[Node] = get_nodes_in_group("environment_cover")
	var graves: Array[Node] = get_nodes_in_group("environment_graves")
	var farm: Array[Node] = get_nodes_in_group("environment_farm")
	var villagers: Array[Node] = get_nodes_in_group("ambient_villagers")
	var crypt: Array[Node] = get_nodes_in_group("environment_crypt")
	var crypt_wall: Array[Node] = get_nodes_in_group("environment_crypt_wall")
	var forge: Array[Node] = get_nodes_in_group("environment_forge")
	var market: Array[Node] = get_nodes_in_group("environment_market")
	var houses: Array[Node] = get_nodes_in_group("environment_houses")
	check(trees.size() >= 100, "every wild tree uses the stylized forest set: %d" % trees.size())
	check(rocks.size() >= 55, "every wild rock uses the nature kit: %d" % rocks.size())
	check(cover.size() >= 120, "ground cover scatters away from paths: %d" % cover.size())
	check(graves.size() == 12, "vale graveyard holds twelve headstones: %d" % graves.size())
	check(crypt.size() == 7, "crypt yard carries seven dungeon props: %d" % crypt.size())
	check(crypt_wall.size() == 2, "two mounted torches light the crypt walls: %d" % crypt_wall.size())
	check(forge.size() == 6, "the plaza forge carries six tool props: %d" % forge.size())
	check(market.size() == 9, "market stacks nine resource props: %d" % market.size())
	var grounded_props: bool = true
	for group: Array[Node] in [crypt, forge, market]:
		for prop: Node3D in group:
			var bottom: float = bottom_of(prop)
			if absf(bottom - 0.005) > 0.02:
				grounded_props = false
				printerr("MISGROUND: %s bottom=%.4f y=%.4f" % [prop.name, bottom, prop.position.y])
	check(grounded_props, "dungeon, forge and market props rest on the floor")
	var textured: bool = true
	for group: Array[Node] in [crypt, forge, market, crypt_wall]:
		for prop: Node in group:
			for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
				if mesh.mesh != null and (mesh.mesh.get_surface_count() == 0 or mesh.mesh.surface_get_material(0) == null):
					textured = false
	check(textured, "every KayKit prop keeps its atlas material")
	check(houses.size() == 4, "four modular village houses frame the plaza: %d" % houses.size())
	var house_ok: bool = true
	var glass: bool = false
	var house_bounds: Array[AABB] = []
	for house: Node3D in houses:
		var pieces: Array[Node] = house.find_children("*", "MeshInstance3D", true, false)
		var bounds: AABB = world_bounds(house)
		house_bounds.append(bounds)
		if pieces.size() < 7 or absf(bounds.position.y) > 0.02 or bounds.end.y < 3.9 or bounds.end.y > 4.2:
			house_ok = false
			printerr("HOUSE: %s pieces=%d bottom=%.3f top=%.3f" % [house.name, pieces.size(), bounds.position.y, bounds.end.y])
		var body: StaticBody3D = null
		for child: Node in house.get_children():
			if child is StaticBody3D:
				body = child
		var box_ok: bool = body != null and body.get_child_count() == 1 and body.get_child(0) is CollisionShape3D
		if box_ok:
			box_ok = (body.get_child(0) as CollisionShape3D).shape is BoxShape3D
		if not box_ok:
			house_ok = false
			printerr("HOUSE COLLIDER: %s" % house.name)
		for mesh: MeshInstance3D in pieces:
			if mesh.mesh == null:
				house_ok = false
				continue
			for surface: int in mesh.mesh.get_surface_count():
				var material: StandardMaterial3D = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
				if material == null:
					material = mesh.material_override as StandardMaterial3D
				if material == null:
					house_ok = false
					printerr("HOUSE MATERIAL: %s/%s" % [house.name, mesh.name])
				elif material.albedo_color.to_html(false) == "a8b4c6":
					glass = true
	check(house_ok, "village houses stand about 4.1 m tall, rest on the floor and keep kit materials/colliders")
	check(glass, "village windows keep their tinted glazing")
	var spaced: bool = true
	for i: int in house_bounds.size():
		for j: int in range(i + 1, house_bounds.size()):
			var a: AABB = house_bounds[i]
			var b: AABB = house_bounds[j]
			if a.position.x < b.end.x and b.position.x < a.end.x and a.position.z < b.end.z and b.position.z < a.end.z:
				spaced = false
				printerr("HOUSE OVERLAP: %s x %s" % [houses[i].name, houses[j].name])
	check(spaced, "village houses keep clear of each other")
	var house_clear: bool = true
	for house: Node3D in houses:
		for walker_node: Node in villagers:
			var local: Vector3 = house.global_transform.affine_inverse() * (walker_node as Node3D).global_position
			if absf(local.x) < 1.2 and absf(local.z) < 2.2:
				house_clear = false
		for npc: Dictionary in game.npcs:
			var actor: Node3D = npc.get("node")
			var npc_local: Vector3 = house.global_transform.affine_inverse() * actor.global_position
			if absf(npc_local.x) < 1.2 and absf(npc_local.z) < 2.2:
				house_clear = false
				printerr("NPC INSIDE %s: %s" % [house.name, actor.name])
	check(house_clear, "village houses leave npcs and villagers outside their walls")
	check(farm.size() == 1 and farm[0].get_child_count() == 5, "the east farm carries hay and sacks")
	check(villagers.size() == 3, "three ambient villagers live in the plaza: %d" % villagers.size())
	var species: Dictionary = {}
	var quaternius_trees: int = 0
	for tree: Node in trees:
		for mesh: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null:
				continue
			species[mesh.mesh.resource_path] = true
			if mesh.mesh.resource_path.begins_with("res://assets/quaternius/stylized_nature/"):
				quaternius_trees += 1
	check(species.size() >= 4, "tree species are mixed: %d" % species.size())
	check(quaternius_trees == trees.size(), "all environment trees use the imported Quaternius nature kit: %d/%d" % [quaternius_trees, trees.size()])
	var grounded: bool = true
	for grave: Node3D in graves:
		var mesh: MeshInstance3D = first_mesh(grave)
		var bottom: float = grave.position.y + mesh.get_aabb().position.y * grave.scale.y
		if absf(bottom - 0.005) > 0.01:
			grounded = false
	check(grounded, "headstone bases rest on the vale floor")
	var lod_ok: bool = true
	for prop: Node in farm[0].get_children():
		var visible_meshes: Array[MeshInstance3D] = []
		for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
			if mesh.visible:
				visible_meshes.append(mesh)
		if visible_meshes.size() != 1 or not String(visible_meshes[0].name).ends_with("_LOD0"):
			lod_ok = false
	check(lod_ok, "farm props show only the LOD0 mesh")
	var idle_ok: bool = true
	for villager: VillagerLite in villagers:
		if villager.model == null or villager.anim == null or villager.anim.current_animation != "UAL_Idle":
			idle_ok = false
	check(idle_ok, "ambient villagers idle with the retargeted UAL Standard library")
	check(game.world_builder.navigation_ready and game.world_builder.navigation_bake_count == 1, "the world navigation mesh is baked once")
	check(NavigationServer3D.map_get_iteration_id(game.get_world_3d().navigation_map) > 0, "global navigation map reaches the server")
	var vale_point: Vector3 = NavigationServer3D.map_get_closest_point(game.get_world_3d().navigation_map, Vector3(0, 0, -50))
	check(vale_point.distance_to(Vector3(0, 0, -50)) <= 2.0, "vale mission ground belongs to the global navigation mesh")
	var walker: VillagerLite = villagers[0]
	var start: Vector3 = walker.global_position
	walker._timer = 0.0
	for step: int in 110:
		await physics_frame
	check(walker.global_position.distance_to(start) > 0.15, "a villager follows the navmesh: %.3f m" % walker.global_position.distance_to(start))
	check(game.npcs.size() == 6, "six service npcs remain in the world")
	if not game.npcs.is_empty():
		var first_npc: Node3D = game.npcs[0].get("node")
		var approach: Vector3 = game._npc_approach_point(first_npc)
		check(approach.distance_to(first_npc.global_position) <= 3.5, "service NPC has a reachable interaction approach point")
	var npc_ok: bool = true
	var tinted: bool = false
	for npc: Dictionary in game.npcs:
		var actor: Node3D = npc.get("node")
		var villager: Node3D = actor.get_node_or_null("Villager")
		var anim: AnimationPlayer = actor.get_node_or_null("VillagerAnim")
		if villager == null or anim == null or anim.current_animation != "UAL_Idle_Talking":
			npc_ok = false
			continue
		for mesh: MeshInstance3D in villager.find_children("Hair*", "MeshInstance3D", true, false):
			if mesh.mesh != null and mesh.mesh.get_surface_count() > 0 and mesh.get_surface_override_material(0) != null:
				tinted = true
	check(npc_ok, "service npcs wear the villager model with the UAL talking idle")
	check(tinted, "service npc hair is tinted by service")
	print("ENVIRONMENT TESTS: %d checks, %d failures" % [checks, failures.size()])
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
