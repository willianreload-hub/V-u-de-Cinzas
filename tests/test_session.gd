extends SceneTree

var checks: int = 0
var failures: int = 0
var change_count: int = 0
var message_count: int = 0
var summon_count: int = 0
var combine_count: int = 0
var reject_count: int = 0
const CampaignViewModel = preload("res://features/progression/campaign_view.gd")
var catalog: GameCatalog = preload("res://features/progression/game_catalog.tres")

func _init() -> void:
	call_deferred("run")

func check(condition: bool, name: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + name)

func make_session() -> GameSession:
	var session: GameSession = GameSession.new(catalog, false)
	session.state.rng.seed = 90210
	session.state.data.rng_state = session.state.rng.state
	return session

func _on_changed() -> void:
	change_count += 1

func _on_message(_text: String) -> void:
	message_count += 1

func _on_summon(_results: Array) -> void:
	summon_count += 1

func _on_combine(_result: Dictionary) -> void:
	combine_count += 1

func _on_reject(_command: String) -> void:
	reject_count += 1

func run() -> void:
	var session: GameSession = make_session()
	session.changed.connect(_on_changed)
	session.message.connect(_on_message)
	session.summon_finished.connect(_on_summon)
	session.combine_finished.connect(_on_combine)
	session.command_rejected.connect(_on_reject)
	check(session.equip(1), "session equips item")
	check(change_count == 1 and message_count == 1, "session forwards changed and message")
	check(session.switch_class("ranger"), "session switches class")
	check(session.state.world.validate(), "session keeps world valid")
	var before: Dictionary = session.state.data.duplicate(true)
	check(not session.equip(1) and session.state.data == before, "session rejects wrong class atomically")
	check(reject_count == 1 and message_count >= 3, "session emits rejection and message")
	check(session.enhance(1), "session enhances item")
	check(session.state.data.gold == 420 and session.state.data.materials == 4, "session command mutates wallet")
	session.state.data.tickets = 10
	check(session.summon("mount", 10).size() == 10, "session summons ten")
	check(summon_count == 1 and session.state.data.tickets == 0, "session emits summon event")
	before = session.state.data.duplicate(true)
	check(session.summon("bad", 1).is_empty() and session.state.data == before, "session rejects invalid summon")
	check(reject_count == 2, "invalid summon emits rejection")
	session.state.data.contracts = {"mount_0": 4}
	session.state.data.active_contracts = {}
	session.state.data.combine_failures["mount:0"] = catalog.guarantee_failures[0]
	var combined: Dictionary = session.combine("mount", 0)
	check(combined.get("guaranteed", false) and combine_count == 1, "session emits combine event")
	check(session.view().runes.size() == catalog.runes.size() and session.view().rune_slots == catalog.rune_slots, "view projects rune catalog")
	check(not session.equip_rune("rune_ember") and reject_count == 3, "session rejects unowned rune")
	check(session.view().alchemy.size() == catalog.alchemy.size() and not session.view().alchemy_unlocked, "view projects alchemy catalog")
	check(not session.brew_elixir("elixir_ember") and reject_count == 4, "session rejects locked alchemy")
	check(session.view().creed.size() == catalog.creed.size(), "view projects creed catalog")
	check(not session.upgrade_creed("credo_unknown") and reject_count == 5, "session rejects unknown creed")
	check(session.view().crafting.size() == catalog.crafting.size(), "view projects crafting catalog")
	check(not session.craft("recipe_unknown") and reject_count == 6, "session rejects unknown recipe")
	check(not session.refine(999) and reject_count == 7, "session rejects unknown item refine")
	check(session.view().skills.size() == 8 and str(session.view().skills[0].id) == "ran_eclipse", "view projects class skills")
	check(not session.upgrade_skill("skill_unknown") and reject_count == 8, "session rejects unknown skill")
	check(session.learn_skill("ran_eclipse") and session.upgrade_skill("ran_eclipse") and int(session.state.data.skills.ran_eclipse) == 2, "session learns and upgrades skill rank")
	session.state.data.classes.ranger.level = 2
	check(session.available_points() == 2, "session exposes available points")
	check(session.allocate_attribute("strength"), "session allocates attribute")
	check(session.state.data.classes.ranger.attributes.strength == 1, "session persists attribute")
	check(session.stats().attack > 0, "session exposes derived stats")
	var view: CampaignViewModel = session.view()
	check(view.class_id == "ranger" and view.class_title == "Patrulheiro", "view projects active class")
	check(view.gold == session.state.data.gold and view.tickets == session.state.data.tickets and view.materials == session.state.data.materials, "view projects wallet")
	check(view.level == session.state.progress().level and view.xp_required == catalog.xp_required(view.level), "view projects progression")
	check(int(view.attributes.get("strength", 0)) == 1 and view.available_points == session.available_points(), "view projects attributes and points")
	check(view.classes.size() == catalog.classes.size() and view.items.size() == catalog.items.size() and view.contracts.size() == catalog.contracts.size(), "view projects catalog options")
	check(view.attack == session.stats().attack and view.defense == session.stats().defense and view.health == session.stats().health, "view projects derived stats")
	check(view.proficiency_level == 1 and view.proficiency_required_xp == session.state.proficiency_required(1), "view projects proficiency")
	check(view.owned_items.size() == session.state.data.items.size() and view.bag_count == view.owned_items.size(), "view projects owned item instances")
	var equipped_count: int = 0
	for row: Dictionary in view.owned_items:
		if bool(row.equipped):
			equipped_count += 1
	check(equipped_count == session.state.data.equipment.size(), "view marks equipped instances")
	var contract_row: Dictionary = {}
	for row: Dictionary in view.contracts:
		if int(row.count) > 0:
			contract_row = row
			break
	check(not contract_row.is_empty() and int(contract_row.count) == int(session.state.data.contracts.get(str(contract_row.id), 0)), "view projects contract counts")
	check(session.equip_contract(str(contract_row.id)), "session equips counted contract")
	var active_found: bool = false
	for row: Dictionary in session.view().contracts:
		if bool(row.active) and str(row.id) == str(contract_row.id):
			active_found = true
	check(active_found, "view projects active contract")
	check(not view.claim_enabled and view.quest_target == int(catalog.quest().target), "view projects quest gate")
	check(session.save_now(), "session saves without persistence")
	check(session.state.is_unlocked("runes") == false, "session exposes unlock gate")
	change_count = 0
	session.new_campaign()
	check(change_count == 1 and session.state.data.gold == 500, "session starts new campaign with event")
	var fresh: CampaignViewModel = session.view()
	check(fresh.class_id == "vanguard" and fresh.gold == 500 and fresh.quest_progress == 0 and fresh.quest_id == catalog.main_quest_id, "new campaign refreshes view")
	print("SESSION TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
