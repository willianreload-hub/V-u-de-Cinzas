class_name GameSession
extends RefCounted

signal changed
signal message(text: String)
signal command_rejected(command: String)
signal summon_finished(results: Array)
signal combine_finished(result: Dictionary)
signal potion_used(result: Dictionary)

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")

var catalog: GameCatalog
var state: CampaignState

func _init(definitions: GameCatalog, persistence: bool = true, save_path: String = "") -> void:
	catalog = definitions
	state = CampaignState.new(definitions)
	state.persistence_enabled = persistence
	if not save_path.is_empty():
		state.store.path = save_path
	state.changed.connect(_on_state_changed)
	state.message.connect(_on_state_message)

func start_or_resume() -> bool:
	return state.start_or_resume()

func new_campaign() -> void:
	state.new_campaign()
	changed.emit()

func set_persistence_enabled(enabled: bool) -> void:
	state.persistence_enabled = enabled

func allocate_attribute(attribute_id: String) -> bool:
	if not state.allocate_attribute(attribute_id):
		return _reject("allocate_attribute")
	return true

func switch_class(id: String) -> bool:
	if not state.switch_class(id):
		return _reject("switch_class")
	return true

func equip(uid: int) -> bool:
	if not state.equip(uid):
		return _reject("equip")
	return true

func enhance(uid: int) -> bool:
	if not state.enhance(uid):
		return _reject("enhance")
	return true

func register_item(uid: int) -> bool:
	if not state.register_item(uid):
		return _reject("register_item")
	return true

func reward_enemy(boss: bool = false, archetype: String = "", elite: bool = false) -> bool:
	if not state.reward_enemy(boss, archetype, elite):
		return _reject("reward_enemy")
	return true

func claim_quest() -> bool:
	if not state.claim_quest():
		return _reject("claim_quest")
	return true

func claim_side_contract(id: String) -> bool:
	if not state.claim_side_contract(id):
		return _reject("claim_side_contract")
	return true

func claim_arena_clear() -> bool:
	if not state.claim_arena_clear():
		return _reject("claim_arena_clear")
	return true

func claim_milestone(id: String) -> bool:
	if not state.claim_milestone(id):
		return _reject("claim_milestone")
	return true

func mark_story(id: String) -> bool:
	if not state.mark_story(id):
		return _reject("mark_story")
	return true

func summon(kind: String, amount: int = 1) -> Array[String]:
	var results: Array[String] = state.summon(kind, amount)
	if results.is_empty():
		_reject("summon")
	else:
		summon_finished.emit(results)
	return results

func combine(kind: String, rarity: int) -> Dictionary:
	var result: Dictionary = state.combine(kind, rarity)
	if result.is_empty():
		_reject("combine")
	else:
		combine_finished.emit(result)
	return result

func equip_contract(id: String) -> bool:
	if not state.equip_contract(id):
		return _reject("equip_contract")
	return true

func buy_potion(id: String, amount: int = 1) -> bool:
	if not state.buy_potion(id, amount):
		return _reject("buy_potion")
	return true

func drink_potion(id: String) -> Dictionary:
	var result: Dictionary = state.drink_potion(id)
	if result.is_empty():
		_reject("drink_potion")
	else:
		potion_used.emit(result)
	return result

func equip_rune(id: String) -> bool:
	if not state.equip_rune(id):
		return _reject("equip_rune")
	return true

func unequip_rune(id: String) -> bool:
	if not state.unequip_rune(id):
		return _reject("unequip_rune")
	return true

func brew_elixir(id: String) -> bool:
	if not state.brew_elixir(id):
		return _reject("brew_elixir")
	return true

func upgrade_creed(id: String) -> bool:
	if not state.upgrade_creed(id):
		return _reject("upgrade_creed")
	return true

func learn_skill(id: String) -> bool:
	if not state.learn_skill(id):
		return _reject("learn_skill")
	return true

func equip_skill(id: String) -> bool:
	if not state.equip_skill(id):
		return _reject("equip_skill")
	return true

func unequip_skill(id: String) -> bool:
	if not state.unequip_skill(id):
		return _reject("unequip_skill")
	return true

func upgrade_skill(id: String) -> bool:
	if not state.upgrade_skill(id):
		return _reject("upgrade_skill")
	return true

func craft(recipe_id: String) -> bool:
	if not state.craft(recipe_id):
		return _reject("craft")
	return true

func refine(uid: int) -> bool:
	if not state.refine(uid):
		return _reject("refine")
	return true

func set_position(position: Vector3) -> void:
	state.set_position(position)

func save_now() -> bool:
	if not state.save_now():
		return _reject("save_now")
	return true

func view() -> CampaignViewModel:
	return CampaignViewModel.build(state)

func item_by_uid(uid: int) -> Dictionary:
	return state.item_by_uid(uid)

func progress() -> Dictionary:
	return state.progress()

func stats() -> Dictionary:
	return state.stats()

func available_points() -> int:
	return state.available_points()

func is_unlocked(feature: String) -> bool:
	return state.is_unlocked(feature)

func _reject(command: String) -> bool:
	command_rejected.emit(command)
	return false

func _on_state_changed() -> void:
	changed.emit()

func _on_state_message(text: String) -> void:
	message.emit(text)
