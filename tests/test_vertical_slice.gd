extends SceneTree

const CATALOG: GameCatalog = preload("res://features/progression/game_catalog.tres")
const SAVE_PATH: String = "user://test_vertical_slice.save"

var checks: int = 0
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func run() -> void:
	var cleanup: SaveRepository = SaveRepository.new()
	cleanup.path = SAVE_PATH
	cleanup.erase()

	var account: AccountState = AccountState.new(CATALOG, SAVE_PATH)
	check(account.load_account(), "fresh isolated account loads")
	check(account.create_character("Teste Cinza", "vanguard"), "account creates the starter hero")
	if not account.has_characters():
		cleanup.erase()
		_finish()
		return
	check(account.active_character_id() == "c1", "new hero becomes active")

	var session: GameSession = GameSession.new(CATALOG, true, SAVE_PATH)
	check(session.start_or_resume(), "campaign loads the account snapshot")
	check(session.state.data.class_id == "vanguard", "campaign uses the selected hero class")
	check(session.state.data.active_quest == CATALOG.main_quest_id, "campaign begins the catalog starter quest")

	var before_gold: int = session.state.data.gold
	var before_materials: int = session.state.data.materials
	var before_kills: int = session.state.data.kills
	check(session.reward_enemy(), "starter enemy reward commits")
	check(session.state.data.gold > before_gold, "enemy reward increases gold")
	check(session.state.data.materials > before_materials, "enemy reward increases materials")
	check(session.state.data.kills == before_kills + 1, "enemy reward advances kill progress")

	var resumed: GameSession = GameSession.new(CATALOG, true, SAVE_PATH)
	check(resumed.start_or_resume(), "fresh campaign instance resumes the committed save")
	check(resumed.state.data.class_id == "vanguard", "resumed campaign retains class")
	check(resumed.state.data.gold == session.state.data.gold, "resumed campaign retains gold")
	check(resumed.state.data.materials == session.state.data.materials, "resumed campaign retains materials")
	check(resumed.state.data.kills == session.state.data.kills, "resumed campaign retains kill progress")

	var reloaded_account: AccountState = AccountState.new(CATALOG, SAVE_PATH)
	check(reloaded_account.load_account(), "account can reopen a campaign-written snapshot")
	check(reloaded_account.active_character_id() == "c1", "account keeps the same active hero")
	var slots: Array[Dictionary] = reloaded_account.slots()
	check(not slots.is_empty() and str(slots[0].get("name", "")) == "Teste Cinza", "account retains the hero name")
	check(int(slots[0].get("level", 0)) >= 1, "account retains a valid class level")

	var erase_error: Error = cleanup.erase()
	check(erase_error == OK, "isolated test save and backups are removed")
	_finish()

func _finish() -> void:
	print("VERTICAL SLICE TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
