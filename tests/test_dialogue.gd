extends SceneTree

const NPC_IDS: Array[String] = ["iara", "vael", "suri", "corvo", "orin", "mael"]
const CATALOG: GameCatalog = preload("res://features/progression/game_catalog.tres")
var checks: int = 0
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func make_state() -> CampaignState:
	var state: CampaignState = CampaignState.new(CATALOG)
	state.persistence_enabled = false
	return state

func run() -> void:
	check(ResourceLoader.exists("res://features/ui/dialogue_balloon.tscn"), "project dialogue balloon scene exists")
	check(FileAccess.file_exists("res://features/ui/dialogue_balloon.gd"), "project dialogue balloon script exists")
	var state: CampaignState = make_state()
	var paths: Array[String] = []
	var unique_paths: Dictionary = {}
	for npc_id: String in NPC_IDS:
		var path: String = NpcDialogue.resource_path(npc_id)
		paths.append(path)
		unique_paths[path] = true
		check(path == "res://features/dialogue/npcs/%s.dialogue" % npc_id, "%s maps to its dialogue path" % npc_id)
		check(ResourceLoader.exists(path), "%s dialogue resource exists" % npc_id)
	check(paths.size() == 6 and unique_paths.size() == 6, "all six dialogue paths are unique")
	check(NpcDialogue.resource_path("unknown").is_empty(), "unknown NPC has no dialogue path")

	for pair: Array in [["iara", "bounty_ruins"], ["orin", "bounty_vale"], ["mael", "bounty_coast"]]:
		var npc_id: String = str(pair[0])
		var npc: Dictionary = CATALOG.npcs[npc_id]
		var snapshot: Dictionary = state.data.duplicate(true)
		var context: Dictionary = NpcDialogue.context_for(state, npc)
		check(str(context.bounty_id) == str(pair[1]), "%s context identifies its bounty" % npc_id)
		check(int(context.bounty_kills) == 0 and int(context.bounty_target) > 0, "%s context exposes bounty progress and target" % npc_id)
		check(str(context.bounty_status) == "active", "%s bounty begins active" % npc_id)
		check(state.data == snapshot, "%s context does not mutate campaign state" % npc_id)
		check(str(context.quest_id) == state.data.active_quest and int(context.quest_progress) == 0 and int(context.quest_target) > 0, "%s context exposes active quest snapshot" % npc_id)
		state.data.side_contracts[str(pair[1])] = {"kills": int(context.bounty_target), "claimed": true}
		context = NpcDialogue.context_for(state, npc)
		check(int(context.bounty_kills) == int(context.bounty_target) and str(context.bounty_status) == "claimed", "%s context reflects completed claimed bounty" % npc_id)
		state.data.side_contracts.erase(str(pair[1]))

	var objective_cases: Array[Dictionary] = [
		{"quest_id": "main_02", "objective": "collection", "counter": "collected", "value": 3},
		{"quest_id": "main_03", "objective": "boss", "counter": "bosses", "value": 2},
		{"quest_id": "main_07", "objective": "elite", "counter": "elites", "value": 4}
	]
	for objective_case: Dictionary in objective_cases:
		state.data.active_quest = str(objective_case.quest_id)
		state.data.quest = {
			"id": str(objective_case.quest_id),
			"status": "active",
			"claimed": false,
			"kills": 0,
			"collected": 0,
			"bosses": 0,
			"elites": 0
		}
		state.data.quest[str(objective_case.counter)] = int(objective_case.value)
		var snapshot: Dictionary = state.data.duplicate(true)
		var normalized_context: Dictionary = NpcDialogue.context_for(state, CATALOG.npcs.iara)
		check(str(normalized_context.quest_objective) == str(objective_case.objective), "%s objective is exposed" % objective_case.objective)
		check(int(normalized_context.quest_progress) == int(objective_case.value), "%s reads %s progress" % [objective_case.objective, objective_case.counter])
		check(state.data == snapshot, "%s context read does not mutate campaign state" % objective_case.objective)

	var manager_script: Script = load("res://addons/dialogue_manager/dialogue_manager.gd")
	var manager: Node = manager_script.new()
	root.add_child(manager)
	state.data.active_quest = "main_01"
	state.data.quest = {"id": "main_01", "status": "completed", "claimed": false, "kills": 5}
	var iara_context: Dictionary = NpcDialogue.context_for(state, CATALOG.npcs.iara)
	check(bool(iara_context.quest_npc), "active quest giver is identified for delivery dialogue")
	var iara_dialogue: DialogueResource = load(NpcDialogue.resource_path("iara")) as DialogueResource
	var ready_line: DialogueLine = await manager.get_next_dialogue_line(iara_dialogue, "start", [iara_context])
	check(ready_line != null and not ready_line.responses.is_empty(), "completed quest dialogue presents a delivery choice")
	var ready_response: DialogueLine = await manager.get_next_dialogue_line(iara_dialogue, "quest_ready", [iara_context])
	var has_claim_choice: bool = false
	if ready_response != null:
		for response: DialogueResponse in ready_response.responses:
			if response.has_tag("claim"):
				has_claim_choice = true
	check(has_claim_choice, "delivery dialogue exposes a tagged explicit claim response")
	state.data.quest.status = "active"
	for npc_id: String in NPC_IDS:
		var path: String = NpcDialogue.resource_path(npc_id)
		var dialogue: DialogueResource = load(path) as DialogueResource
		check(dialogue != null, "%s loads as DialogueResource" % npc_id)
		if dialogue == null:
			continue
		check(dialogue.cues.has("start"), "%s defines the start cue" % npc_id)
		var npc: Dictionary = CATALOG.npcs[npc_id]
		var context: Dictionary = NpcDialogue.context_for(state, npc)
		var line: DialogueLine = await manager.get_next_dialogue_line(dialogue, "start", [context])
		check(line != null and str(line.character) == str(CATALOG.npcs[npc_id].name), "%s first line speaker matches catalog NPC" % npc_id)
		var source: String = FileAccess.get_file_as_string(path)
		check(not source.contains("$>"), "%s has no mutation directive" % npc_id)
		for raw_line: String in source.split("\n"):
			var trimmed: String = raw_line.strip_edges()
			check(not trimmed.begins_with("set ") and not trimmed.begins_with("do "), "%s has no set/do statement" % npc_id)

	for pair: Array in [["vael", "skills"], ["suri", "potions"], ["corvo", "buffs"], ["iara", "missions"]]:
		var source: String = FileAccess.get_file_as_string(NpcDialogue.resource_path(str(pair[0])))
		check(source.contains("[#service=%s]" % str(pair[1])), "%s service-opening response is tagged for %s" % [pair[0], pair[1]])

	manager.queue_free()
	print("DIALOGUE TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
