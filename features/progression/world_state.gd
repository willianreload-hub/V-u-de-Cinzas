class_name WorldState
extends RefCounted

const SCHEMA: int = 5
const MAX_CHARACTERS: int = 4
const DEFAULT_REGION: String = "ashvale"
const JOURNAL_LIMIT: int = 1000

var snapshot: Dictionary = {}

func _init(source: Dictionary = {}) -> void:
	if source.is_empty():
		snapshot = _new_snapshot()
	else:
		snapshot = source.duplicate(true)

static func create_new(profile_name: String = "Cinza", class_id: String = "vanguard", quest_id: String = "main_01", quest_target: int = 5) -> WorldState:
	return WorldState.new(_new_snapshot(profile_name, class_id, quest_id, quest_target))

static func from_snapshot(data: Dictionary) -> WorldState:
	if data.is_empty():
		return null
	var state: WorldState = WorldState.new(data)
	if not state.validate():
		return null
	return state

static func from_saved(data: Dictionary, quest_id: String = "main_01", quest_target: int = 5) -> WorldState:
	var migrated: Dictionary = migrate_snapshot(data, quest_id, quest_target)
	if migrated.is_empty():
		return null
	return from_snapshot(migrated)

static func migrate_snapshot(data: Dictionary, quest_id: String = "main_01", quest_target: int = 5) -> Dictionary:
	if data.is_empty():
		return {}
	match int(data.get("schema", 0)):
		SCHEMA:
			var current: Dictionary = data.duplicate(true)
			if not current.get("characters") is Dictionary:
				return {}
			_add_default_appearance(current)
			return current
		3:
			return _upgrade_v3(data)
		4:
			return _upgrade_v4(data)
	if int(data.get("version", 0)) == 1:
		return migrate_v1(data, quest_id, quest_target)
	return {}

static func from_legacy(legacy: Dictionary, quest_id: String = "main_01", quest_target: int = 5) -> WorldState:
	var migrated: Dictionary = migrate_v1(legacy, quest_id, quest_target)
	if migrated.is_empty():
		return null
	return from_snapshot(migrated)

static func empty_account(account_name: String = "Cinza") -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system())
	return {
		"schema": SCHEMA,
		"meta": {
			"created_at": now,
			"last_saved": now,
			"play_time": 0,
			"content_version": 1
		},
		"active_profile": "p1",
		"profiles": {
			"p1": {
				"name": account_name,
				"characters": [],
				"active_character": "",
				"created_at": now,
				"max_slots": MAX_CHARACTERS
			}
		},
		"characters": {},
		"world": {
			"region_id": DEFAULT_REGION,
			"rng_state": 0,
			"flags": {},
			"npc_states": {},
			"players": {}
		},
		"journal": [],
		"next_item_uid": 1,
		"next_character_uid": 1
	}

static func _upgrade_v3(data: Dictionary) -> Dictionary:
	var upgraded: Dictionary = data.duplicate(true)
	var profiles: Variant = upgraded.get("profiles")
	if not profiles is Dictionary:
		return {}
	var active_profile: String = str(upgraded.get("active_profile", ""))
	var profile: Variant = profiles.get(active_profile)
	if not profile is Dictionary:
		return {}
	if not profile.get("characters") is Array or not upgraded.get("characters") is Dictionary:
		return {}
	profile.max_slots = MAX_CHARACTERS
	upgraded.next_character_uid = _next_character_uid(profile.characters)
	_add_default_appearance(upgraded)
	upgraded.schema = SCHEMA
	upgraded.meta.last_saved = int(Time.get_unix_time_from_system())
	return upgraded

static func _upgrade_v4(data: Dictionary) -> Dictionary:
	var upgraded: Dictionary = data.duplicate(true)
	if not upgraded.get("characters") is Dictionary:
		return {}
	_add_default_appearance(upgraded)
	upgraded.schema = SCHEMA
	var meta: Variant = upgraded.get("meta")
	if meta is Dictionary:
		meta.last_saved = int(Time.get_unix_time_from_system())
	return upgraded

static func _add_default_appearance(data: Dictionary) -> void:
	var characters: Dictionary = data.characters
	for character_id: Variant in characters:
		var character: Variant = characters[character_id]
		if not character is Dictionary:
			continue
		var class_id: String = str(character.get("active_class", "vanguard"))
		var presentation_id: String = str(character.get("presentation_id", PlayerAppearanceCatalog.DEFAULT_PRESENTATION))
		character.presentation_id = PlayerAppearanceCatalog.normalize(class_id, presentation_id)

static func _next_character_uid(ids: Array) -> int:
	var highest: int = 0
	for id: Variant in ids:
		var text: String = str(id)
		if text.begins_with("c"):
			highest = maxi(highest, int(text.substr(1)))
	return highest + 1

static func migrate_v1(legacy: Dictionary, quest_id: String = "main_01", quest_target: int = 5) -> Dictionary:
	if legacy.get("version") != 1:
		return {}
	var legacy_classes: Variant = legacy.get("classes")
	if not legacy_classes is Dictionary or legacy_classes.is_empty():
		return {}
	var classes: Dictionary = {}
	for id: Variant in legacy_classes:
		var row: Variant = legacy_classes[id]
		if not id is String or not row is Dictionary:
			return {}
		var attributes: Dictionary = AttributeRules.empty()
		if row.has("attributes"):
			if not row.attributes is Dictionary or not AttributeRules.validate(row.attributes):
				return {}
			attributes = row.attributes.duplicate(true)
		if not row.get("level") is int or not row.get("xp") is int:
			return {}
		classes[id] = {
			"level": int(row.level),
			"xp": int(row.xp),
			"attributes": attributes
		}
	var active_class: String = str(legacy.get("class_id", ""))
	if not classes.has(active_class):
		active_class = str(classes.keys()[0])
	var position: Variant = legacy.get("position", Vector3(0, 0, 5))
	if not position is Vector3 or not position.is_finite():
		return {}
	var now: int = int(Time.get_unix_time_from_system())
	return {
		"schema": SCHEMA,
		"meta": {
			"created_at": now,
			"last_saved": now,
			"play_time": 0,
			"content_version": 1
		},
		"active_profile": "p1",
		"profiles": {
			"p1": {
				"name": "Cinza",
				"characters": ["c1"],
				"active_character": "c1",
				"created_at": now,
				"max_slots": MAX_CHARACTERS
			}
		},
		"characters": {
			"c1": {
				"profile_id": "p1",
				"name": "Portador",
				"active_class": active_class,
				"presentation_id": PlayerAppearanceCatalog.DEFAULT_PRESENTATION,
				"classes": classes,
				"gold": int(legacy.get("gold", 0)),
				"tickets": int(legacy.get("tickets", 0)),
				"materials": int(legacy.get("materials", 0)),
				"items": legacy.get("items", []).duplicate(true),
				"equipment": legacy.get("equipment", {}).duplicate(true),
				"contracts": legacy.get("contracts", {}).duplicate(true),
				"collection": legacy.get("collection", []).duplicate(true),
				"item_collection": legacy.get("item_collection", []).duplicate(true),
				"active_contracts": legacy.get("active_contracts", {}).duplicate(true),
				"combine_failures": legacy.get("combine_failures", {}).duplicate(true),
				"active_quest": str(legacy.get("active_quest", quest_id)),
				"quests": _quests_from_legacy(legacy, quest_id, quest_target),
				"position": {
					"region_id": DEFAULT_REGION,
					"x": position.x,
					"y": position.y,
					"z": position.z
				},
				"stats": {
					"kills": int(legacy.get("kills", 0)),
					"deaths": 0
				},
				"runes": legacy.get("equipped_runes", []).duplicate(true),
				"rune_inventory": legacy.get("runes", {}).duplicate(true),
				"alchemy": legacy.get("alchemy", {}).duplicate(true),
				"potions": legacy.get("potions", {}).duplicate(true),
				"potion_buff": legacy.get("potion_buff", {}).duplicate(true),
				"proficiency": legacy.get("proficiency", {}).duplicate(true),
				"creed": legacy.get("creed", {}).duplicate(true),
				"skills": legacy.get("skills", {}).duplicate(true),
				"side_contracts": legacy.get("side_contracts", {}).duplicate(true),
				"arena_clears": int(legacy.get("arena_clears", 0)),
				"milestones": legacy.get("milestones", {}).duplicate(true),
				"elites": int(legacy.get("elites", 0)),
				"story": legacy.get("story", {}).duplicate(true),
				"appearance_tint": str(legacy.get("appearance_tint", "cobre")),
				"tutorial": legacy.get("tutorial", {"step": 7, "done": true}).duplicate(true),
				"learned_skills": legacy.get("learned_skills", []).duplicate(true),
				"skill_loadout": legacy.get("skill_loadout", []).duplicate(true)
			}
		},
		"world": {
			"region_id": DEFAULT_REGION,
			"rng_state": int(legacy.get("rng_state", 0)),
			"flags": {},
			"npc_states": {},
			"players": {}
		},
		"journal": [],
		"next_item_uid": int(legacy.get("next_item_id", 1)),
		"next_character_uid": 2
	}

func to_snapshot() -> Dictionary:
	return snapshot.duplicate(true)

func to_legacy() -> Dictionary:
	var character: Dictionary = character()
	if character.is_empty():
		return {}
	var classes: Dictionary = character.get("classes", {}).duplicate(true)
	var quests: Dictionary = _quest_rows_to_legacy(character.get("quests", {}))
	var active_quest: String = str(character.get("active_quest", ""))
	if active_quest.is_empty() or not quests.has(active_quest):
		active_quest = _default_active_quest(quests)
	var quest: Dictionary = quests.get(active_quest, {"id": active_quest, "kills": 0, "bosses": 0, "collected": 0, "claimed": false, "status": "active"})
	var position: Dictionary = character.get("position", {})
	var world: Dictionary = snapshot.get("world", {})
	var stats: Dictionary = character.get("stats", {})
	return {
		"version": 1,
		"class_id": str(character.get("active_class", "vanguard")),
		"classes": classes,
		"gold": int(character.get("gold", 0)),
		"tickets": int(character.get("tickets", 0)),
		"materials": int(character.get("materials", 0)),
		"items": character.get("items", []).duplicate(true),
		"equipment": character.get("equipment", {}).duplicate(true),
		"contracts": character.get("contracts", {}).duplicate(true),
		"collection": character.get("collection", []).duplicate(true),
		"item_collection": character.get("item_collection", []).duplicate(true),
		"active_contracts": character.get("active_contracts", {}).duplicate(true),
		"combine_failures": character.get("combine_failures", {}).duplicate(true),
		"runes": character.get("rune_inventory", {}).duplicate(true),
		"equipped_runes": character.get("runes", []).duplicate(true),
		"alchemy": character.get("alchemy", {}).duplicate(true),
		"potions": character.get("potions", {}).duplicate(true),
		"potion_buff": character.get("potion_buff", {}).duplicate(true),
		"proficiency": character.get("proficiency", {}).duplicate(true),
		"creed": character.get("creed", {}).duplicate(true),
		"skills": character.get("skills", {}).duplicate(true),
		"side_contracts": character.get("side_contracts", {}).duplicate(true),
		"arena_clears": int(character.get("arena_clears", 0)),
		"milestones": character.get("milestones", {}).duplicate(true),
		"elites": int(character.get("elites", 0)),
		"story": character.get("story", {}).duplicate(true),
		"appearance_tint": str(character.get("appearance_tint", "cobre")),
		"tutorial": character.get("tutorial", {"step": 7, "done": true}).duplicate(true),
		"learned_skills": character.get("learned_skills", []).duplicate(true),
		"skill_loadout": character.get("skill_loadout", []).duplicate(true),
		"next_item_id": int(snapshot.get("next_item_uid", 1)),
		"active_quest": active_quest,
		"quest": quest,
		"quests": quests,
		"position": Vector3(
			float(position.get("x", 0.0)),
			float(position.get("y", 0.0)),
			float(position.get("z", 0.0))
		),
		"kills": int(stats.get("kills", 0)),
		"rng_state": int(world.get("rng_state", 0))
	}

func validate() -> bool:
	if snapshot.get("schema") != SCHEMA:
		return false
	for key: String in ["meta", "profiles", "characters", "world", "journal", "active_profile", "next_item_uid", "next_character_uid"]:
		if not snapshot.has(key):
			return false
	if not snapshot.meta is Dictionary or not snapshot.profiles is Dictionary:
		return false
	if not snapshot.characters is Dictionary or not snapshot.world is Dictionary:
		return false
	if not snapshot.journal is Array or not snapshot.next_character_uid is int or int(snapshot.next_character_uid) < 1:
		return false
	if snapshot.journal.size() > JOURNAL_LIMIT:
		return false
	var active_profile: Variant = snapshot.active_profile
	if not active_profile is String or not snapshot.profiles.has(active_profile):
		return false
	var profile: Variant = snapshot.profiles[active_profile]
	if not profile is Dictionary or not profile.get("characters") is Array:
		return false
	if not profile.get("max_slots") is int or int(profile.max_slots) < 1 or int(profile.max_slots) > MAX_CHARACTERS:
		return false
	if profile.characters.size() > int(profile.max_slots):
		return false
	var slot_ids: Dictionary = {}
	for id: Variant in profile.characters:
		if not id is String or slot_ids.has(id) or not snapshot.characters.has(id):
			return false
		var row: Variant = snapshot.characters[id]
		if not row is Dictionary or row.get("profile_id") != active_profile:
			return false
		if not row.get("name") is String or str(row.name).strip_edges().is_empty():
			return false
		slot_ids[id] = true
	var active_character: Variant = profile.get("active_character")
	if profile.characters.is_empty():
		return active_character is String and str(active_character).is_empty()
	if not active_character is String or not profile.characters.has(active_character):
		return false
	if not snapshot.characters.has(active_character):
		return false
	var character: Variant = snapshot.characters[active_character]
	if not character is Dictionary or character.get("profile_id") != active_profile:
		return false
	if not character.get("classes") is Dictionary or character.classes.is_empty():
		return false
	var active_class: Variant = character.get("active_class")
	if not active_class is String or not character.classes.has(active_class):
		return false
	for key: String in ["gold", "tickets", "materials"]:
		if not character.get(key) is int or character[key] < 0:
			return false
	if not character.get("items") is Array or not character.get("equipment") is Dictionary:
		return false
	if not character.get("contracts") is Dictionary or not character.get("collection") is Array:
		return false
	if not character.get("item_collection") is Array or not character.get("active_contracts") is Dictionary:
		return false
	if not character.get("combine_failures") is Dictionary or not character.get("quests") is Dictionary:
		return false
	if not character.get("side_contracts", {}) is Dictionary:
		return false
	if not character.get("arena_clears", 0) is int or int(character.get("arena_clears", 0)) < 0:
		return false
	if not character.get("milestones", {}) is Dictionary:
		return false
	if not character.get("story", {}) is Dictionary:
		return false
	if not character.get("position") is Dictionary or not character.get("stats") is Dictionary:
		return false
	if not character.get("runes") is Array or not character.get("alchemy") is Dictionary:
		return false
	if not character.get("rune_inventory", {}) is Dictionary:
		return false
	if not character.get("proficiency", {}) is Dictionary:
		return false
	if not character.get("creed", {}) is Dictionary:
		return false
	if not character.get("skills", {}) is Dictionary:
		return false
	if not character.get("potions", {}) is Dictionary or not character.get("potion_buff", {}) is Dictionary:
		return false
	for id: Variant in character.get("potions", {}):
		if not id is String or not character.potions[id] is int or int(character.potions[id]) < 0:
			return false
	if not character.get("potion_buff", {}).is_empty():
		var buff: Dictionary = character.potion_buff
		if not buff.get("id") is String or not buff.get("until") is int or int(buff.until) <= 0:
			return false
	for id: Variant in character.get("skills", {}):
		var rank: Variant = character.skills[id]
		if not (id is String or id is StringName) or not rank is int or int(rank) < 1:
			return false
	for id: Variant in character.get("creed", {}):
		var rank: Variant = character.creed[id]
		if not (id is String or id is StringName) or not rank is int or int(rank) < 1:
			return false
	for id: Variant in character.get("proficiency", {}):
		var row: Variant = character.proficiency[id]
		if not (id is String or id is StringName) or not row is Dictionary:
			return false
		if not row.get("level") is int or int(row.level) < 1:
			return false
		if not row.get("xp") is int or int(row.xp) < 0:
			return false
	var position: Dictionary = character.position
	for axis: String in ["x", "y", "z"]:
		var value: Variant = position.get(axis)
		if not value is int and not value is float:
			return false
		if not is_finite(float(value)):
			return false
	if not position.get("region_id") is String:
		return false
	var stats: Dictionary = character.stats
	if not stats.get("kills") is int or stats.kills < 0:
		return false
	if not stats.get("deaths") is int or stats.deaths < 0:
		return false
	var curve: ProgressionCurve = ProgressionCurve.new()
	for id: Variant in character.classes:
		var progress: Variant = character.classes[id]
		if not (id is String or id is StringName) or not progress is Dictionary:
			return false
		if not progress.get("level") is int or progress.level < 1:
			return false
		if not progress.get("xp") is int or progress.xp < 0:
			return false
		if progress.xp >= curve.xp_to_next(progress.level):
			return false
		var attributes: Variant = progress.get("attributes")
		if not attributes is Dictionary or not AttributeRules.validate(attributes):
			return false
		if AttributeRules.available_points(progress.level, attributes) < 0:
			return false
	var next_uid: Variant = snapshot.next_item_uid
	if not next_uid is int or next_uid < 1:
		return false
	var unique_ids: Dictionary = {}
	for item: Variant in character.items:
		if not item is Dictionary:
			return false
		var uid: Variant = item.get("uid")
		if not uid is int or uid <= 0 or uid >= next_uid or unique_ids.has(uid):
			return false
		if not item.get("definition") is String or not item.get("enhancement") is int:
			return false
		if item.enhancement < 0 or item.enhancement > 7:
			return false
		if item.has("refinement") and (not item.refinement is int or item.refinement < 0):
			return false
		unique_ids[uid] = true
	for slot: Variant in character.equipment:
		if not (slot is String or slot is StringName) or not character.equipment[slot] is int:
			return false
		if not unique_ids.has(character.equipment[slot]):
			return false
	if not snapshot.world.get("rng_state") is int:
		return false
	return true

func character() -> Dictionary:
	var profile: Dictionary = profile()
	if profile.is_empty():
		return {}
	var character_id: String = str(profile.get("active_character", ""))
	var characters: Dictionary = snapshot.get("characters", {})
	var result: Variant = characters.get(character_id)
	return result if result is Dictionary else {}

func profile() -> Dictionary:
	var profiles: Dictionary = snapshot.get("profiles", {})
	var result: Variant = profiles.get(str(snapshot.get("active_profile", "")))
	return result if result is Dictionary else {}

func class_progress(class_id: String = "") -> Dictionary:
	var character: Dictionary = character()
	if character.is_empty():
		return {}
	var target: String = class_id if not class_id.is_empty() else str(character.get("active_class", ""))
	var classes: Dictionary = character.get("classes", {})
	var result: Variant = classes.get(target)
	return result if result is Dictionary else {}

func available_points(class_id: String = "") -> int:
	var progress: Dictionary = class_progress(class_id)
	if progress.is_empty():
		return 0
	return AttributeRules.available_points(int(progress.level), progress.attributes)

func allocate_point(attribute_id: String, class_id: String = "") -> bool:
	var progress: Dictionary = class_progress(class_id)
	if progress.is_empty() or available_points(class_id) <= 0:
		return false
	return AttributeRules.allocate(progress.attributes, attribute_id)

func is_unlocked(feature: String, class_id: String = "") -> bool:
	var progress: Dictionary = class_progress(class_id)
	if progress.is_empty():
		return false
	return AttributeRules.is_unlocked(feature, int(progress.level))

func update_from_legacy(legacy: Dictionary, quest_id: String = "main_01", quest_target: int = 5) -> bool:
	var character: Dictionary = character()
	if character.is_empty():
		return false
	var legacy_classes: Variant = legacy.get("classes")
	if not legacy_classes is Dictionary or legacy_classes.is_empty():
		return false
	for id: Variant in legacy_classes:
		if not id is String or not legacy_classes[id] is Dictionary:
			return false
		var row: Dictionary = legacy_classes[id]
		if not row.get("level") is int or not row.get("xp") is int:
			return false
		var attributes: Dictionary = AttributeRules.empty()
		if row.has("attributes"):
			if not row.attributes is Dictionary or not AttributeRules.validate(row.attributes):
				return false
			attributes = row.attributes.duplicate(true)
		character.classes[id] = {
			"level": int(row.level),
			"xp": int(row.xp),
			"attributes": attributes
		}
	var active_class: String = str(legacy.get("class_id", ""))
	if not character.classes.has(active_class):
		return false
	character.active_class = active_class
	for key: String in ["gold", "tickets", "materials"]:
		if not legacy.get(key) is int or legacy[key] < 0:
			return false
		character[key] = legacy[key]
	character.items = legacy.get("items", []).duplicate(true)
	character.equipment = legacy.get("equipment", {}).duplicate(true)
	character.contracts = legacy.get("contracts", {}).duplicate(true)
	character.collection = legacy.get("collection", []).duplicate(true)
	character.item_collection = legacy.get("item_collection", []).duplicate(true)
	character.active_contracts = legacy.get("active_contracts", {}).duplicate(true)
	character.combine_failures = legacy.get("combine_failures", {}).duplicate(true)
	character.runes = legacy.get("equipped_runes", []).duplicate(true)
	character.rune_inventory = legacy.get("runes", {}).duplicate(true)
	character.alchemy = legacy.get("alchemy", {}).duplicate(true)
	character.potions = legacy.get("potions", {}).duplicate(true)
	character.potion_buff = legacy.get("potion_buff", {}).duplicate(true)
	character.proficiency = legacy.get("proficiency", {}).duplicate(true)
	character.creed = legacy.get("creed", {}).duplicate(true)
	character.skills = legacy.get("skills", {}).duplicate(true)
	character.side_contracts = legacy.get("side_contracts", {}).duplicate(true)
	character.arena_clears = int(legacy.get("arena_clears", 0))
	character.milestones = legacy.get("milestones", {}).duplicate(true)
	character.elites = int(legacy.get("elites", 0))
	character.story = legacy.get("story", {}).duplicate(true)
	character.appearance_tint = str(legacy.get("appearance_tint", "cobre"))
	character.tutorial = legacy.get("tutorial", {"step": 7, "done": true}).duplicate(true)
	character.learned_skills = legacy.get("learned_skills", []).duplicate(true)
	character.skill_loadout = legacy.get("skill_loadout", []).duplicate(true)
	character.quests = _quests_from_legacy(legacy, quest_id, quest_target)
	character.active_quest = str(legacy.get("active_quest", quest_id))
	if not character.quests.has(character.active_quest):
		character.active_quest = _default_active_quest(character.quests)
	var position: Variant = legacy.get("position", Vector3.ZERO)
	if not position is Vector3 or not position.is_finite():
		return false
	character.position = {
		"region_id": str(character.position.get("region_id", DEFAULT_REGION)),
		"x": position.x,
		"y": position.y,
		"z": position.z
	}
	character.stats.kills = int(legacy.get("kills", 0))
	snapshot.next_item_uid = int(legacy.get("next_item_id", 1))
	var world: Dictionary = snapshot.world
	world.rng_state = int(legacy.get("rng_state", 0))
	return true

func record(kind: String, text: String) -> void:
	var journal: Array = snapshot.get("journal", [])
	journal.append({
		"at": int(Time.get_unix_time_from_system()),
		"kind": kind,
		"text": text
	})
	while journal.size() > JOURNAL_LIMIT:
		journal.pop_front()
	snapshot.journal = journal

static func _new_snapshot(profile_name: String = "Cinza", class_id: String = "vanguard", quest_id: String = "main_01", quest_target: int = 5) -> Dictionary:
	var class_ids: Array[String] = ["vanguard", "ranger"]
	if not class_ids.has(class_id):
		class_ids.append(class_id)
	var classes: Dictionary = {}
	for id: String in class_ids:
		classes[id] = {
			"level": 1,
			"xp": 0,
			"attributes": AttributeRules.empty()
		}
	var now: int = int(Time.get_unix_time_from_system())
	return {
		"schema": SCHEMA,
		"meta": {
			"created_at": now,
			"last_saved": now,
			"play_time": 0,
			"content_version": 1
		},
		"active_profile": "p1",
		"profiles": {
			"p1": {
				"name": profile_name,
				"characters": ["c1"],
				"active_character": "c1",
				"created_at": now,
				"max_slots": MAX_CHARACTERS
			}
		},
		"characters": {
			"c1": {
				"profile_id": "p1",
				"name": "Portador",
				"active_class": class_id,
				"presentation_id": PlayerAppearanceCatalog.DEFAULT_PRESENTATION,
				"classes": classes,
				"gold": 500,
				"tickets": 12,
				"materials": 5,
				"items": [],
				"equipment": {},
				"contracts": {},
				"collection": [],
				"item_collection": [],
				"active_contracts": {},
				"combine_failures": {},
				"side_contracts": {},
				"arena_clears": 0,
				"milestones": {},
				"elites": 0,
				"story": {},
				"active_quest": quest_id,
				"quests": {
					quest_id: {
						"status": "active",
						"objectives": {"kills": 0, "bosses": 0, "elites": 0, "collected": 0},
						"claimed": false
					}
				},
				"position": {
					"region_id": DEFAULT_REGION,
					"x": 0.0,
					"y": 0.0,
					"z": 5.0
				},
				"stats": {
					"kills": 0,
					"deaths": 0
				},
				"runes": [],
				"rune_inventory": {},
				"alchemy": {},
				"potions": {},
				"potion_buff": {},
				"proficiency": {},
				"creed": {},
				"skills": {}
			}
		},
		"world": {
			"region_id": DEFAULT_REGION,
			"rng_state": 0,
			"flags": {},
			"npc_states": {},
			"players": {}
		},
		"journal": [],
		"next_item_uid": 1,
		"next_character_uid": 2
	}

static func _quests_from_legacy(legacy: Dictionary, quest_id: String = "main_01", quest_target: int = 5) -> Dictionary:
	var chain: Variant = legacy.get("quests", {})
	if chain is Dictionary and not chain.is_empty():
		var result: Dictionary = {}
		for id: Variant in chain:
			var row: Variant = chain[id]
			if not row is Dictionary:
				continue
			var objectives: Variant = row.get("objectives", {})
			if not objectives is Dictionary or objectives.is_empty():
				objectives = {
					"kills": int(row.get("kills", 0)),
					"bosses": int(row.get("bosses", 0)),
					"elites": int(row.get("elites", 0)),
					"collected": int(row.get("collected", 0))
				}
			result[str(id)] = {
				"status": str(row.get("status", "active")),
				"objectives": objectives.duplicate(true),
				"claimed": bool(row.get("claimed", false))
			}
		if not result.is_empty():
			return result
	var quest: Variant = legacy.get("quest", {})
	if not quest is Dictionary:
		quest = {}
	var kills: int = int(quest.get("kills", 0))
	var claimed: bool = bool(quest.get("claimed", false))
	return {
		quest_id: {
			"status": "claimed" if claimed else ("completed" if kills >= quest_target else "active"),
			"objectives": {
				"kills": kills,
				"bosses": int(quest.get("bosses", 0)),
				"elites": int(quest.get("elites", 0)),
				"collected": int(quest.get("collected", 0))
			},
			"claimed": claimed
		}
	}

static func _quest_rows_to_legacy(quests: Variant) -> Dictionary:
	var result: Dictionary = {}
	if not quests is Dictionary:
		return result
	for id: Variant in quests:
		var row: Variant = quests[id]
		if not row is Dictionary:
			continue
		var objectives: Variant = row.get("objectives", {})
		if not objectives is Dictionary:
			objectives = {}
		result[str(id)] = {
			"id": str(id),
			"kills": int(objectives.get("kills", 0)),
			"bosses": int(objectives.get("bosses", 0)),
			"elites": int(objectives.get("elites", 0)),
			"collected": int(objectives.get("collected", 0)),
			"claimed": bool(row.get("claimed", false)),
			"status": str(row.get("status", "active"))
		}
	return result

static func _default_active_quest(quests: Dictionary) -> String:
	if quests.is_empty():
		return "main_01"
	for id: Variant in quests:
		var row: Variant = quests[id]
		if row is Dictionary and str(row.get("status", "")) in ["active", "completed"]:
			return str(id)
	return str(quests.keys()[0])
