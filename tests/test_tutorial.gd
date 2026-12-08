extends SceneTree
const CATALOG: GameCatalog = preload("res://features/progression/game_catalog.tres")
var checks: int = 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func check(c: bool, d: String) -> void:
	checks += 1
	if not c:
		failures.append(d)
		printerr("FAIL: " + d)
func run() -> void:
	var state: CampaignState = CampaignState.new(CATALOG)
	state.persistence_enabled = false
	check(state.tutorial_active() and int(state.tutorial_state().step) == 0, "new character starts tutorial")
	check(not state.tutorial_event("buy_potion"), "out-of-order event ignored")
	var gold0: int = int(state.data.gold)
	check(state.tutorial_event("talk_iara"), "step 1 talk iara")
	check(int(state.data.gold) == gold0 + 20, "step reward paid")
	check(state.buy_potion("potion_health"), "step 2 buy potion")
	check(int(state.tutorial_state().step) == 2, "advanced to equip step")
	var armor_uid: int = 0
	for item: Dictionary in state.data.items:
		if str(CATALOG.items[item.definition].slot) == "armor":
			armor_uid = int(item.uid)
	check(state.equip(armor_uid), "step 3 equip armor")
	check(state.enhance(armor_uid), "step 4 enhance")
	check(int(state.tutorial_state().step) == 4, "advanced to skill step")
	check(state.tutorial_event("learn_skill"), "step 5 learn skill")
	check(state.reward_enemy(false, "raider"), "step 6 train combat kill")
	check(state.tutorial_event("talk_iara"), "step 7 return to iara")
	check(not state.tutorial_active() and bool(state.tutorial_state().done), "tutorial done")
	# personagem antigo sem chave tutorial: não forçado
	var old: CampaignState = CampaignState.new(CATALOG)
	old.persistence_enabled = false
	old.data.erase("tutorial")
	check(not old.tutorial_active(), "legacy character not forced into tutorial")
	# pular
	var skipper: CampaignState = CampaignState.new(CATALOG)
	skipper.persistence_enabled = false
	check(skipper.skip_tutorial() and not skipper.tutorial_active(), "skip tutorial works")
	print("TUTORIAL TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
