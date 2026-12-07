class_name AttributeRules
extends RefCounted

const IDS: PackedStringArray = ["strength", "dexterity", "agility", "intelligence", "vitality"]
const DISPLAY_NAMES: Dictionary = {
	"strength": "Força",
	"dexterity": "Destreza",
	"agility": "Agilidade",
	"intelligence": "Inteligência",
	"vitality": "Vitalidade"
}
const UNLOCK_LEVELS: Dictionary = {
	"runes": 55,
	"alchemy": 55
}
const BONUSES: Dictionary = {
	"strength": {"attack": 2.0, "carry": 2.0},
	"dexterity": {"critical": 0.002, "accuracy": 0.002, "ranged_attack": 1.0},
	"agility": {"evasion": 0.002, "attack_speed": 0.001},
	"intelligence": {"skill_power": 0.01, "magic_resist": 0.5, "summon_power": 0.005},
	"vitality": {"health": 6.0, "defense": 0.5, "regen": 0.05}
}

static func empty() -> Dictionary:
	var result: Dictionary = {}
	for id: String in IDS:
		result[id] = 0
	return result

static func validate(attributes: Dictionary) -> bool:
	if attributes.size() != IDS.size():
		return false
	for id: String in IDS:
		if not attributes.has(id) or not attributes[id] is int or attributes[id] < 0:
			return false
	return true

static func total_spent(attributes: Dictionary) -> int:
	var total: int = 0
	for id: String in IDS:
		total += int(attributes.get(id, 0))
	return total

static func available_points(level: int, attributes: Dictionary) -> int:
	return level - total_spent(attributes)

static func allocate(attributes: Dictionary, id: String) -> bool:
	if not IDS.has(id) or not attributes.has(id):
		return false
	attributes[id] = int(attributes[id]) + 1
	return true

static func bonuses(attributes: Dictionary) -> Dictionary:
	var result: Dictionary = {
		"attack": 0.0,
		"defense": 0.0,
		"health": 0.0,
		"critical": 0.0,
		"accuracy": 0.0,
		"evasion": 0.0,
		"attack_speed": 0.0,
		"skill_power": 0.0,
		"magic_resist": 0.0,
		"summon_power": 0.0,
		"regen": 0.0,
		"carry": 0.0,
		"ranged_attack": 0.0
	}
	for id: String in IDS:
		var points: int = int(attributes.get(id, 0))
		if points <= 0:
			continue
		var row: Dictionary = BONUSES[id]
		for key: String in row:
			result[key] += float(row[key]) * points
	return result

static func is_unlocked(feature: String, level: int) -> bool:
	return level >= int(UNLOCK_LEVELS.get(feature, 1))
