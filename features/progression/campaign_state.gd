class_name CampaignState
extends RefCounted

signal changed
signal message(text: String)
signal tutorial_advanced(step: int)

const SCHEMA: int = 1
const PROFICIENCY_BASE: int = 40
const TUTORIAL_STEPS: Array[Dictionary] = [
	{"id": "talk_iara", "npc": "iara", "title": "Tutorial 1/7 · Fale com a Vigia Iara", "text": "Use WASD para andar até a Iara e aperte E para falar.", "reward": 20},
	{"id": "buy_potion", "npc": "suri", "title": "Tutorial 2/7 · Compre uma poção", "text": "Fale com a Boticária Suri e compre uma Poção de vida.", "reward": 20},
	{"id": "equip_armor", "npc": "", "title": "Tutorial 3/7 · Equipe sua armadura", "text": "Abra o inventário (I) e equipe a armadura básica.", "reward": 20},
	{"id": "enhance", "npc": "", "title": "Tutorial 4/7 · Fortaleça um equipamento", "text": "No inventário, melhore sua arma ou armadura (+1).", "reward": 30},
	{"id": "learn_skill", "npc": "vael", "title": "Tutorial 5/7 · Aprenda sua 1ª habilidade", "text": "Fale com a Mestra Vael e compre sua primeira habilidade.", "reward": 30},
	{"id": "train_combat", "npc": "", "title": "Tutorial 6/7 · Treino de combate", "text": "Derrote 1 inimigo usando ataque básico (clique/1) e sua habilidade.", "reward": 40},
	{"id": "return_iara", "npc": "iara", "title": "Tutorial 7/7 · Volte à Vigia Iara", "text": "Retorne à Iara para concluir o tutorial e liberar a missão principal.", "reward": 100},
]
var catalog: GameCatalog
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var store: SaveRepository = SaveRepository.new()
var world: WorldState
var data: Dictionary = {}
var persistence_enabled: bool = true

func _init(definitions: GameCatalog) -> void:
	catalog = definitions
	rng.randomize()
	new_campaign()

func new_campaign() -> void:
	var start: Dictionary = catalog.starter
	var class_id: String = str(start.get("class_id", ""))
	if not catalog.classes.has(class_id):
		class_id = str(catalog.classes.keys()[0])
	var classes: Dictionary = {}
	for id: String in catalog.classes:
		classes[id] = {"level": 1, "xp": 0, "attributes": AttributeRules.empty()}
	var proficiency: Dictionary = {}
	for id: String in catalog.classes:
		proficiency[id] = {"level": 1, "xp": 0}
	var active_quest: String = catalog.main_quest_id
	var quest_state: Dictionary = _new_quest(active_quest)
	data = {
		"version": SCHEMA,
		"class_id": class_id,
		"classes": classes,
		"proficiency": proficiency,
		"gold": int(start.get("gold", 0)),
		"tickets": int(start.get("tickets", 0)),
		"materials": int(start.get("materials", 0)),
		"items": [],
		"equipment": {},
		"contracts": {},
		"collection": [],
		"item_collection": [],
		"active_contracts": {},
		"combine_failures": {},
		"runes": {},
		"equipped_runes": [],
		"alchemy": {},
		"potions": {},
		"potion_buff": {},
		"creed": {},
		"skills": {},
		"tutorial": {"step": 0, "done": false},
		"appearance_tint": "cobre",
		"learned_skills": [],
		"skill_loadout": [],
		"side_contracts": {},
		"arena_clears": 0,
		"milestones": {},
		"elites": 0,
		"story": {},
		"next_item_id": 1,
		"active_quest": active_quest,
		"quest": quest_state,
		"quests": {active_quest: quest_state},
		"position": Vector3(0, 0, 5),
		"kills": 0,
		"rng_state": rng.state
	}
	for id: Variant in start.get("items", []):
		_add_item(data, str(id))
	for slot: Variant in start.get("equipment", {}):
		var definition: String = str(start.equipment[slot])
		for item: Dictionary in data.items:
			if item.definition == definition:
				data.equipment[slot] = item.uid
				break
	world = WorldState.from_legacy(data, active_quest, _quest_target(active_quest))

func start_or_resume() -> bool:
	var saved: Dictionary = store.read_snapshot()
	if saved.is_empty():
		return true
	var loaded: WorldState = WorldState.from_saved(saved, catalog.main_quest_id, _quest_target())
	if loaded == null:
		message.emit("Save incompatível ou inválido. Nenhum progresso foi sobrescrito.")
		return false
	var legacy: Dictionary = loaded.to_legacy()
	for id: String in catalog.classes:
		if not legacy.proficiency.has(id):
			legacy.proficiency[id] = {"level": 1, "xp": 0}
	if _repair_claimed_chain(legacy):
		loaded = WorldState.from_legacy(legacy, str(legacy.active_quest), _quest_target(str(legacy.active_quest)))
	if not validate_snapshot(legacy):
		message.emit("Save incompatível ou inválido. Nenhum progresso foi sobrescrito.")
		return false
	world = loaded
	data = legacy
	grant_legacy_skills()
	rng.state = data.rng_state
	changed.emit()
	return true

func validate_snapshot(snapshot: Dictionary) -> bool:
	if snapshot.get("version") != SCHEMA:
		return false
	for key: String in ["class_id", "classes", "gold", "tickets", "materials", "items", "equipment", "contracts", "collection", "item_collection", "active_contracts", "combine_failures", "runes", "equipped_runes", "alchemy", "potions", "potion_buff", "creed", "skills", "side_contracts", "proficiency", "next_item_id", "active_quest", "quest", "quests", "position", "kills", "rng_state"]:
		if not snapshot.has(key):
			return false
	if not snapshot.class_id is String or not catalog.classes.has(snapshot.class_id):
		return false
	if not snapshot.active_quest is String or not catalog.quests.has(snapshot.active_quest):
		return false
	for key: String in ["gold", "tickets", "materials", "kills", "next_item_id"]:
		if not snapshot[key] is int or snapshot[key] < 0:
			return false
	for key: String in ["classes", "equipment", "contracts", "active_contracts", "combine_failures", "runes", "alchemy", "potions", "potion_buff", "creed", "skills", "side_contracts", "proficiency", "quest", "quests"]:
		if not snapshot[key] is Dictionary:
			return false
	if not snapshot.position is Vector3 or not snapshot.position.is_finite() or not snapshot.rng_state is int:
		return false
	for key: String in ["items", "collection", "item_collection", "equipped_runes"]:
		if not snapshot[key] is Array:
			return false
	if snapshot.items.size() > catalog.bag_capacity:
		return false
	var unique_ids: Dictionary = {}
	for item: Variant in snapshot.items:
		if not item is Dictionary or not item.get("uid") is int or not item.get("definition") is String or not catalog.items.has(item.definition) or not item.get("enhancement") is int:
			return false
		if item.uid <= 0 or item.uid >= snapshot.next_item_id or unique_ids.has(item.uid) or item.enhancement < 0 or item.enhancement > 7:
			return false
		if item.has("refinement") and (not item.refinement is int or item.refinement < 0 or item.refinement > catalog.refine_max):
			return false
		unique_ids[item.uid] = item
	for slot: Variant in snapshot.equipment:
		if slot not in ["weapon", "armor"] or not unique_ids.has(snapshot.equipment[slot]):
			return false
		var definition: Dictionary = catalog.items[unique_ids[snapshot.equipment[slot]].definition]
		if definition.slot != slot or (slot == "weapon" and definition["class"] != snapshot.class_id):
			return false
	for id: String in catalog.classes:
		var progress: Variant = snapshot.classes.get(id)
		if not progress is Dictionary or not progress.get("level") is int or not progress.get("xp") is int:
			return false
		if progress.level < 1 or progress.xp < 0 or progress.xp >= catalog.xp_required(progress.level):
			return false
		if not progress.get("attributes") is Dictionary or not AttributeRules.validate(progress.attributes):
			return false
		if AttributeRules.available_points(progress.level, progress.attributes) < 0:
			return false
		var profession: Variant = snapshot.proficiency.get(id)
		if not profession is Dictionary or not profession.get("level") is int or not profession.get("xp") is int:
			return false
		if profession.level < 1 or profession.xp < 0 or profession.xp >= proficiency_required(profession.level):
			return false
	for id: Variant in snapshot.contracts:
		if not catalog.contracts.has(id) or not snapshot.contracts[id] is int or snapshot.contracts[id] <= 0 or snapshot.contracts[id] > 1000000:
			return false
	for id: Variant in snapshot.collection:
		if not catalog.contracts.has(id):
			return false
	if snapshot.collection.size() != _unique_count(snapshot.collection):
		return false
	for id: Variant in snapshot.item_collection:
		if not catalog.items.has(id):
			return false
	if snapshot.item_collection.size() != _unique_count(snapshot.item_collection):
		return false
	for id: Variant in snapshot.runes:
		if not catalog.runes.has(id) or not snapshot.runes[id] is int or snapshot.runes[id] <= 0:
			return false
	if snapshot.equipped_runes.size() > catalog.rune_slots or snapshot.equipped_runes.size() != _unique_count(snapshot.equipped_runes):
		return false
	for id: Variant in snapshot.equipped_runes:
		if not catalog.runes.has(id) or int(snapshot.runes.get(id, 0)) <= 0:
			return false
	for id: Variant in snapshot.creed:
		var rank: Variant = snapshot.creed[id]
		if not catalog.creed.has(id) or not rank is int or rank <= 0:
			return false
		if rank > int(catalog.creed[id].get("max_rank", 5)):
			return false
	for id: Variant in snapshot.skills:
		var rank: Variant = snapshot.skills[id]
		if not catalog.skills.has(id) or not rank is int or rank <= 0:
			return false
		if rank > int(catalog.skills[id].get("max_rank", 5)):
			return false
	if not snapshot.alchemy.is_empty():
		if not snapshot.alchemy.get("id") is String or not catalog.alchemy.has(snapshot.alchemy.id):
			return false
		if not snapshot.alchemy.get("until") is int or snapshot.alchemy.until <= 0:
			return false
	for id: Variant in snapshot.potions:
		if not catalog.potions.has(id) or not snapshot.potions[id] is int or int(snapshot.potions[id]) < 0:
			return false
	if not snapshot.potion_buff.is_empty():
		if not snapshot.potion_buff.get("id") is String or not catalog.potions.has(snapshot.potion_buff.id):
			return false
		if not snapshot.potion_buff.get("until") is int or snapshot.potion_buff.until <= 0:
			return false
	for kind: Variant in snapshot.active_contracts:
		var id: Variant = snapshot.active_contracts[kind]
		if not snapshot.contracts.has(id) or catalog.contracts[id].kind != kind:
			return false
	for key: Variant in snapshot.combine_failures:
		if not key is String or not snapshot.combine_failures[key] is int or snapshot.combine_failures[key] < 0 or snapshot.combine_failures[key] > 10:
			return false
	for id: Variant in snapshot.quests:
		var row: Variant = snapshot.quests[id]
		if not (id is String or id is StringName) or not catalog.quests.has(id):
			return false
		if not row is Dictionary or not row.get("claimed") is bool:
			return false
		for field: String in ["kills", "bosses", "collected"]:
			if not row.get(field) is int or row[field] < 0:
				return false
	if not snapshot.quests.has(snapshot.active_quest):
		return false
	return snapshot.quest.get("kills") is int and snapshot.quest.kills >= 0 and snapshot.quest.get("claimed") is bool

func _unique_count(values: Array) -> int:
	var unique: Dictionary = {}
	for value: Variant in values:
		unique[value] = true
	return unique.size()

func progress() -> Dictionary:
	return data.classes[data.class_id]

func available_points() -> int:
	return AttributeRules.available_points(int(progress().level), progress().get("attributes", AttributeRules.empty()))

func proficiency() -> Dictionary:
	var rows: Dictionary = data.get("proficiency", {})
	var row: Variant = rows.get(data.class_id)
	return row if row is Dictionary else {"level": 1, "xp": 0}

func proficiency_required(level: int) -> int:
	return PROFICIENCY_BASE * maxi(1, level)

const SKILL_RARITY_NAMES: Array[String] = ["Normal", "Rara", "Épica", "Lendária"]
const SKILL_RARITY_MULTIPLIERS: Array[float] = [1.0, 1.25, 1.6, 2.1]
const SKILL_LOADOUT_MAX: int = 4

func learned_skills() -> Array:
	var rows: Variant = data.get("learned_skills", [])
	return rows if rows is Array else []

func skill_learned(id: String) -> bool:
	return learned_skills().has(id)

func skill_loadout() -> Array:
	var rows: Variant = data.get("skill_loadout", [])
	return rows if rows is Array else []

func skill_rank(id: String) -> int:
	if not catalog.skills.has(id) or not skill_learned(id):
		return 0
	return maxi(1, int(data.get("skills", {}).get(id, 1)))

func skill_factor(id: String) -> float:
	var definition: Dictionary = catalog.skills.get(id, {})
	if definition.is_empty():
		return 0.0
	var rarity: int = clampi(int(definition.get("rarity", 0)), 0, 3)
	return float(definition.get("factor", 1.0)) * SKILL_RARITY_MULTIPLIERS[rarity] * (1.0 + 0.08 * float(maxi(1, skill_rank(id)) - 1))

func skills_for_class(class_id: String = "") -> Array[Dictionary]:
	var target: String = class_id if not class_id.is_empty() else str(data.class_id)
	var rows: Array[Dictionary] = []
	for id: String in catalog.skills:
		var definition: Dictionary = catalog.skills[id]
		if str(definition.get("class", "")) == target:
			rows.append({"id": id, "definition": definition})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.definition.slot) < int(b.definition.slot))
	return rows

func loadout_skills() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for value: Variant in skill_loadout():
		var id: String = str(value)
		if catalog.skills.has(id) and skill_learned(id) and str(catalog.skills[id].get("class", "")) == str(data.class_id):
			rows.append({"id": id, "definition": catalog.skills[id]})
	return rows

func learn_skill(id: String) -> bool:
	if not catalog.skills.has(id):
		return false
	if skill_learned(id):
		message.emit("Habilidade já aprendida.")
		return false
	var definition: Dictionary = catalog.skills[id]
	if str(definition.get("class", "")) != str(data.class_id):
		message.emit("Esta habilidade pertence à outra classe.")
		return false
	var unlock_level: int = int(definition.get("unlock_level", 1))
	if int(progress().level) < unlock_level:
		message.emit("%s desbloqueia no nível %d." % [str(definition.name), unlock_level])
		return false
	var quest_id: String = str(definition.get("quest", ""))
	if not quest_id.is_empty() and not bool(data.get("quests", {}).get(quest_id, {}).get("claimed", false)):
		message.emit("%s é recompensa de missão: conclua %s." % [str(definition.name), quest_id])
		return false
	var acquire: String = str(definition.get("acquire", "buy"))
	var gold: int = int(definition.get("buy_gold", 0)) if acquire in ["buy", "craft"] else 0
	var materials: int = int(definition.get("craft_materials", 0)) if acquire == "craft" else 0
	if data.gold < gold or data.materials < materials:
		message.emit("Aprender %s exige %d ouro e %d minérios." % [str(definition.name), gold, materials])
		return false
	var next: Dictionary = data.duplicate(true)
	next.gold -= gold
	next.materials -= materials
	if not next.has("learned_skills"):
		next.learned_skills = []
	if not next.has("skill_loadout"):
		next.skill_loadout = []
	if not next.has("skills"):
		next.skills = {}
	next.learned_skills.append(id)
	next.skills[id] = 1
	var equipped_for_class: int = 0
	for value: Variant in next.skill_loadout:
		if str(catalog.skills.get(str(value), {}).get("class", "")) == str(data.class_id):
			equipped_for_class += 1
	if equipped_for_class < SKILL_LOADOUT_MAX and not next.skill_loadout.has(id):
		next.skill_loadout.append(id)
	var ok: bool = _commit(next, "%s aprendida! (%s)" % [str(definition.name), SKILL_RARITY_NAMES[clampi(int(definition.get("rarity", 0)), 0, 3)]])
	if ok:
		tutorial_event("learn_skill")
	return ok

func equip_skill(id: String) -> bool:
	if not skill_learned(id) or skill_loadout().has(id):
		return false
	if str(catalog.skills.get(id, {}).get("class", "")) != str(data.class_id):
		return false
	if loadout_skills().size() >= SKILL_LOADOUT_MAX:
		message.emit("Barra cheia: desequipe uma habilidade antes.")
		return false
	var next: Dictionary = data.duplicate(true)
	next.skill_loadout.append(id)
	return _commit(next, "%s equipada na barra." % str(catalog.skills[id].name))

func unequip_skill(id: String) -> bool:
	if not skill_loadout().has(id):
		return false
	var next: Dictionary = data.duplicate(true)
	next.skill_loadout.erase(id)
	return _commit(next, "%s removida da barra." % str(catalog.skills.get(id, {}).get("name", id)))

func grant_legacy_skills() -> void:
	# Personagem antigo (sem tutorial ativo e sem skills aprendidas) mantém as 3 originais.
	if not learned_skills().is_empty() or tutorial_active():
		return
	var learned: Array = []
	var loadout: Array = []
	for id: String in catalog.skills:
		var definition: Dictionary = catalog.skills[id]
		if int(definition.get("slot", 99)) <= 3:
			learned.append(id)
			if str(definition.get("class", "")) == str(data.class_id):
				loadout.append(id)
	data.learned_skills = learned
	data.skill_loadout = loadout

func allocate_attribute(attribute_id: String) -> bool:
	if available_points() <= 0:
		message.emit("Nenhum ponto de atributo disponível.")
		return false
	var next: Dictionary = data.duplicate(true)
	if not next.classes[next.class_id].has("attributes"):
		next.classes[next.class_id].attributes = AttributeRules.empty()
	if not AttributeRules.allocate(next.classes[next.class_id].attributes, attribute_id):
		return false
	return _commit(next, "%s aumentado." % AttributeRules.DISPLAY_NAMES.get(attribute_id, attribute_id))

func is_unlocked(feature: String) -> bool:
	return AttributeRules.is_unlocked(feature, int(progress().level))

func stats() -> Dictionary:
	var definition: Dictionary = catalog.classes[data.class_id]
	var level: int = int(progress().level)
	var attributes: Dictionary = progress().get("attributes", AttributeRules.empty())
	var bonus: Dictionary = AttributeRules.bonuses(attributes)
	var mastery: Dictionary = proficiency()
	var mastery_level: int = int(mastery.get("level", 1))
	var result: Dictionary = {
		"attack": int(definition.attack) + (level - 1) * 3 + roundi(bonus.attack + bonus.ranged_attack) + (mastery_level - 1),
		"defense": int(definition.defense) + (level - 1) + roundi(bonus.defense),
		"health": int(definition.health) + (level - 1) * 12 + roundi(bonus.health),
		"critical": float(definition.get("critical", 0.0)) + bonus.critical + float(mastery_level - 1) * 0.001,
		"critical_factor": float(definition.get("crit_factor", 1.6)),
		"accuracy": bonus.accuracy,
		"evasion": bonus.evasion,
		"attack_speed": bonus.attack_speed,
		"skill_power": bonus.skill_power,
		"magic_resist": bonus.magic_resist,
		"summon_power": bonus.summon_power,
		"regen": bonus.regen,
		"carry": bonus.carry
	}
	for uid: int in data.equipment.values():
		var instance: Dictionary = item_by_uid(uid)
		if instance.is_empty():
			continue
		var item: Dictionary = catalog.items[instance.definition]
		var refinement: int = int(instance.get("refinement", 0))
		result.attack += int(item.attack) + (int(instance.enhancement) * 2 if item.slot == "weapon" else 0) + (refinement * 2 if item.slot == "weapon" else 0)
		result.defense += int(item.defense) + (int(instance.enhancement) if item.slot == "armor" else 0) + (refinement if item.slot == "armor" else 0)
	for id: String in data.active_contracts.values():
		result.attack += int(catalog.contracts[id].attack)
		result.health += int(catalog.contracts[id].health)
	for id: Variant in data.equipped_runes:
		var rune: Dictionary = catalog.runes.get(str(id), {})
		result.attack += int(rune.get("attack", 0))
		result.defense += int(rune.get("defense", 0))
		result.health += int(rune.get("health", 0))
		result.critical += float(rune.get("critical", 0.0))
		result.attack_speed += float(rune.get("attack_speed", 0.0))
		result.skill_power += float(rune.get("skill_power", 0.0))
	var alchemy: Dictionary = data.get("alchemy", {})
	if not alchemy.is_empty() and int(alchemy.get("until", 0)) > int(Time.get_unix_time_from_system()):
		var recipe: Dictionary = catalog.alchemy.get(str(alchemy.get("id", "")), {})
		result.attack += int(recipe.get("attack", 0))
		result.defense += int(recipe.get("defense", 0))
		result.health += int(recipe.get("health", 0))
		result.critical += float(recipe.get("critical", 0.0))
	var potion_buff: Dictionary = data.get("potion_buff", {})
	if not potion_buff.is_empty() and int(potion_buff.get("until", 0)) > int(Time.get_unix_time_from_system()):
		var potion: Dictionary = catalog.potions.get(str(potion_buff.get("id", "")), {})
		result.attack += int(potion.get("attack", 0))
		result.defense += int(potion.get("defense", 0))
		result.health += int(potion.get("health", 0))
		result.critical += float(potion.get("critical", 0.0))
	for id: Variant in data.get("creed", {}):
		var rank: int = int(data.creed[id])
		var vow: Dictionary = catalog.creed.get(str(id), {})
		if rank <= 0 or vow.is_empty():
			continue
		result.attack += int(vow.get("attack", 0)) * rank
		result.defense += int(vow.get("defense", 0)) * rank
		result.health += int(vow.get("health", 0)) * rank
		result.critical += float(vow.get("critical", 0.0)) * float(rank)
		result.skill_power += float(vow.get("skill_power", 0.0)) * float(rank)
	result.attack += data.collection.size() + data.item_collection.size() * 2
	return result

func item_by_uid(uid: int) -> Dictionary:
	for item: Dictionary in data.items:
		if item.uid == uid:
			return item
	return {}

func switch_class(id: String) -> bool:
	if not catalog.classes.has(id) or id == data.class_id:
		return false
	var next: Dictionary = data.duplicate(true)
	next.class_id = id
	next.equipment.erase("weapon")
	for item: Dictionary in next.items:
		if catalog.items[item.definition]["class"] == id:
			next.equipment.weapon = item.uid
			break
	return _commit(next, "Classe alterada: " + str(catalog.classes[id].name))

func equip(uid: int) -> bool:
	var item: Dictionary = item_by_uid(uid)
	if item.is_empty():
		return false
	var definition: Dictionary = catalog.items[item.definition]
	if definition["class"] != "" and definition["class"] != data.class_id:
		message.emit("Esta arma pertence à outra classe.")
		return false
	var next: Dictionary = data.duplicate(true)
	next.equipment[definition.slot] = uid
	var ok: bool = _commit(next, str(definition.name) + " equipado.")
	if ok and str(definition.slot) == "armor":
		tutorial_event("equip_armor")
	return ok

func enhance(uid: int) -> bool:
	var item: Dictionary = item_by_uid(uid)
	if item.is_empty() or item.enhancement >= 7:
		return false
	var cost: int = 80 + int(item.enhancement) * 40
	if data.gold < cost or data.materials < 1:
		message.emit("Melhoria exige %d ouro e 1 minério." % cost)
		return false
	var next: Dictionary = data.duplicate(true)
	next.gold -= cost
	next.materials -= 1
	for instance: Dictionary in next.items:
		if instance.uid == uid:
			instance.enhancement += 1
	var ok: bool = _commit(next, "Equipamento melhorado com sucesso.")
	if ok:
		tutorial_event("enhance")
	return ok

func register_item(uid: int) -> bool:
	var item: Dictionary = item_by_uid(uid)
	if item.is_empty() or data.item_collection.has(item.definition) or data.equipment.values().has(uid):
		message.emit("Use um item não equipado e ainda não registrado.")
		return false
	var next: Dictionary = data.duplicate(true)
	next.item_collection.append(item.definition)
	for i: int in range(next.items.size() - 1, -1, -1):
		if next.items[i].uid == uid:
			next.items.remove_at(i)
	next.quest.collected += 1
	_sync_quest(next)
	return _commit(next, "Item consumido pela coleção. +2 ataque permanente.")

func reward_enemy(boss: bool = false, archetype: String = "", elite: bool = false) -> bool:
	var enemy_id: String = archetype if not archetype.is_empty() and catalog.enemies.has(archetype) else ("boss" if boss else "raider")
	var definition: Dictionary = catalog.enemy(enemy_id)
	var gold: int = int(definition.get("gold", 45))
	var materials: int = int(definition.get("materials", 1))
	var xp: int = int(definition.get("xp", 35))
	var next: Dictionary = data.duplicate(true)
	next.gold += gold
	next.materials += materials
	next.kills += 1
	next.quest.kills += 1
	if boss:
		next.quest.bosses += 1
	if elite:
		next.quest.elites = int(next.quest.get("elites", 0)) + 1
		next.elites = int(next.get("elites", 0)) + 1
	for id: String in catalog.side_contracts:
		var bounty: Dictionary = catalog.side_contracts[id]
		if str(bounty.get("archetype", "")) != enemy_id:
			continue
		var progress: Dictionary = next.side_contracts.get(id, {"kills": 0, "claimed": false}).duplicate()
		if bool(progress.get("claimed", false)):
			continue
		progress.kills = int(progress.get("kills", 0)) + 1
		next.side_contracts[id] = progress
	_sync_quest(next)
	var level_before: int = int(next.classes[next.class_id].level)
	_gain_xp(next, xp)
	var level_text: String = _level_up_text(level_before, next)
	var mastery_before: int = int(proficiency().get("level", 1))
	_gain_proficiency(next, int(definition.get("proficiency_xp", 6)))
	var mastery_text: String = _proficiency_text(mastery_before, next)
	var loot_text: String = ""
	if boss or rng.randf() < float(definition.get("drop_chance", 0.35)):
		var id: String = _roll_loot(definition, str(next.class_id))
		if not id.is_empty():
			if next.items.size() < catalog.bag_capacity:
				_add_item(next, id)
				loot_text = " · %s recolhido" % str(catalog.items[id].name)
			else:
				var overflow: int = int(definition.get("overflow_gold", 35))
				next.gold += overflow
				loot_text = " · bolsa cheia: +%d ouro" % overflow
	var rune_text: String = ""
	var rune_pool: Array = definition.get("rune_pool", [])
	if boss and not rune_pool.is_empty():
		var rune_id: String = str(rune_pool[rng.randi_range(0, rune_pool.size() - 1)])
		next.runes[rune_id] = int(next.runes.get(rune_id, 0)) + 1
		rune_text = " · runa %s" % str(catalog.runes[rune_id].name)
	var ok: bool = _commit(next, "+%d XP%s%s%s%s" % [xp, level_text, loot_text, rune_text, mastery_text])
	if ok:
		tutorial_event("train_combat")
	return ok

func claim_quest() -> bool:
	var active: String = str(data.active_quest)
	var definition: Dictionary = catalog.quest(active)
	if definition.is_empty():
		return false
	var key: String = _objective_key(str(definition.get("objective", "kills")))
	var target: int = int(definition.get("target", 5))
	if int(data.quest.get(key, 0)) < target or bool(data.quest.get("claimed", false)):
		return false
	var gold: int = int(definition.get("reward_gold", 500))
	var tickets: int = int(definition.get("reward_tickets", 10))
	var xp: int = int(definition.get("reward_xp", 180))
	var next: Dictionary = data.duplicate(true)
	next.quest.claimed = true
	_sync_quest(next)
	next.gold += gold
	next.tickets += tickets
	var level_before: int = int(next.classes[next.class_id].level)
	_gain_xp(next, xp)
	var level_text: String = _level_up_text(level_before, next)
	var next_id: String = str(definition.get("next", ""))
	if catalog.quests.has(next_id):
		next.active_quest = next_id
		next.quest = _new_quest(next_id)
		next.quests[next_id] = next.quest
		_sync_quest(next)
	var text: String = "Contrato concluído: +%d ouro, +%d invocações, +%d XP%s." % [gold, tickets, xp, level_text]
	if catalog.quests.has(next_id):
		text += " Novo contrato: %s." % str(catalog.quest(next_id).get("title", next_id))
		var brief: String = str(catalog.quest(next_id).get("brief", ""))
		if not brief.is_empty():
			text += "\n" + brief
	else:
		text += " Prólogo concluído — a região está livre."
	return _commit(next, text)

func claim_side_contract(id: String) -> bool:
	if not catalog.side_contracts.has(id):
		return false
	var definition: Dictionary = catalog.side_contracts[id]
	var progress: Dictionary = data.side_contracts.get(id, {"kills": 0, "claimed": false})
	if bool(progress.get("claimed", false)) or int(progress.get("kills", 0)) < int(definition.get("target", 1)):
		return false
	var gold: int = int(definition.get("reward_gold", 0))
	var materials: int = int(definition.get("reward_materials", 0))
	var xp: int = int(definition.get("reward_xp", 0))
	var next: Dictionary = data.duplicate(true)
	next.side_contracts[id] = {"kills": int(progress.get("kills", 0)), "claimed": true}
	next.gold += gold
	next.materials += materials
	var level_before: int = int(next.classes[next.class_id].level)
	_gain_xp(next, xp)
	var level_text: String = _level_up_text(level_before, next)
	return _commit(next, "Contrato secundário concluído: +%d ouro, +%d materiais, +%d XP%s." % [gold, materials, xp, level_text])

func claim_arena_clear() -> bool:
	var next: Dictionary = data.duplicate(true)
	next.arena_clears = int(next.get("arena_clears", 0)) + 1
	return _commit(next, "Arena das Cinzas concluída pela %dª vez." % int(next.arena_clears))

func story_seen(id: String) -> bool:
	return bool(data.get("story", {}).get(id, false))

func mark_story(id: String) -> bool:
	if not catalog.story.has(id) or story_seen(id):
		return false
	var definition: Dictionary = catalog.story[id]
	var next: Dictionary = data.duplicate(true)
	var story: Dictionary = next.get("story", {})
	story[id] = true
	next.story = story
	return _commit(next, "%s registrado na crônica." % str(definition.get("title", id)))

func milestone_value(definition: Dictionary) -> int:
	match str(definition.get("kind", "")):
		"arena":
			return int(data.get("arena_clears", 0))
		"elite":
			return int(data.get("elites", 0))
		"level":
			return int(data.get("classes", {}).get(data.get("class_id", ""), {}).get("level", 1))
		"kills":
			return int(data.get("kills", 0))
	return 0

func claim_milestone(id: String) -> bool:
	if not catalog.milestones.has(id):
		return false
	var definition: Dictionary = catalog.milestones[id]
	var progress: Dictionary = data.milestones.get(id, {})
	if bool(progress.get("claimed", false)) or milestone_value(definition) < int(definition.get("target", 1)):
		return false
	var next: Dictionary = data.duplicate(true)
	next.milestones[id] = {"claimed": true}
	var gold: int = int(definition.get("reward_gold", 0))
	var materials: int = int(definition.get("reward_materials", 0))
	var xp: int = int(definition.get("reward_xp", 0))
	next.gold += gold
	next.materials += materials
	_gain_xp(next, xp)
	return _commit(next, "Meta cumprida: %s. +%d ouro, +%d materiais, +%d XP." % [str(definition.get("title", id)), gold, materials, xp])

func summon(kind: String, amount: int = 1) -> Array[String]:
	var results: Array[String] = []
	if kind not in ["mount", "style"] or amount not in [1, 10] or data.tickets < amount * catalog.summon_cost:
		message.emit("Invocações insuficientes. Conclua contratos para obter mais.")
		return results
	var next: Dictionary = data.duplicate(true)
	next.tickets -= amount * catalog.summon_cost
	for i: int in amount:
		var rarity: int = catalog.weighted_index(catalog.summon_weights, rng)
		var pool: Array[String] = catalog.pool(kind, rarity)
		var id: String = pool[rng.randi_range(0, pool.size() - 1)]
		_add_contract(next, id)
		results.append(id)
	if not _commit(next, "%d contrato(s) invocado(s). Primeiras cópias registradas." % amount):
		results.clear()
	return results

func combine(kind: String, rarity: int) -> Dictionary:
	if kind not in ["mount", "style"] or rarity < 0 or rarity >= 5:
		return {}
	var pool: Array[String] = catalog.pool(kind, rarity)
	var available: int = 0
	for id: String in pool:
		available += int(data.contracts.get(id, 0)) - (1 if data.active_contracts.get(kind) == id else 0)
	if available < 4:
		message.emit("Separe 4 cópias da mesma raridade. A cópia equipada fica protegida.")
		return {}
	var next: Dictionary = data.duplicate(true)
	var remaining: int = 4
	for id: String in pool:
		var protected: int = 1 if next.active_contracts.get(kind) == id else 0
		var take: int = mini(int(next.contracts.get(id, 0)) - protected, remaining)
		if take > 0:
			next.contracts[id] -= take
			remaining -= take
			if next.contracts[id] == 0:
				next.contracts.erase(id)
	var key: String = "%s:%d" % [kind, rarity]
	var failures: int = int(next.combine_failures.get(key, 0))
	var guaranteed: bool = failures >= catalog.guarantee_failures[rarity]
	var promoted: bool = guaranteed or rng.randi_range(1, 10000) <= catalog.promotion_weights[rarity]
	next.combine_failures[key] = 0 if promoted else failures + 1
	var output: Array[String] = catalog.pool(kind, rarity + 1 if promoted else rarity)
	var result_id: String = output[rng.randi_range(0, output.size() - 1)]
	_add_contract(next, result_id)
	if not _commit(next, "Promoção%s: %s" % [" garantida" if guaranteed else "" , catalog.contracts[result_id].name] if promoted else "Mesma raridade. Falha registrada na garantia."):
		return {}
	return {"id": result_id, "promoted": promoted, "guaranteed": guaranteed}

func equip_contract(id: String) -> bool:
	if not data.contracts.has(id):
		return false
	var next: Dictionary = data.duplicate(true)
	next.active_contracts[catalog.contracts[id].kind] = id
	return _commit(next, str(catalog.contracts[id].name) + " ativado.")

func mount_id() -> String:
	return str(data.active_contracts.get("mount", ""))

func mount_name() -> String:
	var id: String = mount_id()
	if id.is_empty() or not catalog.contracts.has(id):
		return ""
	return str(catalog.contracts[id].name)

func mount_ride_speed() -> float:
	var id: String = mount_id()
	if id.is_empty() or not catalog.contracts.has(id):
		return 0.0
	return float(catalog.contracts[id].get("ride_speed", 0.0))

func equip_rune(id: String) -> bool:
	if not catalog.runes.has(id) or int(data.runes.get(id, 0)) <= 0:
		return false
	if not is_unlocked("runes"):
		message.emit("Runas desbloqueiam no nível 55. Continue a progressão da classe ativa.")
		return false
	if data.equipped_runes.has(id):
		return false
	if data.equipped_runes.size() >= catalog.rune_slots:
		message.emit("Todos os espaços de runa estão ocupados. Desequipe uma runa antes.")
		return false
	var next: Dictionary = data.duplicate(true)
	next.equipped_runes.append(id)
	return _commit(next, str(catalog.runes[id].name) + " equipada.")

func unequip_rune(id: String) -> bool:
	if not data.equipped_runes.has(id):
		return false
	var next: Dictionary = data.duplicate(true)
	next.equipped_runes.erase(id)
	return _commit(next, str(catalog.runes[id].name) + " guardada.")

func brew_elixir(id: String) -> bool:
	if not catalog.alchemy.has(id):
		return false
	if not is_unlocked("alchemy"):
		message.emit("Alquimia desbloqueia no nível 55. Continue a progressão da classe ativa.")
		return false
	var recipe: Dictionary = catalog.alchemy[id]
	var gold: int = int(recipe.get("gold", 0))
	var materials: int = int(recipe.get("materials", 0))
	if data.gold < gold or data.materials < materials:
		message.emit("%s exige %d ouro e %d minérios." % [str(recipe.name), gold, materials])
		return false
	var next: Dictionary = data.duplicate(true)
	next.gold -= gold
	next.materials -= materials
	next.alchemy = {"id": id, "until": int(Time.get_unix_time_from_system()) + int(recipe.get("duration", 300))}
	return _commit(next, "%s preparado e bebido." % str(recipe.name))

func buy_potion(id: String, amount: int = 1) -> bool:
	if not catalog.potions.has(id) or amount <= 0:
		return false
	var definition: Dictionary = catalog.potions[id]
	var gold: int = int(definition.get("gold", 0)) * amount
	if data.gold < gold:
		message.emit("%s exige %d ouro." % [str(definition.name), gold])
		return false
	var next: Dictionary = data.duplicate(true)
	next.gold -= gold
	next.potions[id] = int(next.potions.get(id, 0)) + amount
	var ok: bool = _commit(next, "%s ×%d adquirida." % [str(definition.name), amount])
	if ok:
		tutorial_event("buy_potion")
	return ok

func drink_potion(id: String) -> Dictionary:
	if not catalog.potions.has(id):
		return {}
	var count: int = int(data.get("potions", {}).get(id, 0))
	if count <= 0:
		message.emit("Você não possui %s." % str(catalog.potions[id].name))
		return {}
	var definition: Dictionary = catalog.potions[id]
	var heal: int = int(definition.get("heal", 0))
	var duration: int = int(definition.get("duration", 0))
	var next: Dictionary = data.duplicate(true)
	if count <= 1:
		next.potions.erase(id)
	else:
		next.potions[id] = count - 1
	if duration > 0:
		next.potion_buff = {"id": id, "until": int(Time.get_unix_time_from_system()) + duration}
	if not _commit(next, "%s bebida." % str(definition.name)):
		return {}
	return {"id": id, "heal": heal, "buff": duration > 0}

func upgrade_creed(id: String) -> bool:
	if not catalog.creed.has(id):
		return false
	var definition: Dictionary = catalog.creed[id]
	var rank: int = int(data.get("creed", {}).get(id, 0))
	var max_rank: int = int(definition.get("max_rank", 5))
	if rank >= max_rank:
		message.emit("%s já alcançou o grau máximo." % str(definition.name))
		return false
	var unlock_level: int = int(definition.get("unlock_level", 1))
	if int(progress().level) < unlock_level:
		message.emit("%s desbloqueia no nível %d." % [str(definition.name), unlock_level])
		return false
	var gold: int = int(definition.get("gold", 0)) * (rank + 1)
	var materials: int = int(definition.get("materials", 0)) * (rank + 1)
	if data.gold < gold or data.materials < materials:
		message.emit("%s grau %d exige %d ouro e %d minérios." % [str(definition.name), rank + 1, gold, materials])
		return false
	var next: Dictionary = data.duplicate(true)
	next.creed[id] = rank + 1
	next.gold -= gold
	next.materials -= materials
	return _commit(next, "%s fortalecido ao grau %d." % [str(definition.name), rank + 1])

func upgrade_skill(id: String) -> bool:
	if not catalog.skills.has(id) or not skill_learned(id):
		if catalog.skills.has(id):
			message.emit("Aprenda a habilidade antes de elevá-la.")
		return false
	var definition: Dictionary = catalog.skills[id]
	var rank: int = skill_rank(id)
	var max_rank: int = int(definition.get("max_rank", 5))
	if rank >= max_rank:
		message.emit("%s já alcançou o grau máximo." % str(definition.name))
		return false
	var unlock_level: int = int(definition.get("unlock_level", 1))
	if int(progress().level) < unlock_level:
		message.emit("%s desbloqueia no nível %d." % [str(definition.name), unlock_level])
		return false
	var gold: int = int(definition.get("gold", 0)) * rank
	var materials: int = int(definition.get("materials", 0)) * rank
	if data.gold < gold or data.materials < materials:
		message.emit("%s grau %d exige %d ouro e %d minérios." % [str(definition.name), rank + 1, gold, materials])
		return false
	var next: Dictionary = data.duplicate(true)
	if not next.has("skills"):
		next.skills = {}
	next.skills[id] = rank + 1
	next.gold -= gold
	next.materials -= materials
	return _commit(next, "%s elevada ao grau %d." % [str(definition.name), rank + 1])

func craft(recipe_id: String) -> bool:
	if not catalog.crafting.has(recipe_id):
		return false
	var recipe: Dictionary = catalog.crafting[recipe_id]
	var unlock_level: int = int(recipe.get("unlock_level", 1))
	if int(progress().level) < unlock_level:
		message.emit("%s desbloqueia no nível %d." % [str(recipe.name), unlock_level])
		return false
	if data.items.size() >= catalog.bag_capacity:
		message.emit("Bolsa cheia. Libere espaço antes de forjar.")
		return false
	var gold: int = int(recipe.get("gold", 0))
	var materials: int = int(recipe.get("materials", 0))
	if data.gold < gold or data.materials < materials:
		message.emit("%s exige %d ouro e %d minérios." % [str(recipe.name), gold, materials])
		return false
	var next: Dictionary = data.duplicate(true)
	next.gold -= gold
	next.materials -= materials
	_add_item(next, str(recipe.get("item", "")))
	return _commit(next, "%s concluída." % str(recipe.name))

func refine(uid: int) -> bool:
	var item: Dictionary = item_by_uid(uid)
	if item.is_empty():
		return false
	var rank: int = int(item.get("refinement", 0))
	if rank >= catalog.refine_max:
		message.emit("O item já está no refinamento máximo.")
		return false
	var gold: int = catalog.refine_gold * (rank + 1)
	var materials: int = catalog.refine_materials * (rank + 1)
	if data.gold < gold or data.materials < materials:
		message.emit("Refinar exige %d ouro e %d minérios." % [gold, materials])
		return false
	var next: Dictionary = data.duplicate(true)
	for row: Dictionary in next.items:
		if int(row.uid) == uid:
			row.refinement = rank + 1
			break
	next.gold -= gold
	next.materials -= materials
	return _commit(next, "%s refinada ao grau %d." % [str(catalog.items[item.definition].name), rank + 1])

func set_position(position: Vector3) -> void:
	data.position = position

func save_now() -> bool:
	return _commit(data.duplicate(true), "Progresso salvo.")

func _new_quest(id: String) -> Dictionary:
	return {"id": id, "kills": 0, "bosses": 0, "elites": 0, "collected": 0, "claimed": false, "status": "active"}

func _repair_claimed_chain(snapshot: Dictionary) -> bool:
	var changed: bool = false
	var guard: int = 0
	while guard <= catalog.quests.size():
		guard += 1
		var active: String = str(snapshot.get("active_quest", ""))
		var row: Variant = snapshot.get("quest", {})
		if not row is Dictionary or not bool(row.get("claimed", false)):
			return changed
		var next_id: String = str(catalog.quest(active).get("next", ""))
		if next_id.is_empty() or not catalog.quests.has(next_id):
			return changed
		if not snapshot.get("quests", {}) is Dictionary:
			return changed
		if not snapshot.quests.has(next_id):
			snapshot.quests[next_id] = _new_quest(next_id)
		snapshot.active_quest = next_id
		snapshot.quest = snapshot.quests[next_id]
		changed = true
	return changed

func _quest_target(id: String = "") -> int:
	return int(catalog.quest(id).get("target", 5))

func _objective_key(objective: String) -> String:
	match objective:
		"boss", "bosses":
			return "bosses"
		"elite", "elites":
			return "elites"
		"collection", "collect":
			return "collected"
		_:
			return "kills"

func _quest_status(snapshot: Dictionary, id: String) -> String:
	var row: Dictionary = snapshot.quests.get(id, {})
	if bool(row.get("claimed", false)):
		return "claimed"
	var definition: Dictionary = catalog.quest(id)
	var key: String = _objective_key(str(definition.get("objective", "kills")))
	return "completed" if int(row.get(key, 0)) >= int(definition.get("target", 5)) else "active"

func _sync_quest(snapshot: Dictionary) -> void:
	var id: String = str(snapshot.active_quest)
	snapshot.quest.id = id
	snapshot.quests[id] = snapshot.quest
	snapshot.quest.status = _quest_status(snapshot, id)

func _roll_loot(definition: Dictionary, class_id: String) -> String:
	var by_class: Variant = definition.get("loot_by_class", {})
	if by_class is Dictionary and by_class.has(class_id):
		return str(by_class[class_id])
	var pool: Variant = definition.get("loot", [])
	if pool is Array and not pool.is_empty():
		return str(pool[rng.randi_range(0, pool.size() - 1)])
	return ""

func _add_item(snapshot: Dictionary, id: String) -> void:
	snapshot.items.append({"uid": snapshot.next_item_id, "definition": id, "enhancement": 0})
	snapshot.next_item_id += 1

func _add_contract(snapshot: Dictionary, id: String) -> void:
	snapshot.contracts[id] = int(snapshot.contracts.get(id, 0)) + 1
	if not snapshot.collection.has(id):
		snapshot.collection.append(id)

func _gain_xp(snapshot: Dictionary, amount: int) -> void:
	var state: Dictionary = snapshot.classes[snapshot.class_id]
	state.xp += amount
	while state.xp >= catalog.xp_required(state.level):
		state.xp -= catalog.xp_required(state.level)
		state.level += 1

func _level_up_text(before: int, snapshot: Dictionary) -> String:
	var after: int = int(snapshot.classes[snapshot.class_id].level)
	if after <= before:
		return ""
	var gained: int = after - before
	return " · nível %d (+%d ponto%s)" % [after, gained, "" if gained == 1 else "s"]

func _gain_proficiency(snapshot: Dictionary, amount: int) -> void:
	var rows: Dictionary = snapshot.get("proficiency", {})
	if not rows.get(snapshot.class_id) is Dictionary:
		rows[snapshot.class_id] = {"level": 1, "xp": 0}
	var row: Dictionary = rows[snapshot.class_id]
	row.xp += amount
	while row.xp >= proficiency_required(int(row.level)):
		row.xp -= proficiency_required(int(row.level))
		row.level += 1
	snapshot.proficiency = rows

func _proficiency_text(before: int, snapshot: Dictionary) -> String:
	var rows: Dictionary = snapshot.get("proficiency", {})
	var row: Variant = rows.get(snapshot.class_id, {})
	var after: int = int(row.get("level", 1)) if row is Dictionary else 1
	if after <= before:
		return ""
	return " · proficiência %d" % after

func _commit(next: Dictionary, text: String) -> bool:
	next.rng_state = rng.state
	var candidate: WorldState = WorldState.from_snapshot(world.to_snapshot())
	var active_quest: String = str(next.get("active_quest", catalog.main_quest_id))
	if candidate == null or not candidate.update_from_legacy(next, active_quest, _quest_target(active_quest)) or not candidate.validate():
		rng.state = data.rng_state
		message.emit("Estado inválido. Operação cancelada.")
		return false
	candidate.record("commit", text)
	if persistence_enabled:
		var error: Error = store.write(candidate.to_snapshot())
		if error != OK:
			rng.state = data.rng_state
			message.emit("Não foi possível salvar. Operação cancelada (erro %d)." % error)
			return false
	world = candidate
	data = next
	changed.emit()
	message.emit(text)
	return true

func tutorial_state() -> Dictionary:
	var row: Variant = data.get("tutorial", {"step": 7, "done": true})
	return row if row is Dictionary else {"step": 7, "done": true}

func tutorial_active() -> bool:
	return not bool(tutorial_state().get("done", true))

func tutorial_step() -> Dictionary:
	if not tutorial_active():
		return {}
	var step: int = clampi(int(tutorial_state().get("step", 0)), 0, TUTORIAL_STEPS.size() - 1)
	return TUTORIAL_STEPS[step]

func tutorial_event(event_id: String) -> bool:
	if not tutorial_active():
		return false
	var step: Dictionary = tutorial_step()
	var expected: String = str(step.get("id", ""))
	var matches: bool = event_id == expected or (expected == "return_iara" and event_id == "talk_iara") or (expected == "talk_iara" and event_id == "talk_iara")
	if not matches:
		return false
	var next: Dictionary = data.duplicate(true)
	var index: int = int(tutorial_state().get("step", 0)) + 1
	next.gold += int(step.get("reward", 0))
	next.tutorial = {"step": index, "done": index >= TUTORIAL_STEPS.size()}
	var text: String = "Tutorial concluído! +%d ouro. A missão principal foi liberada." % int(step.get("reward", 0)) if index >= TUTORIAL_STEPS.size() else "Passo concluído! +%d ouro." % int(step.get("reward", 0))
	if not _commit(next, text):
		return false
	tutorial_advanced.emit(index)
	return true

func skip_tutorial() -> bool:
	if not tutorial_active():
		return false
	var next: Dictionary = data.duplicate(true)
	next.tutorial = {"step": TUTORIAL_STEPS.size(), "done": true, "skipped": true}
	return _commit(next, "Tutorial pulado. Boa jornada!")
