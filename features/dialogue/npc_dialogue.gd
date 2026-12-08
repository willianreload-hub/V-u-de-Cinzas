class_name NpcDialogue
extends RefCounted

const PATHS: Dictionary[String, String] = {
	"iara": "res://features/dialogue/npcs/iara.dialogue",
	"vael": "res://features/dialogue/npcs/vael.dialogue",
	"suri": "res://features/dialogue/npcs/suri.dialogue",
	"corvo": "res://features/dialogue/npcs/corvo.dialogue",
	"orin": "res://features/dialogue/npcs/orin.dialogue",
	"mael": "res://features/dialogue/npcs/mael.dialogue"
}

static func resource_path(npc_id: String) -> String:
	return PATHS.get(npc_id, "")

static func context_for(state: CampaignState, npc: Dictionary) -> Dictionary:
	var npc_id: String = ""
	for candidate_id: String in state.catalog.npcs:
		if str(state.catalog.npcs[candidate_id].get("name", "")) == str(npc.get("name", "")):
			npc_id = candidate_id
			break
	var quest: Dictionary = state.data.get("quest", {})
	var quest_id: String = str(state.data.get("active_quest", ""))
	var quest_definition: Dictionary = state.catalog.quest(quest_id)
	var objective: String = str(quest_definition.get("objective", ""))
	var objective_key: String = _objective_key(objective)
	var progress: int = int(quest.get(objective_key, 0))
	var bounty_id: String = str(npc.get("bounty", ""))
	var bounty_definition: Dictionary = state.catalog.side_contracts.get(bounty_id, {})
	var bounty: Dictionary = state.data.get("side_contracts", {}).get(bounty_id, {})
	var bounty_kills: int = int(bounty.get("kills", 0))
	var bounty_target: int = int(bounty_definition.get("target", 0))
	var bounty_status: String = "none"
	if not bounty_id.is_empty():
		bounty_status = "claimed" if bool(bounty.get("claimed", false)) else ("complete" if bounty_target > 0 and bounty_kills >= bounty_target else "active")
	return {
		"npc_id": npc_id,
		"npc_name": str(npc.get("name", "")),
		"quest_npc": str(quest_definition.get("speaker", "")) == str(npc.get("name", "")),
		"service": str(npc.get("service", "")),
		"quest_id": quest_id,
		"quest_status": str(quest.get("status", "active")),
		"quest_objective": objective,
		"quest_progress": progress,
		"quest_target": int(quest_definition.get("target", 0)),
		"bounty_id": bounty_id,
		"bounty_status": bounty_status,
		"bounty_kills": bounty_kills,
		"bounty_target": bounty_target
	}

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
