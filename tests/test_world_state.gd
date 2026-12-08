extends SceneTree

var checks: int = 0
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, name: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + name)

func _legacy_snapshot() -> Dictionary:
	return {
		"version": 1,
		"class_id": "ranger",
		"classes": {
			"vanguard": {"level": 5, "xp": 10},
			"ranger": {"level": 7, "xp": 20}
		},
		"gold": 123,
		"tickets": 4,
		"materials": 2,
		"items": [{"uid": 1, "definition": "iron_sword", "enhancement": 1}],
		"equipment": {"weapon": 1},
		"contracts": {"mount_0": 2},
		"collection": ["mount_0"],
		"item_collection": [],
		"active_contracts": {"mount": "mount_0"},
		"combine_failures": {"mount:0": 1},
		"next_item_id": 2,
		"quest": {"kills": 3, "claimed": false},
		"position": Vector3(1, 2, 3),
		"kills": 9,
		"rng_state": 12345
	}

func _cleanup(path: String) -> void:
	for candidate: String in [path, path + ".tmp", path + ".bak.1", path + ".bak.2", path + ".bak.3"]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)

func run() -> void:
	var curve: ProgressionCurve = ProgressionCurve.new()
	check(curve.xp_to_next(1) == 20, "level 1 curve")
	check(curve.xp_to_next(54) == 58320, "level 54 curve")
	check(curve.xp_to_next(55) == 65340, "level 55 curve")
	check(curve.xp_to_next(60) > 150000 and curve.xp_to_next(60) < 160000, "level 60 curve")
	check(curve.xp_to_next(100) > 5000000, "level 100 curve")
	check(curve.xp_to_next(1000) > 0, "level 1000 curve")
	for level: int in range(1, 100):
		check(curve.xp_to_next(level + 1) > curve.xp_to_next(level), "curve monotonic at %d" % level)

	var attributes: Dictionary = AttributeRules.empty()
	check(AttributeRules.validate(attributes), "empty attributes valid")
	check(AttributeRules.available_points(1, attributes) == 1, "level 1 has one point")
	check(AttributeRules.allocate(attributes, "strength"), "allocate strength")
	check(attributes.strength == 1, "strength stored")
	check(AttributeRules.available_points(1, attributes) == 0, "point consumed")
	check(not AttributeRules.allocate(attributes, "luck"), "unknown attribute rejected")
	var bonus: Dictionary = AttributeRules.bonuses(attributes)
	check(roundi(bonus.attack) == 2, "strength attack bonus")

	var state: WorldState = WorldState.create_new()
	check(state.validate(), "new world valid")
	check(state.available_points() == 1, "new world point")
	check(state.allocate_point("vitality"), "world allocate point")
	check(state.available_points() == 0, "world point consumed")
	check(state.class_progress().attributes.vitality == 1, "world vitality stored")

	var levels: WorldState = WorldState.create_new()
	var vanguard: Dictionary = levels.class_progress("vanguard")
	vanguard.level = 54
	vanguard.xp = 0
	vanguard.attributes = AttributeRules.empty()
	check(levels.validate(), "level 54 valid")
	check(not levels.is_unlocked("runes"), "runes locked at 54")
	vanguard.level = 55
	check(levels.validate(), "level 55 valid")
	check(levels.is_unlocked("runes"), "runes unlocked at 55")
	check(levels.is_unlocked("alchemy"), "alchemy unlocked at 55")
	vanguard.level = 1000
	vanguard.xp = 0
	check(levels.validate(), "level 1000 valid")

	var invalid: WorldState = WorldState.create_new()
	invalid.class_progress().attributes.strength = 2
	check(not invalid.validate(), "overallocated attributes rejected")

	var legacy: Dictionary = _legacy_snapshot()
	var migrated: WorldState = WorldState.from_legacy(legacy)
	check(migrated != null, "legacy migration returns state")
	if migrated != null:
		check(migrated.validate(), "legacy migration valid")
		check(migrated.class_progress("ranger").level == 7, "legacy active level")
		check(migrated.class_progress("vanguard").attributes.size() == 5, "legacy attributes added")
		check(migrated.available_points("vanguard") == 5, "legacy points available")
		check(not migrated.is_unlocked("runes"), "legacy unlock gate")
		var expected: Dictionary = legacy.duplicate(true)
		expected.classes.vanguard.attributes = AttributeRules.empty()
		expected.classes.ranger.attributes = AttributeRules.empty()
		expected.active_quest = "main_01"
		expected.quest = {"id": "main_01", "kills": 3, "bosses": 0, "elites": 0, "collected": 0, "claimed": false, "status": "active"}
		expected.quests = {"main_01": expected.quest.duplicate(true)}
		expected.runes = {}
		expected.equipped_runes = []
		expected.alchemy = {}
		expected.potions = {}
		expected.potion_buff = {}
		expected.proficiency = {}
		expected.creed = {}
		expected.skills = {}
		expected.side_contracts = {}
		expected.arena_clears = 0
		expected.milestones = {}
		expected.elites = 0
		expected.story = {}
		expected.appearance_tint = "cobre"
		expected.tutorial = {"step": 7, "done": true}
		expected.learned_skills = []
		expected.skill_loadout = []
		check(migrated.to_legacy() == expected, "legacy roundtrip")
		var reloaded: WorldState = WorldState.from_snapshot(migrated.to_snapshot())
		check(reloaded != null, "v3 snapshot reloads")
		if reloaded != null:
			check(reloaded.to_snapshot() == migrated.to_snapshot(), "v3 snapshot roundtrip")
		var bounty_legacy: Dictionary = migrated.to_legacy()
		bounty_legacy.side_contracts = {"bounty_ruins": {"kills": 4, "claimed": false}}
		var bounty_state: WorldState = WorldState.from_legacy(bounty_legacy)
		check(bounty_state != null and bounty_state.character().side_contracts.bounty_ruins.kills == 4, "side contracts survive legacy migration")
		if bounty_state != null:
			check(bounty_state.to_legacy().side_contracts.bounty_ruins.kills == 4, "side contracts roundtrip through legacy")
		var custom_legacy: Dictionary = _legacy_snapshot()
		custom_legacy.quest.kills = 6
		var custom: WorldState = WorldState.from_legacy(custom_legacy, "contract_x", 7)
		check(custom != null and custom.character().quests.has("contract_x"), "custom quest id migration")
		if custom != null:
			check(custom.character().quests.contract_x.status == "active", "custom quest target keeps incomplete status")
			custom_legacy.quest.kills = 7
			var complete: WorldState = WorldState.from_legacy(custom_legacy, "contract_x", 7)
			check(complete != null and complete.character().quests.contract_x.status == "completed", "custom quest target completes at target")
			check(complete.to_legacy().quest.kills == 7, "custom quest id roundtrips to legacy")
		var chain_legacy: Dictionary = _legacy_snapshot()
		chain_legacy.active_quest = "main_02"
		chain_legacy.quests = {
			"main_01": {"id": "main_01", "kills": 5, "bosses": 0, "collected": 0, "claimed": true, "status": "claimed"},
			"main_02": {"id": "main_02", "kills": 0, "bosses": 0, "collected": 1, "claimed": false, "status": "completed"}
		}
		var chain: WorldState = WorldState.from_legacy(chain_legacy, "main_01", 5)
		check(chain != null and chain.character().quests.size() == 2, "quest chain migration")
		if chain != null:
			var chain_legacy_out: Dictionary = chain.to_legacy()
			check(chain_legacy_out.active_quest == "main_02", "active quest restored")
			check(chain_legacy_out.quests.main_01.status == "claimed" and chain_legacy_out.quests.main_02.collected == 1, "quest chain rows restored")
			var chain_reloaded: WorldState = WorldState.from_snapshot(chain.to_snapshot())
			check(chain_reloaded != null and chain_reloaded.to_legacy().active_quest == "main_02", "quest chain snapshot roundtrip")

	var repository: SaveRepository = SaveRepository.new()
	repository.path = "user://test_world_state.save"
	_cleanup(repository.path)
	var first: WorldState = WorldState.create_new()
	first.character().gold = 111
	var second: WorldState = WorldState.create_new()
	second.character().gold = 222
	check(repository.write(first.to_snapshot()) == OK, "first v3 write")
	check(repository.write(second.to_snapshot()) == OK, "second v3 write")
	var loaded: Dictionary = repository.read_snapshot()
	check(loaded.get("schema") == WorldState.SCHEMA, "v3 read schema")
	check(loaded.characters.c1.gold == 222, "v3 read latest")
	var corrupt: FileAccess = FileAccess.open(repository.path, FileAccess.WRITE)
	corrupt.store_buffer(PackedByteArray([0, 1, 2, 3]))
	corrupt.close()
	var fallback: Dictionary = repository.read_snapshot()
	check(fallback.get("schema") == WorldState.SCHEMA, "backup read schema")
	check(fallback.characters.c1.gold == 111, "backup fallback")
	_cleanup(repository.path)

	repository.path = "user://test_world_state_legacy.save"
	_cleanup(repository.path)
	var legacy_file: FileAccess = FileAccess.open(repository.path, FileAccess.WRITE)
	legacy_file.store_var(legacy, false)
	legacy_file.close()
	var raw: Dictionary = repository.read_snapshot()
	check(raw.get("version") == 1, "raw legacy read")
	_cleanup(repository.path)

	print("WORLD STATE TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
