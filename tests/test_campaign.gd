extends SceneTree

var checks: int = 0
var failures: int = 0
var catalog: GameCatalog = preload("res://features/progression/game_catalog.tres")

func _init() -> void:
	call_deferred("run")

func check(condition: bool, name: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + name)

func make_state() -> CampaignState:
	var state: CampaignState = CampaignState.new(catalog)
	state.persistence_enabled = false
	state.rng.seed = 73512
	state.data.rng_state = state.rng.state
	return state

func run() -> void:
	var state: CampaignState = make_state()
	var starter: Dictionary = catalog.starter
	var quest_definition: Dictionary = catalog.quest()
	check(state.data.class_id == str(starter.class_id), "starter class comes from catalog")
	check(state.data.gold == int(starter.gold) and state.data.tickets == int(starter.tickets) and state.data.materials == int(starter.materials), "starter wallet comes from catalog")
	check(state.data.items.size() == starter.items.size(), "starter items come from catalog")
	check(int(quest_definition.target) == 5 and not state.data.quest.claimed, "quest definition comes from catalog")
	check(catalog.quests.size() == 8 and str(quest_definition.next) == "main_02", "catalog exposes eight-contract chain")
	check(catalog.skills.size() == 16, "catalog exposes sixteen class skills")
	var effect_skills: int = 0
	for id: String in catalog.skills:
		if not (catalog.skills[id].get("effect", {}) as Dictionary).is_empty():
			effect_skills += 1
	check(effect_skills == 16, "every class skill carries a combat effect")
	var elite: Dictionary = catalog.enemy("elite_raider")
	check(bool(elite.get("elite", false)) and not (elite.get("resistances", {}) as Dictionary).is_empty(), "elite archetype exposes resistances")
	check(str((elite.get("effect", {}) as Dictionary).get("kind", "")) == "burn", "elite applies a burn effect")
	var boss_phases: Array = catalog.enemy("boss").get("phases", [])
	check(boss_phases.size() == 2 and float(boss_phases[0].get("at", 1.0)) > float(boss_phases[1].get("at", 1.0)), "boss archetype exposes descending phases")
	check(float((catalog.enemy("boss").get("resistances", {}) as Dictionary).get("stun", 1.0)) < 1.0, "boss resists stun")
	check(state.data.active_quest == catalog.main_quest_id and state.data.quests.size() == 1, "campaign starts on first contract")
	var raider: Dictionary = catalog.enemy("raider")
	var raider_state: CampaignState = make_state()
	var raider_gold: int = raider_state.data.gold
	check(raider_state.reward_enemy(false), "raider reward commits")
	check(raider_state.data.gold == raider_gold + int(raider.gold) and raider_state.data.materials == 5 + int(raider.materials), "raider reward comes from catalog")
	check(raider_state.data.quest.kills == 1, "raider advances catalog quest")
	var boss: Dictionary = catalog.enemy("boss")
	var boss_state: CampaignState = make_state()
	var boss_gold: int = boss_state.data.gold
	check(boss_state.reward_enemy(true), "boss reward commits")
	check(boss_state.data.gold == boss_gold + int(boss.gold) and boss_state.data.materials == 5 + int(boss.materials), "boss reward comes from catalog")
	var full_bag: CampaignState = make_state()
	while full_bag.data.items.size() < full_bag.catalog.bag_capacity:
		full_bag._add_item(full_bag.data, "leather_armor")
	var full_gold: int = full_bag.data.gold
	check(full_bag.reward_enemy(true), "boss reward with full bag commits")
	check(full_bag.data.gold == full_gold + int(boss.gold) + int(boss.overflow_gold), "full bag converts loot to gold")
	check(full_bag.data.items.size() == full_bag.catalog.bag_capacity, "full bag stays at capacity")
	var loot_messages: Array[String] = []
	var loot_state: CampaignState = make_state()
	loot_state.message.connect(func(text: String) -> void: loot_messages.append(text))
	check(loot_state.reward_enemy(true), "boss reward with loot commits")
	check(not loot_messages.is_empty() and loot_messages[-1].contains(str(catalog.items.dusk_sword.name)), "boss drop names the item")
	check(state.validate_snapshot(state.data), "initial snapshot valid")
	var potion_state: CampaignState = make_state()
	var potion_gold: int = potion_state.data.gold
	check(catalog.potions.size() == 4, "catalog exposes four npc potions")
	check(potion_state.buy_potion("potion_health"), "health potion purchase commits")
	check(potion_state.data.gold == potion_gold - int(catalog.potions.potion_health.gold) and int(potion_state.data.potions.potion_health) == 1, "potion purchase spends gold and stocks the bag")
	var potion_world: WorldState = WorldState.from_snapshot(potion_state.world.to_snapshot())
	check(potion_world != null and int(potion_world.to_legacy().potions.potion_health) == 1, "potion stock survives the world snapshot")
	var heal_result: Dictionary = potion_state.drink_potion("potion_health")
	check(int(heal_result.get("heal", 0)) == int(catalog.potions.potion_health.heal) and not potion_state.data.potions.has("potion_health"), "drinking a health potion consumes it and reports healing")
	var fury_attack: int = potion_state.stats().attack
	check(potion_state.buy_potion("potion_fury"), "buff potion purchase commits")
	var fury_result: Dictionary = potion_state.drink_potion("potion_fury")
	check(bool(fury_result.get("buff", false)) and potion_state.stats().attack == fury_attack + int(catalog.potions.potion_fury.attack), "buff potion raises stats while active")
	check(potion_state.validate_snapshot(potion_state.data), "potion state stays valid")
	var fury_view: CampaignView = CampaignView.build(potion_state)
	check(fury_view.potions.size() == 4 and fury_view.potion_buff_id == "potion_fury", "view exposes potion stock and active buff")
	var bad_potions: Dictionary = potion_state.data.duplicate(true)
	bad_potions.potions = {"unknown_potion": 1}
	check(not potion_state.validate_snapshot(bad_potions), "unknown potion rejected")
	check(state.data.items.size() == 3, "initial unique items")
	check(state.equip(1), "equip initial weapon")
	var attack: int = state.stats().attack
	state.equip(1)
	check(state.stats().attack == attack, "equip does not duplicate stats")
	check(state.enhance(1), "enhancement allowed")
	check(state.item_by_uid(1).enhancement == 1, "enhancement tied to uid")
	check(state.data.gold == 420 and state.data.materials == 4, "enhancement consumes costs")
	state.data.gold = 0
	var before: Dictionary = state.data.duplicate(true)
	check(not state.enhance(1) and state.data == before, "insufficient funds atomic")
	check(not state.equip(-1), "invalid item denied")
	check(not state.register_item(1), "equipped item protected from collection")
	check(state.register_item(2) and state.item_by_uid(2).is_empty(), "item collection consumes instance")
	check(state.switch_class("ranger"), "switch to ranged class")
	check(state.world.validate(), "world stays valid after class switch")
	check(state.progress().level == 1, "class xp independent")
	check(not state.equip(1), "wrong weapon class denied")
	for i: int in 5:
		state.reward_enemy()
	check(state.progress().level > 1 and state.data.classes.vanguard.level == 1, "xp stays on active class")
	var claim_gold: int = state.data.gold
	var claim_tickets: int = state.data.tickets
	check(state.claim_quest(), "quest reward once")
	check(state.data.gold == claim_gold + int(quest_definition.reward_gold) and state.data.tickets == claim_tickets + int(quest_definition.reward_tickets), "quest reward comes from catalog")
	check(state.data.active_quest == "main_02" and state.data.quests.main_01.claimed and not state.data.quest.claimed, "first contract advances chain")
	before = state.data.duplicate(true)
	check(not state.claim_quest() and state.data == before, "quest duplicate reward denied")
	var chain: CampaignState = make_state()
	for i: int in 5:
		chain.reward_enemy()
	check(chain.data.quest.kills == 5 and CampaignView.build(chain).claim_enabled, "first contract objective complete")
	check(chain.claim_quest() and chain.data.active_quest == "main_02", "chain advances to relic contract")
	var chain_view: CampaignView = CampaignView.build(chain)
	check(chain_view.quest_step == 2 and chain_view.quest_total == 8, "view projects second contract step")
	check(chain.register_item(2), "relic registered for second contract")
	check(chain.data.quest.collected == 1 and CampaignView.build(chain).claim_enabled, "collection objective complete")
	check(chain.claim_quest() and chain.data.active_quest == "main_03", "chain advances to boss contract")
	check(chain.reward_enemy(true), "boss defeated for third contract")
	check(chain.data.quest.bosses == 1 and CampaignView.build(chain).claim_enabled, "boss objective complete")
	check(chain.claim_quest() and chain.data.active_quest == "main_04" and chain.data.quests.main_03.claimed, "third contract opens the vale")
	for i: int in 8:
		chain.reward_enemy()
	check(chain.data.quest.kills == 8 and CampaignView.build(chain).claim_enabled, "vale objective complete")
	check(chain.claim_quest() and chain.data.active_quest == "main_05", "vale contract opens the crypt")
	var crypt_gold: int = chain.data.gold
	check(chain.reward_enemy(true, "crypt_warden") and chain.data.quest.bosses == 1, "crypt warden advances final contract")
	check(chain.data.gold == crypt_gold + 420, "crypt warden pays its own reward")
	check(chain.claim_quest() and chain.data.quests.main_05.claimed, "crypt contract claimed")
	check(chain.data.active_quest == "main_06", "crypt opens the coast")
	for i: int in 10:
		chain.reward_enemy(false, "echo_raider")
	check(chain.data.quest.kills == 10 and CampaignView.build(chain).claim_enabled, "coast objective complete")
	check(chain.claim_quest() and chain.data.active_quest == "main_07", "coast contract opens the tide hunt")
	for i: int in 2:
		chain.reward_enemy(false, "tide_warden", true)
	check(chain.data.quest.elites == 2 and CampaignView.build(chain).claim_enabled, "elite objective complete")
	check(chain.claim_quest() and chain.data.active_quest == "main_08", "tide hunt opens the lighthouse")
	check(chain.reward_enemy(true, "echo_herald") and chain.data.quest.bosses == 1, "echo herald advances the final contract")
	check(chain.claim_quest() and chain.data.quest.claimed, "lighthouse contract claimed")
	check(chain.data.quests.main_01.claimed and chain.data.quests.main_02.claimed and chain.data.quests.size() == 8, "whole chain recorded")
	chain_view = CampaignView.build(chain)
	check(chain_view.quest_claimed and chain_view.travel_target == "home", "view marks completed contract")
	check(chain_view.campaign_complete and not CampaignView.build(make_state()).campaign_complete, "view reports campaign completion")
	var stale: Dictionary = make_state().data.duplicate(true)
	stale.active_quest = "main_03"
	stale.quest = {"id": "main_03", "kills": 0, "bosses": 1, "collected": 0, "claimed": true, "status": "claimed"}
	stale.quests = {"main_01": {"claimed": true}, "main_02": {"claimed": true}, "main_03": stale.quest}
	check(state._repair_claimed_chain(stale) and stale.active_quest == "main_04" and not bool(stale.quest.claimed), "stale save advances to the vale contract")
	var chain_save: CampaignState = make_state()
	chain_save.store.path = "user://test_campaign_chain.save"
	chain_save.persistence_enabled = true
	for i: int in 5:
		chain_save.reward_enemy()
	check(chain_save.claim_quest(), "chain save first claim persists")
	check(chain_save.register_item(2) and chain_save.claim_quest(), "chain save second claim persists")
	check(chain_save.reward_enemy(true) and chain_save.claim_quest(), "chain save final claim persists")
	var chain_loaded: CampaignState = make_state()
	chain_loaded.store.path = chain_save.store.path
	check(chain_loaded.start_or_resume(), "chain save loads")
	check(chain_loaded.data.active_quest == "main_04" and bool(chain_loaded.data.quests.main_03.claimed), "chain state survives save")
	check(chain_loaded.data.quests.size() == 4 and chain_loaded.world.character().quests.size() == 4, "quest chain persists in world")
	for i: int in 8:
		chain_loaded.reward_enemy()
	check(chain_loaded.claim_quest(), "vale contract resumes after load")
	check(chain_loaded.reward_enemy(true, "crypt_warden") and chain_loaded.claim_quest(), "crypt contract finishes after load")
	for i: int in 10:
		chain_loaded.reward_enemy(false, "echo_raider")
	check(chain_loaded.claim_quest(), "coast contract finishes after load")
	for i: int in 2:
		chain_loaded.reward_enemy(false, "tide_warden", true)
	check(chain_loaded.claim_quest(), "tide hunt finishes after load")
	check(chain_loaded.reward_enemy(true, "echo_herald") and chain_loaded.claim_quest(), "lighthouse contract finishes after load")
	check(CampaignView.build(chain_loaded).campaign_complete, "completion survives save")
	check(catalog.npcs.size() == 6 and catalog.side_contracts.size() == 8, "catalog exposes six npcs and eight bounties")
	check(catalog.npcs.vael.service == "skills" and catalog.npcs.suri.service == "potions" and catalog.npcs.corvo.service == "buffs" and catalog.npcs.iara.service == "missions", "plaza npcs expose their services")
	check(is_equal_approx(catalog.endgame_scale(55), 1.0) and is_equal_approx(catalog.endgame_scale(65), 1.25), "endgame scale grows after level 55")
	check(is_equal_approx(catalog.endgame_scale(1000), 1.0 + catalog.endgame_cap) and is_equal_approx(catalog.endgame_scale(10), 1.0), "endgame scale caps and ignores early levels")
	check(str(catalog.npcs.iara.bounty) == "bounty_ruins" and str(catalog.npcs.orin.bounty) == "bounty_vale" and str(catalog.npcs.mael.bounty) == "bounty_coast", "npcs link to their bounties")
	check(catalog.enemies.has("mini_gatekeeper") and catalog.enemies.has("mini_bonecaller") and catalog.enemies.has("mini_herald"), "catalog exposes three regional mini-bosses")
	check(bool(catalog.enemies.mini_gatekeeper.elite) and not bool(catalog.enemies.mini_gatekeeper.get("boss", false)) and int(catalog.enemies.mini_bonecaller.health) > 350, "mini-bosses use elite stats without boss objectives")
	check(catalog.milestones.size() == 4, "catalog exposes four endgame milestones")
	var meta_state: CampaignState = make_state()
	check(not meta_state.claim_milestone("arena_1") and not meta_state.claim_milestone("unknown"), "milestones require progress and a known id")
	var meta_gold: int = meta_state.data.gold
	check(meta_state.claim_arena_clear() and int(meta_state.data.arena_clears) == 1, "arena clear commits")
	check(meta_state.claim_milestone("arena_1") and meta_state.data.gold == meta_gold + 1200, "arena milestone reward comes from catalog")
	check(not meta_state.claim_milestone("arena_1"), "claimed milestone cannot be claimed twice")
	meta_state.data.classes[meta_state.data.class_id].level = 60
	check(meta_state.claim_milestone("level_60") and bool(meta_state.data.milestones.level_60.claimed), "level milestone claims at sixty")
	for i: int in 25:
		meta_state.reward_enemy(false, "tide_warden", true)
	check(meta_state.data.quest.elites == 25 and int(meta_state.data.elites) == 25 and meta_state.claim_milestone("elites_25"), "elite milestone counts ancestral kills")
	check(bool(meta_state.world.character().milestones.elites_25.claimed) and int(meta_state.world.character().arena_clears) == 1, "endgame progress reaches the world save")
	var story_state: CampaignState = make_state()
	check(catalog.story.has("prologue") and catalog.story.has("epilogue") and catalog.quests.size() == 8, "catalog exposes prologue, epilogue and eight chapters")
	var story_view: CampaignView = CampaignView.build(story_state)
	check(not story_view.prologue_seen and story_view.chapters.size() == 8, "fresh chronicle hides the prologue and lists eight chapters")
	check(str(story_view.chapters[0].status) == "current" and str(story_view.chapters[1].status) == "locked", "chronicle marks the current chapter and seals the rest")
	check(str(catalog.quest("main_02").get("speaker", "")) == "Vigia Iara" and str(catalog.quest("main_02").get("brief", "")).contains("relíquia"), "chapters carry narrator and brief")
	check(not story_state.mark_story("unknown") and story_state.mark_story("prologue"), "story beats require a known id")
	check(story_state.story_seen("prologue") and CampaignView.build(story_state).prologue_seen, "prologue is marked in the view")
	check(not story_state.mark_story("prologue"), "story beat is recorded once")
	check(bool(story_state.world.character().story.prologue), "story beat reaches the world save")
	var complete_view: CampaignView = CampaignView.build(chain)
	check(complete_view.campaign_complete and complete_view.chapters.all(func(row: Dictionary) -> bool: return str(row.status) == "claimed"), "completed chain closes every chapter")
	check(chain.mark_story("epilogue") and CampaignView.build(chain).epilogue_seen, "epilogue is marked after campaign completion")
	var bounty: CampaignState = make_state()
	for i: int in 6:
		bounty.reward_enemy(false, "raider")
	check(int(bounty.data.side_contracts.bounty_ruins.kills) == 6, "bounty tracks matching archetype kills")
	var bounty_view: CampaignView = CampaignView.build(bounty)
	check(bounty_view.side_contracts.size() == 8, "view projects eight side contracts")
	var ruins_row: Dictionary = {}
	for row: Dictionary in bounty_view.side_contracts:
		if str(row.id) == "bounty_ruins":
			ruins_row = row
	check(str(ruins_row.get("giver", "")) == "Vigia Iara" and bool(ruins_row.get("claimable", false)), "view marks a finished bounty as claimable")
	var bounty_gold: int = bounty.data.gold
	var bounty_materials: int = bounty.data.materials
	check(bounty.claim_side_contract("bounty_ruins"), "side contract claim commits")
	check(bounty.data.gold == bounty_gold + 260 and bounty.data.materials == bounty_materials + 2, "side contract reward comes from catalog")
	check(not bounty.claim_side_contract("bounty_ruins") and not bounty.claim_side_contract("bounty_unknown"), "duplicate and unknown side contracts denied")
	check(bool(bounty.world.character().side_contracts.bounty_ruins.claimed), "side contract reaches the world save")
	check(not CampaignView.build(make_state()).side_contracts[0].claimable, "fresh bounty starts unclaimable")
	var hunt: CampaignState = make_state()
	check(hunt.reward_enemy(false, "mini_gatekeeper", true) and int(hunt.data.side_contracts.hunt_gatekeeper.kills) == 1, "mini-boss kill advances its hunt")
	check(int(hunt.data.quest.elites) == 1 and not hunt.data.quest.bosses, "mini-boss counts as elite but not as boss")
	var hunt_gold: int = hunt.data.gold
	check(hunt.claim_side_contract("hunt_gatekeeper") and hunt.data.gold == hunt_gold + 560, "regional hunt pays its catalog reward")
	check(bool(hunt.world.character().side_contracts.hunt_gatekeeper.claimed), "regional hunt reaches the world save")
	var results: Array[String] = state.summon("mount", 10)
	check(results.size() == 10, "batch summon produces ten")
	check(state.data.tickets == 12, "batch summon consumes exact cost")
	check(state.data.collection.size() <= 6, "collection unique per definition")
	check(state.validate_snapshot(state.data), "post reward snapshot valid")
	before = state.data.duplicate(true)
	check(state.summon("bad", 1).is_empty() and state.data == before, "invalid pool rejected")
	check(state.summon("mount", -1).is_empty() and state.data == before, "invalid amount rejected")
	state.data.contracts = {"mount_0": 4}
	state.data.active_contracts = {"mount": "mount_0"}
	check(state.combine("mount", 0).is_empty(), "equipped contract protected")
	state.data.active_contracts = {}
	state.data.combine_failures["mount:0"] = catalog.guarantee_failures[0]
	var output: Dictionary = state.combine("mount", 0)
	check(output.get("guaranteed", false) and output.get("promoted", false), "combine failure guarantee")
	check(state.data.combine_failures["mount:0"] == 0, "guarantee reset on success")
	check(not state.data.contracts.has("mount_0") and state.data.contracts.mount_1 == 1, "four consumed one output")
	state.equip_contract("mount_1")
	attack = state.stats().attack
	state.equip_contract("mount_1")
	check(state.stats().attack == attack, "contract bonus not duplicated")
	check(state.mount_id() == "mount_1" and state.mount_name() == "Corcel da estrada" and is_equal_approx(state.mount_ride_speed(), 0.3), "active mount exposes ride speed")
	state = make_state()
	state.store.path = "user://test_campaign.save"
	state.persistence_enabled = true
	state.data.contracts["mount_1"] = 1
	state.equip_contract("mount_1")
	check(state.summon("style", 10).size() == 10, "persistent summon")
	var loaded: CampaignState = make_state()
	loaded.store.path = state.store.path
	check(loaded.start_or_resume() and loaded.data == state.data, "binary save roundtrip")
	check(loaded.mount_id() == "mount_1" and is_equal_approx(loaded.mount_ride_speed(), 0.3), "mount selection survives save")
	check(loaded.rng.state == state.rng.state, "rng state restored")
	state.data.tickets += 10
	loaded.data.tickets += 10
	check(state.summon("mount", 10) == loaded.summon("mount", 10), "rng sequence resumes deterministically")
	var bad: Dictionary = loaded.data.duplicate(true)
	bad.gold = -1
	check(not loaded.validate_snapshot(bad), "negative wallet rejected")
	bad = loaded.data.duplicate(true)
	bad.items.append(bad.items[0].duplicate())
	check(not loaded.validate_snapshot(bad), "duplicate uid rejected")
	bad = loaded.data.duplicate(true)
	bad.next_item_id = bad.items[0].uid
	check(not loaded.validate_snapshot(bad), "next uid collision rejected")
	bad = loaded.data.duplicate(true)
	bad.version = 999
	check(not loaded.validate_snapshot(bad), "future save version rejected")
	bad = loaded.data.duplicate(true)
	bad.creed = {"credo_unknown": 1}
	check(not loaded.validate_snapshot(bad), "unknown creed rejected")
	bad = loaded.data.duplicate(true)
	bad.creed = {"credo_vigil": 99}
	check(not loaded.validate_snapshot(bad), "creed rank above max rejected")
	bad = loaded.data.duplicate(true)
	bad.skills = {"van_corte": 0}
	check(not loaded.validate_snapshot(bad), "invalid skill rank rejected")
	bad = loaded.data.duplicate(true)
	bad.skills = {"skill_unknown": 1}
	check(not loaded.validate_snapshot(bad), "unknown skill rejected")
	bad = loaded.data.duplicate(true)
	bad.skills = {"van_corte": 99}
	check(not loaded.validate_snapshot(bad), "skill rank above max rejected")
	bad = loaded.data.duplicate(true)
	bad.proficiency = {"vanguard": {"level": 1, "xp": -1}, "ranger": {"level": 1, "xp": 0}}
	check(not loaded.validate_snapshot(bad), "negative proficiency xp rejected")
	bad = loaded.data.duplicate(true)
	bad.items[0].refinement = 99
	check(not loaded.validate_snapshot(bad), "refinement above max rejected")
	bad = loaded.data.duplicate(true)
	bad.items[0].refinement = -1
	check(not loaded.validate_snapshot(bad), "negative refinement rejected")
	state = make_state()
	state.persistence_enabled = true
	state.store.path = "user://directory_that_does_not_exist/failure.save"
	before = state.data.duplicate(true)
	var rng_before: int = state.rng.state
	check(state.summon("mount", 1).is_empty() and state.data == before, "failed save does not charge or grant")
	check(state.rng.state == rng_before, "rng rolls back after save failure")
	state = make_state()
	state.data.classes.vanguard.level = 1000
	state.data.classes.vanguard.xp = 0
	state.data.classes.vanguard.attributes = AttributeRules.empty()
	check(state.validate_snapshot(state.data), "level 1000 accepted")
	check(state.available_points() == 1000, "level grants points")
	check(state.allocate_attribute("strength"), "attribute allocation")
	check(state.data.classes.vanguard.attributes.strength == 1, "attribute persisted")
	check(state.available_points() == 999, "attribute point consumed")
	check(state.stats().attack > 18, "attribute affects derived stats")
	check(float(state.stats().critical) >= float(catalog.classes.vanguard.critical) and float(state.stats().critical_factor) > 1.0, "class critical reaches combat stats")
	check(state.allocate_attribute("intelligence"), "skill attribute allocation")
	check(float(state.stats().skill_power) > 0.0, "intelligence feeds skill power")
	var combat_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	combat_rng.seed = 11
	var critical_hit: Dictionary = CombatMath.strike(100, 10, 1.0, 1.0, 1.5, combat_rng)
	var normal_hit: Dictionary = CombatMath.strike(100, 10, 1.0, 0.0, 1.5, combat_rng)
	check(critical_hit.critical and critical_hit.damage > normal_hit.damage, "critical strikes amplify damage")
	check(not normal_hit.critical and normal_hit.damage == CombatMath.damage(100, 10), "zero critical chance never crits")
	check(float(catalog.classes.ranger.critical) > float(catalog.classes.vanguard.critical) and float(catalog.classes.ranger.attack_interval) > float(catalog.classes.vanguard.attack_interval), "classes differ in combat profile")
	state.data.classes.vanguard.level = 54
	check(not state.is_unlocked("runes"), "runes locked before 55")
	state.data.classes.vanguard.level = 55
	check(state.is_unlocked("runes"), "runes unlocked at 55")
	state.data.runes = {"rune_ember": 2, "rune_gale": 1, "rune_bulwark": 1, "rune_hunt": 1}
	var rune_attack: int = int(state.stats().attack)
	check(not state.equip_rune("rune_missing"), "unknown rune denied")
	check(state.equip_rune("rune_ember") and int(state.stats().attack) == rune_attack + 9, "rune bonus feeds stats")
	check(state.equip_rune("rune_gale") and float(state.stats().attack_speed) >= 0.019, "rune speed bonus feeds stats")
	check(state.equip_rune("rune_bulwark") and state.data.equipped_runes.size() == 3, "three rune slots fill")
	check(not state.equip_rune("rune_hunt") and state.data.equipped_runes.size() == 3, "full rune slots deny new rune")
	check(state.unequip_rune("rune_ember") and not state.data.equipped_runes.has("rune_ember"), "rune unequips")
	var locked_rune: CampaignState = make_state()
	locked_rune.data.runes = {"rune_ember": 1}
	check(not locked_rune.equip_rune("rune_ember"), "rune equip locked below 55")
	var rune_save: CampaignState = make_state()
	rune_save.store.path = "user://test_campaign_runes.save"
	rune_save.persistence_enabled = true
	rune_save.data.classes.vanguard.level = 55
	rune_save.data.runes = {"rune_ember": 1}
	check(rune_save.equip_rune("rune_ember"), "rune save equips")
	var rune_loaded: CampaignState = make_state()
	rune_loaded.store.path = rune_save.store.path
	check(rune_loaded.start_or_resume() and rune_loaded.data.equipped_runes.has("rune_ember") and int(rune_loaded.data.runes.rune_ember) == 1, "rune state survives save")
	var locked_alchemy: CampaignState = make_state()
	check(not locked_alchemy.brew_elixir("elixir_ember"), "alchemy locked below 55")
	var alchemy_state: CampaignState = make_state()
	alchemy_state.data.classes.vanguard.level = 55
	check(not alchemy_state.brew_elixir("elixir_unknown"), "unknown elixir denied")
	var elixir_gold: int = alchemy_state.data.gold
	var elixir_materials: int = alchemy_state.data.materials
	var elixir_attack: int = int(alchemy_state.stats().attack)
	check(alchemy_state.brew_elixir("elixir_ember"), "elixir brewed at 55")
	check(alchemy_state.data.gold == elixir_gold - 200 and alchemy_state.data.materials == elixir_materials - 3, "elixir consumes cost")
	check(int(alchemy_state.stats().attack) == elixir_attack + 12, "elixir buff feeds stats")
	alchemy_state.data.alchemy.until = int(Time.get_unix_time_from_system()) - 1
	check(int(alchemy_state.stats().attack) == elixir_attack, "expired elixir stops buffing")
	alchemy_state.data.gold = 0
	check(not alchemy_state.brew_elixir("elixir_ember"), "elixir cost denied without gold")
	var alchemy_save: CampaignState = make_state()
	alchemy_save.store.path = "user://test_campaign_alchemy.save"
	alchemy_save.persistence_enabled = true
	alchemy_save.data.classes.vanguard.level = 55
	check(alchemy_save.brew_elixir("elixir_bulwark"), "elixir save brews")
	var alchemy_loaded: CampaignState = make_state()
	alchemy_loaded.store.path = alchemy_save.store.path
	check(alchemy_loaded.start_or_resume() and alchemy_loaded.data.alchemy.id == "elixir_bulwark", "elixir state survives save")
	var creed_state: CampaignState = make_state()
	creed_state.data.gold = 5000
	creed_state.data.materials = 50
	var creed_attack: int = int(creed_state.stats().attack)
	check(creed_state.data.creed.is_empty(), "creed starts empty")
	check(not creed_state.upgrade_creed("credo_unknown"), "unknown creed denied")
	check(not creed_state.upgrade_creed("credo_muralha"), "creed blocked below its level")
	check(creed_state.upgrade_creed("credo_vigil"), "creed upgrades at level one")
	check(int(creed_state.data.creed.credo_vigil) == 1 and creed_state.data.gold == 4740 and creed_state.data.materials == 48, "creed consumes scaled cost")
	check(int(creed_state.stats().attack) == creed_attack + 4, "creed feeds attack")
	check(creed_state.upgrade_creed("credo_vigil"), "creed second rank")
	check(int(creed_state.data.creed.credo_vigil) == 2 and creed_state.data.gold == 4220 and creed_state.data.materials == 44, "creed cost grows each rank")
	check(int(creed_state.stats().attack) == creed_attack + 8, "creed rank scales bonus")
	creed_state.data.classes.vanguard.level = 10
	var creed_defense: int = int(creed_state.stats().defense)
	var creed_health: int = int(creed_state.stats().health)
	check(creed_state.upgrade_creed("credo_muralha"), "creed unlocks at its level")
	check(int(creed_state.stats().defense) == creed_defense + 3 and int(creed_state.stats().health) == creed_health + 25, "creed feeds defense and health")
	check(int(CampaignView.build(creed_state).attack) == int(creed_state.stats().attack), "creed bonus reaches the view")
	for i: int in 3:
		check(creed_state.upgrade_creed("credo_vigil"), "creed reaches rank %d" % (i + 3))
	check(int(creed_state.data.creed.credo_vigil) == 5 and not creed_state.upgrade_creed("credo_vigil"), "creed stops at max rank")
	creed_state.data.classes.vanguard.level = 40
	creed_state.data.gold = 0
	var creed_before: Dictionary = creed_state.data.duplicate(true)
	check(not creed_state.upgrade_creed("credo_aurora") and creed_state.data == creed_before, "creed denied without gold")
	var creed_save: CampaignState = make_state()
	creed_save.store.path = "user://test_campaign_creed.save"
	creed_save.persistence_enabled = true
	check(creed_save.upgrade_creed("credo_vigil"), "creed save upgrade")
	var creed_loaded: CampaignState = make_state()
	creed_loaded.store.path = creed_save.store.path
	check(creed_loaded.start_or_resume() and int(creed_loaded.data.creed.credo_vigil) == 1, "creed survives save")
	check(creed_loaded.world.character().creed.credo_vigil == 1, "creed persists in world state")
	check(int(creed_loaded.stats().attack) == int(creed_save.stats().attack), "creed attack survives save")
	var skill_state: CampaignState = make_state()
	skill_state.data.gold = 5000
	skill_state.data.materials = 50
	check(skill_state.skills_for_class().size() == 8 and str(skill_state.skills_for_class()[0].id) == "van_corte", "class exposes eight ordered skills")
	check(skill_state.loadout_skills().is_empty(), "new character starts with only basic attack")
	check(not skill_state.upgrade_skill("van_corte"), "unlearned skill cannot upgrade")
	check(skill_state.learn_skill("van_corte") and skill_state.loadout_skills().size() == 1, "buying first skill learns and equips it")
	check(is_equal_approx(skill_state.skill_factor("van_corte"), 2.4), "skill rank one uses base factor")
	check(not skill_state.upgrade_skill("skill_unknown"), "unknown skill denied")
	check(not skill_state.upgrade_skill("van_onda"), "skill blocked below its level")
	check(skill_state.upgrade_skill("van_corte"), "skill upgrades at level one")
	check(int(skill_state.data.skills.van_corte) == 2 and skill_state.data.gold == 4730 and skill_state.data.materials == 48, "skill consumes scaled cost")
	check(is_equal_approx(skill_state.skill_factor("van_corte"), 2.4 * 1.08), "skill rank raises its factor")
	skill_state.data.classes.vanguard.level = 12
	check(skill_state.learn_skill("van_onda") and skill_state.upgrade_skill("van_onda"), "rare skill bought and upgraded at level 12")
	check(skill_state.skill_factor("van_onda") > 1.7, "rarity multiplier raises damage")
	for i: int in 3:
		check(skill_state.upgrade_skill("van_corte"), "skill reaches rank %d" % (i + 3))
	check(int(skill_state.data.skills.van_corte) == 5 and not skill_state.upgrade_skill("van_corte"), "skill stops at max rank")
	check(CampaignView.build(skill_state).skills.size() == 8 and int(CampaignView.build(skill_state).skills[0].rank) == 5, "view projects skill ranks")
	var skill_save: CampaignState = make_state()
	skill_save.store.path = "user://test_campaign_skills.save"
	skill_save.persistence_enabled = true
	skill_save.data.gold = 5000
	check(skill_save.learn_skill("van_corte") and skill_save.upgrade_skill("van_corte"), "skill save upgrades")
	var skill_loaded: CampaignState = make_state()
	skill_loaded.store.path = skill_save.store.path
	check(skill_loaded.start_or_resume() and int(skill_loaded.data.skills.van_corte) == 2, "skill rank survives save")
	check(skill_loaded.world.character().skills.van_corte == 2, "skill rank persists in world state")
	check(skill_loaded.skill_learned("van_corte") and skill_loaded.loadout_skills().size() == 1, "learned skill and loadout survive save")
	var forge_state: CampaignState = make_state()
	forge_state.data.gold = 5000
	forge_state.data.materials = 50
	var forge_items: int = forge_state.data.items.size()
	check(not forge_state.craft("recipe_unknown"), "unknown recipe denied")
	check(not forge_state.craft("recipe_warden_armor"), "recipe blocked below its level")
	check(forge_state.craft("recipe_iron_sword"), "recipe crafts at level one")
	check(forge_state.data.items.size() == forge_items + 1 and forge_state.data.gold == 4920 and forge_state.data.materials == 48, "craft consumes resources and fills bag")
	check(forge_state.data.items[-1].definition == "iron_sword" and int(forge_state.data.items[-1].enhancement) == 0, "craft output matches recipe")
	var bag_full: CampaignState = make_state()
	while bag_full.data.items.size() < bag_full.catalog.bag_capacity:
		bag_full._add_item(bag_full.data, "leather_armor")
	check(not bag_full.craft("recipe_iron_sword"), "craft denied with full bag")
	var refine_attack: int = int(forge_state.stats().attack)
	check(not forge_state.refine(999), "unknown item refine denied")
	check(forge_state.refine(1), "weapon refines")
	check(int(forge_state.item_by_uid(1).refinement) == 1 and int(forge_state.stats().attack) == refine_attack + 2, "refinement feeds weapon attack")
	check(forge_state.data.gold == 4860 and forge_state.data.materials == 46, "refine consumes scaled cost")
	for i: int in 4:
		check(forge_state.refine(1), "weapon refinement rank %d" % (i + 2))
	check(int(forge_state.item_by_uid(1).refinement) == 5 and not forge_state.refine(1), "refinement stops at max")
	check(int(forge_state.stats().attack) == refine_attack + 10, "max refinement adds attack")
	check(CampaignView.build(forge_state).crafting.size() == forge_state.catalog.crafting.size(), "view projects recipes")
	check(int(CampaignView.build(forge_state).owned_items[0].refinement) == 5, "view projects refinement")
	var forge_save: CampaignState = make_state()
	forge_save.store.path = "user://test_campaign_forge.save"
	forge_save.persistence_enabled = true
	check(forge_save.craft("recipe_ash_bow") and forge_save.refine(1), "forge save writes")
	var forge_loaded: CampaignState = make_state()
	forge_loaded.store.path = forge_save.store.path
	check(forge_loaded.start_or_resume(), "forge save loads")
	check(int(forge_loaded.item_by_uid(1).refinement) == 1 and forge_loaded.data.items.size() == forge_save.data.items.size(), "refinement survives save")
	check(forge_loaded.world.character().items[0].refinement == 1, "refinement persists in world state")
	var mastery_state: CampaignState = make_state()
	var mastery_messages: Array[String] = []
	mastery_state.message.connect(func(text: String) -> void: mastery_messages.append(text))
	check(mastery_state.proficiency().level == 1 and mastery_state.proficiency().xp == 0, "proficiency starts at one")
	check(mastery_state.proficiency_required(1) == 40, "proficiency curve base")
	var mastery_attack: int = int(mastery_state.stats().attack)
	for i: int in 5:
		mastery_state.reward_enemy()
	check(mastery_state.proficiency().level == 2 and mastery_state.proficiency().xp == 0, "five raiders raise proficiency")
	check(int(mastery_state.stats().attack) == mastery_attack + 6 + 1, "proficiency adds attack")
	check(mastery_messages.any(func(text: String) -> bool: return text.contains("proficiência 2")), "proficiency level message")
	check(CampaignView.build(mastery_state).proficiency_level == 2, "view projects proficiency")
	check(mastery_state.switch_class("ranger") and mastery_state.proficiency().level == 1, "proficiency independent per class")
	check(mastery_state.switch_class("vanguard") and mastery_state.proficiency().level == 2, "proficiency restored on class return")
	var mastery_save: CampaignState = make_state()
	mastery_save.store.path = "user://test_campaign_mastery.save"
	mastery_save.persistence_enabled = true
	for i: int in 5:
		mastery_save.reward_enemy()
	var mastery_loaded: CampaignState = make_state()
	mastery_loaded.store.path = mastery_save.store.path
	check(mastery_loaded.start_or_resume() and mastery_loaded.proficiency().level == 2, "proficiency survives save")
	check(int(mastery_loaded.stats().attack) == int(mastery_save.stats().attack), "proficiency attack survives save")
	check(mastery_loaded.world.character().proficiency.vanguard.level == 2, "proficiency persists in world state")
	var level_state: CampaignState = make_state()
	var level_messages: Array[String] = []
	level_state.message.connect(func(text: String) -> void: level_messages.append(text))
	level_state.data.classes.vanguard.xp = level_state.catalog.xp_required(1) - 1
	check(level_state.reward_enemy() and level_state.progress().level == 2, "reward crosses level up")
	check(level_messages.any(func(text: String) -> bool: return text.contains("nível 2")), "level up message reports gained point")
	state = make_state()
	check(state.switch_class("ranger") and state.data.equipment.weapon == 2, "class switch selects matching weapon")
	check(state.switch_class("vanguard") and state.data.equipment.weapon == 1, "class switch restores matching weapon")
	for path: String in ["user://test_campaign.save", "user://test_campaign.save.bak", "user://test_campaign.save.tmp", "user://test_campaign.save.bak.1", "user://test_campaign.save.bak.2", "user://test_campaign.save.bak.3", "user://test_campaign_chain.save", "user://test_campaign_chain.save.bak", "user://test_campaign_chain.save.tmp", "user://test_campaign_chain.save.bak.1", "user://test_campaign_chain.save.bak.2", "user://test_campaign_chain.save.bak.3", "user://test_campaign_runes.save", "user://test_campaign_runes.save.bak", "user://test_campaign_runes.save.tmp", "user://test_campaign_runes.save.bak.1", "user://test_campaign_runes.save.bak.2", "user://test_campaign_runes.save.bak.3", "user://test_campaign_alchemy.save", "user://test_campaign_alchemy.save.bak", "user://test_campaign_alchemy.save.tmp", "user://test_campaign_alchemy.save.bak.1", "user://test_campaign_alchemy.save.bak.2", "user://test_campaign_alchemy.save.bak.3", "user://test_campaign_mastery.save", "user://test_campaign_mastery.save.bak", "user://test_campaign_mastery.save.tmp", "user://test_campaign_mastery.save.bak.1", "user://test_campaign_mastery.save.bak.2", "user://test_campaign_mastery.save.bak.3", "user://test_campaign_creed.save", "user://test_campaign_creed.save.bak", "user://test_campaign_creed.save.tmp", "user://test_campaign_creed.save.bak.1", "user://test_campaign_creed.save.bak.2", "user://test_campaign_creed.save.bak.3", "user://test_campaign_skills.save", "user://test_campaign_skills.save.bak", "user://test_campaign_skills.save.tmp", "user://test_campaign_skills.save.bak.1", "user://test_campaign_skills.save.bak.2", "user://test_campaign_skills.save.bak.3", "user://test_campaign_forge.save", "user://test_campaign_forge.save.bak", "user://test_campaign_forge.save.tmp", "user://test_campaign_forge.save.bak.1", "user://test_campaign_forge.save.bak.2", "user://test_campaign_forge.save.bak.3"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("CAMPAIGN TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
