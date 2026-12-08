class_name CampaignView
extends RefCounted

var class_id: String = ""
var class_title: String = ""
var character_name: String = ""
var level: int = 1
var xp_current: int = 0
var xp_required: int = 1
var gold: int = 0
var tickets: int = 0
var materials: int = 0
var attack: int = 0
var defense: int = 0
var health: int = 0
var skill_name: String = ""
var quest_id: String = ""
var quest_title: String = ""
var quest_text: String = ""
var quest_objective: String = "kills"
var quest_target: int = 0
var quest_progress: int = 0
var quest_step: int = 1
var quest_total: int = 0
var quest_claimed: bool = false
var claim_enabled: bool = false
var travel_target: String = "field"
var travel_label: String = "Seguir para as ruínas"
var classes: Array[Dictionary] = []
var contracts: Array[Dictionary] = []
var side_contracts: Array[Dictionary] = []
var milestones: Array[Dictionary] = []
var arena_clears: int = 0
var items: Array[Dictionary] = []
var owned_items: Array[Dictionary] = []
var item_collection: Array[String] = []
var active_contracts: Dictionary = {}
var combine_failures: Dictionary = {}
var guarantee_failures: PackedInt32Array = PackedInt32Array()
var summon_cost: int = 1
var bag_capacity: int = 0
var bag_count: int = 0
var collection_contracts: int = 0
var collection_items: int = 0
var total_contracts: int = 0
var total_items: int = 0
var collection_contract_bonus: int = 0
var collection_item_bonus: int = 0
var campaign_complete: bool = false
var story: Dictionary = {}
var prologue_title: String = ""
var prologue_text: String = ""
var prologue_action: String = "Despertar"
var prologue_seen: bool = false
var epilogue_title: String = ""
var epilogue_text: String = ""
var epilogue_action: String = "Encerrar a crônica"
var epilogue_seen: bool = false
var chapters: Array[Dictionary] = []
var attributes: Dictionary = {}
var available_points: int = 0
var proficiency_level: int = 1
var proficiency_xp: int = 0
var proficiency_required_xp: int = 0
var runes: Array[Dictionary] = []
var equipped_runes: Array[String] = []
var rune_slots: int = 0
var runes_unlocked: bool = false
var runes_unlock_level: int = 55
var alchemy: Array[Dictionary] = []
var alchemy_unlocked: bool = false
var alchemy_unlock_level: int = 55
var elixir_id: String = ""
var elixir_until: int = 0
var potions: Array[Dictionary] = []
var potion_buff_id: String = ""
var potion_buff_until: int = 0
var creed: Array[Dictionary] = []
var crafting: Array[Dictionary] = []
var skills: Array[Dictionary] = []
var refine_max: int = 5
var tutorial_active: bool = false
var tutorial_title: String = ""
var tutorial_text: String = ""
var tutorial_npc: String = ""
var npc_stories: Array[Dictionary] = []
var presentation_id: String = "masculine"
var appearance_tint: String = "cobre"

static func build(state: CampaignState) -> CampaignView:
	var view: CampaignView = CampaignView.new()
	if state == null:
		return view
	var catalog: GameCatalog = state.catalog
	var data: Dictionary = state.data
	var progress: Dictionary = state.progress()
	var stats: Dictionary = state.stats()
	view.class_id = str(data.class_id)
	for npc_id: String in catalog.npcs:
		var npc: Dictionary = catalog.npcs[npc_id]
		view.npc_stories.append({"name": str(npc.get("name", npc_id)), "title": str(npc.get("title", "")), "story": str(npc.get("story", ""))})
	view.tutorial_active = state.tutorial_active()
	if view.tutorial_active:
		var step: Dictionary = state.tutorial_step()
		view.tutorial_title = str(step.get("title", ""))
		view.tutorial_text = str(step.get("text", ""))
		view.tutorial_npc = str(step.get("npc", ""))
	var class_definition: Dictionary = catalog.classes.get(view.class_id, {})
	view.class_title = str(class_definition.get("name", view.class_id))
	if state.world != null:
		view.character_name = str(state.world.character().get("name", ""))
		view.presentation_id = str(state.world.character().get("presentation_id", "masculine"))
		view.appearance_tint = str(state.world.character().get("appearance_tint", data.get("appearance_tint", "cobre")))
	view.level = int(progress.get("level", 1))
	view.xp_current = int(progress.get("xp", 0))
	view.xp_required = catalog.xp_required(view.level)
	view.attributes = progress.get("attributes", AttributeRules.empty()).duplicate(true)
	view.available_points = int(AttributeRules.available_points(view.level, view.attributes))
	var mastery: Dictionary = state.proficiency()
	view.proficiency_level = int(mastery.get("level", 1))
	view.proficiency_xp = int(mastery.get("xp", 0))
	view.proficiency_required_xp = state.proficiency_required(view.proficiency_level)
	view.rune_slots = catalog.rune_slots
	view.runes_unlock_level = int(AttributeRules.UNLOCK_LEVELS.get("runes", 55))
	view.runes_unlocked = view.level >= view.runes_unlock_level
	view.equipped_runes.assign(data.get("equipped_runes", []))
	for id: String in catalog.runes:
		var rune: Dictionary = catalog.runes[id]
		view.runes.append({
			"id": id,
			"name": str(rune.get("name", id)),
			"rarity": int(rune.get("rarity", 0)),
			"description": str(rune.get("description", "")),
			"count": int(data.get("runes", {}).get(id, 0)),
			"equipped": view.equipped_runes.has(id)
		})
	view.alchemy_unlock_level = int(AttributeRules.UNLOCK_LEVELS.get("alchemy", 55))
	view.alchemy_unlocked = view.level >= view.alchemy_unlock_level
	var active_elixir: Dictionary = data.get("alchemy", {})
	view.elixir_id = str(active_elixir.get("id", ""))
	view.elixir_until = int(active_elixir.get("until", 0))
	var now: int = int(Time.get_unix_time_from_system())
	for id: String in catalog.alchemy:
		var recipe: Dictionary = catalog.alchemy[id]
		view.alchemy.append({
			"id": id,
			"name": str(recipe.get("name", id)),
			"description": str(recipe.get("description", "")),
			"gold": int(recipe.get("gold", 0)),
			"materials": int(recipe.get("materials", 0)),
			"duration": int(recipe.get("duration", 300)),
			"active": view.elixir_id == id and view.elixir_until > now
		})
	for id: String in catalog.creed:
		var vow: Dictionary = catalog.creed[id]
		var rank: int = int(data.get("creed", {}).get(id, 0))
		var max_rank: int = int(vow.get("max_rank", 5))
		var unlock_level: int = int(vow.get("unlock_level", 1))
		view.creed.append({
			"id": id,
			"name": str(vow.get("name", id)),
			"description": str(vow.get("description", "")),
			"unlock_level": unlock_level,
			"max_rank": max_rank,
			"rank": rank,
			"gold": int(vow.get("gold", 0)) * (rank + 1),
			"materials": int(vow.get("materials", 0)) * (rank + 1),
			"unlocked": view.level >= unlock_level,
			"maxed": rank >= max_rank
		})
	var active_buff: Dictionary = data.get("potion_buff", {})
	view.potion_buff_id = str(active_buff.get("id", ""))
	view.potion_buff_until = int(active_buff.get("until", 0))
	for id: String in catalog.potions:
		var potion: Dictionary = catalog.potions[id]
		view.potions.append({
			"id": id,
			"name": str(potion.get("name", id)),
			"description": str(potion.get("description", "")),
			"gold": int(potion.get("gold", 0)),
			"heal": int(potion.get("heal", 0)),
			"duration": int(potion.get("duration", 0)),
			"attack": int(potion.get("attack", 0)),
			"defense": int(potion.get("defense", 0)),
			"health": int(potion.get("health", 0)),
			"icon": {"potion_health": "pocao_vida", "potion_health_grand": "pocao_vida", "potion_fury": "pocao_forca", "potion_bulwark": "pocao_vigor"}.get(id, str(potion.get("icon", "crystal"))),
			"count": int(data.get("potions", {}).get(id, 0)),
			"active": view.potion_buff_id == id and view.potion_buff_until > now
		})
	for id: String in catalog.crafting:
		var recipe: Dictionary = catalog.crafting[id]
		var unlock: int = int(recipe.get("unlock_level", 1))
		var output: Dictionary = catalog.items.get(str(recipe.get("item", "")), {})
		view.crafting.append({
			"id": id,
			"name": str(recipe.get("name", id)),
			"item": str(output.get("name", recipe.get("item", ""))),
			"icon": str(output.get("icon", "sword")),
			"gold": int(recipe.get("gold", 0)),
			"materials": int(recipe.get("materials", 0)),
			"unlock_level": unlock,
			"unlocked": view.level >= unlock
		})
	view.refine_max = catalog.refine_max
	for row: Dictionary in state.skills_for_class():
		var id: String = str(row.id)
		var definition: Dictionary = row.definition
		var rank: int = state.skill_rank(id)
		var max_rank: int = int(definition.get("max_rank", 5))
		var unlock_level: int = int(definition.get("unlock_level", 1))
		view.skills.append({
			"id": id,
			"name": str(definition.get("name", id)),
			"description": str(definition.get("description", "")),
			"slot": int(definition.get("slot", 1)),
			"unlock_level": unlock_level,
			"unlocked": view.level >= unlock_level,
			"rank": rank,
			"max_rank": max_rank,
			"maxed": rank >= max_rank,
			"factor": state.skill_factor(id),
			"cooldown": float(definition.get("cooldown", 0.0)),
			"type": str(definition.get("type", "strike")),
			"icon": str(definition.get("icon", "skill")),
			"gold": int(definition.get("gold", 0)) * maxi(1, rank),
			"materials": int(definition.get("materials", 0)) * maxi(1, rank),
			"rarity": int(definition.get("rarity", 0)),
			"rarity_name": CampaignState.SKILL_RARITY_NAMES[clampi(int(definition.get("rarity", 0)), 0, 3)],
			"acquire": str(definition.get("acquire", "buy")),
			"buy_gold": int(definition.get("buy_gold", 0)),
			"craft_materials": int(definition.get("craft_materials", 0)),
			"quest": str(definition.get("quest", "")),
			"learned": state.skill_learned(id),
			"equipped": state.skill_loadout().has(id)
		})
	view.gold = int(data.gold)
	view.tickets = int(data.tickets)
	view.materials = int(data.materials)
	view.attack = int(stats.get("attack", 0))
	view.defense = int(stats.get("defense", 0))
	view.health = int(stats.get("health", 0))
	view.skill_name = str(class_definition.get("skill_name", ""))
	view.quest_id = str(data.get("active_quest", catalog.main_quest_id))
	var quest: Dictionary = catalog.quest(view.quest_id)
	view.quest_objective = str(quest.get("objective", "kills"))
	view.quest_title = str(quest.get("title", "Contrato"))
	view.quest_target = int(quest.get("target", 5))
	view.quest_progress = mini(view.quest_target, int(data.quest.get(_objective_key(view.quest_objective), 0)))
	var claimed: bool = bool(data.quest.get("claimed", false))
	view.quest_claimed = claimed
	view.claim_enabled = view.quest_progress >= view.quest_target and not claimed
	view.quest_total = catalog.quests.size()
	var claimed_count: int = 0
	for id: Variant in data.quests:
		if bool(data.quests[id].get("claimed", false)):
			claimed_count += 1
	view.quest_step = mini(claimed_count + 1, maxi(1, view.quest_total))
	view.campaign_complete = claimed_count >= view.quest_total
	view.story = data.get("story", {}).duplicate(true)
	var prologue: Dictionary = catalog.story.get("prologue", {})
	view.prologue_title = str(prologue.get("title", "Prólogo"))
	view.prologue_text = str(prologue.get("text", ""))
	view.prologue_action = str(prologue.get("action", "Despertar"))
	view.prologue_seen = bool(view.story.get("prologue", false))
	var epilogue: Dictionary = catalog.story.get("epilogue", {})
	view.epilogue_title = str(epilogue.get("title", "Epílogo"))
	view.epilogue_text = str(epilogue.get("text", ""))
	view.epilogue_action = str(epilogue.get("action", "Encerrar a crônica"))
	view.epilogue_seen = bool(view.story.get("epilogue", false))
	var chapter_index: int = 0
	for id: String in catalog.quests:
		chapter_index += 1
		var chapter: Dictionary = catalog.quests[id]
		var chapter_row: Dictionary = data.quests.get(id, {})
		var chapter_claimed: bool = bool(chapter_row.get("claimed", false))
		var chapter_current: bool = id == view.quest_id
		var status: String = "claimed" if chapter_claimed else ("current" if chapter_current else "locked")
		var chapter_key: String = _objective_key(str(chapter.get("objective", "kills")))
		view.chapters.append({
			"id": id,
			"index": chapter_index,
			"title": str(chapter.get("title", id)),
			"speaker": str(chapter.get("speaker", "")),
			"brief": str(chapter.get("brief", "")),
			"status": status,
			"progress": mini(int(chapter.get("target", 1)), int(chapter_row.get(chapter_key, 0))),
			"target": int(chapter.get("target", 1))
		})
	view.travel_target = str(quest.get("travel", "field"))
	view.travel_label = str(quest.get("travel_label", "Seguir para as ruínas"))
	if claimed:
		view.quest_text = str(quest.get("claimed_text", "Contrato concluído."))
		view.travel_target = "home"
		view.travel_label = "Voltar ao pouso"
	else:
		view.quest_text = "%s\n%d / %d %s\nRecompensa: %d ouro + %d selos" % [str(quest.get("description", "")), view.quest_progress, view.quest_target, _objective_label(view.quest_objective), int(quest.get("reward_gold", 500)), int(quest.get("reward_tickets", 10))]
	for id: String in catalog.classes:
		var definition: Dictionary = catalog.classes[id]
		view.classes.append({
			"id": id,
			"name": str(definition.get("name", id)),
			"description": str(definition.get("description", ""))
		})
	view.collection_contracts = data.collection.size()
	view.collection_items = data.item_collection.size()
	view.total_contracts = catalog.contracts.size()
	view.total_items = catalog.items.size()
	for id: String in catalog.side_contracts:
		var bounty: Dictionary = catalog.side_contracts[id]
		var bounty_progress: Dictionary = data.side_contracts.get(id, {})
		var giver_row: Variant = catalog.npcs.get(str(bounty.get("npc", "")), {})
		var kills: int = int(bounty_progress.get("kills", 0))
		var bounty_claimed: bool = bool(bounty_progress.get("claimed", false))
		view.side_contracts.append({
			"id": id,
			"title": str(bounty.get("title", id)),
			"description": str(bounty.get("description", "")),
			"giver": str(giver_row.get("name", "")) if giver_row is Dictionary else "",
			"kills": mini(kills, int(bounty.get("target", 1))),
			"target": int(bounty.get("target", 1)),
			"claimed": bounty_claimed,
			"claimable": kills >= int(bounty.get("target", 1)) and not bounty_claimed,
			"reward_gold": int(bounty.get("reward_gold", 0)),
			"reward_materials": int(bounty.get("reward_materials", 0))
		})
	view.arena_clears = int(data.get("arena_clears", 0))
	for id: String in catalog.milestones:
		var milestone: Dictionary = catalog.milestones[id]
		var milestone_progress: Dictionary = data.milestones.get(id, {})
		var value: int = state.milestone_value(milestone)
		var milestone_claimed: bool = bool(milestone_progress.get("claimed", false))
		view.milestones.append({
			"id": id,
			"title": str(milestone.get("title", id)),
			"description": str(milestone.get("description", "")),
			"value": mini(value, int(milestone.get("target", 1))),
			"target": int(milestone.get("target", 1)),
			"claimed": milestone_claimed,
			"claimable": value >= int(milestone.get("target", 1)) and not milestone_claimed,
			"reward_gold": int(milestone.get("reward_gold", 0)),
			"reward_materials": int(milestone.get("reward_materials", 0))
		})
	view.collection_contract_bonus = view.collection_contracts
	view.collection_item_bonus = view.collection_items * 2
	view.bag_capacity = catalog.bag_capacity
	view.bag_count = data.items.size()
	view.summon_cost = catalog.summon_cost
	view.guarantee_failures = catalog.guarantee_failures
	view.combine_failures = data.combine_failures.duplicate(true)
	view.active_contracts = data.active_contracts.duplicate(true)
	view.item_collection.assign(data.item_collection)
	for instance: Dictionary in data.items:
		var item_definition: Dictionary = catalog.items[instance.definition]
		var refinement: int = int(instance.get("refinement", 0))
		view.owned_items.append({
			"uid": int(instance.uid),
			"definition": str(instance.definition),
			"name": str(item_definition.get("name", instance.definition)),
			"slot": str(item_definition.get("slot", "armor")),
			"class_id": str(item_definition.get("class", "")),
			"rarity": int(item_definition.get("rarity", 0)),
			"attack": int(item_definition.get("attack", 0)) + (int(instance.enhancement) * 2 if item_definition.get("slot", "armor") == "weapon" else 0),
			"defense": int(item_definition.get("defense", 0)) + (int(instance.enhancement) if item_definition.get("slot", "armor") == "armor" else 0),
			"enhancement": int(instance.enhancement),
			"refinement": refinement,
			"refine_gold": catalog.refine_gold * (refinement + 1),
			"refine_materials": catalog.refine_materials * (refinement + 1),
			"refine_maxed": refinement >= catalog.refine_max,
			"icon": str(item_definition.get("icon", "armor")),
			"equipped": data.equipment.values().has(instance.uid)
		})
	for id: String in catalog.contracts:
		var definition: Dictionary = catalog.contracts[id]
		view.contracts.append({
			"id": id,
			"name": str(definition.get("name", id)),
			"kind": str(definition.get("kind", "mount")),
			"rarity": int(definition.get("rarity", 0)),
			"attack": int(definition.get("attack", 0)),
			"health": int(definition.get("health", 0)),
			"icon": str(definition.get("icon", "mount")),
			"count": int(data.contracts.get(id, 0)),
			"active": data.active_contracts.get(definition.get("kind", "mount")) == id,
			"found": data.collection.has(id)
		})
	for id: String in catalog.items:
		var definition: Dictionary = catalog.items[id]
		view.items.append({
			"id": id,
			"name": str(definition.get("name", id)),
			"found": data.item_collection.has(id)
		})
	return view

static func _objective_key(objective: String) -> String:
	match objective:
		"boss", "bosses":
			return "bosses"
		"elite", "elites":
			return "elites"
		"collection", "collect":
			return "collected"
		_:
			return "kills"

static func _objective_label(objective: String) -> String:
	match objective:
		"boss", "bosses":
			return "guardiões derrotados"
		"elite", "elites":
			return "elites derrotados"
		"collection", "collect":
			return "relíquias registradas"
		_:
			return "derrotados"
