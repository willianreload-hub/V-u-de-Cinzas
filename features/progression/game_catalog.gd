class_name GameCatalog
extends Resource

@export var classes: Dictionary = {}
@export var items: Dictionary = {}
@export var contracts: Dictionary = {}
@export var starter: Dictionary = {}
@export var enemies: Dictionary = {}
@export var quests: Dictionary = {}
@export var runes: Dictionary = {}
@export var rune_slots: int = 3
@export var alchemy: Dictionary = {}
@export var creed: Dictionary = {}
@export var skills: Dictionary = {}
@export var crafting: Dictionary = {}
@export var potions: Dictionary = {}
@export var npcs: Dictionary = {}
@export var side_contracts: Dictionary = {}
@export var milestones: Dictionary = {}
@export var story: Dictionary = {}
@export var refine_gold: int = 60
@export var refine_materials: int = 2
@export var refine_max: int = 5
@export var jump_impulse: float = 6.0
@export var jump_buffer: float = 0.15
@export var jump_coyote: float = 0.12
@export var fly_speed: float = 1.4
@export var fly_impulse: float = 9.5
@export var fly_takeoff_time: float = 0.35
@export var fly_takeoff_boost: float = 1.25
@export var fly_takeoff_gravity: float = 1.2
@export var fly_gravity: float = 3.5
@export var fly_fall_speed: float = 1.8
@export var fly_dive_gravity: float = 16.0
@export var fly_dive_fall_speed: float = 10.0
@export var fly_stamina: float = 100.0
@export var fly_stamina_drain: float = 12.0
@export var fly_stamina_regen: float = 20.0
@export var fly_min_stamina: float = 15.0
@export var fly_ceiling: float = 25.0
@export var fly_cooldown: float = 4.0
@export var main_quest_id: String = "main_01"
@export var summon_weights: PackedInt32Array = PackedInt32Array([7000, 2400, 500, 90, 9, 1])
@export var promotion_weights: PackedInt32Array = PackedInt32Array([3000, 2100, 1800, 1600, 1500])
@export var guarantee_failures: PackedInt32Array = PackedInt32Array([8, 8, 8, 8, 10])
@export var summon_cost: int = 1
@export var bag_capacity: int = 32
@export var endgame_level: int = 55
@export var endgame_growth: float = 0.025
@export var endgame_cap: float = 1.5
@export var progression_curve: ProgressionCurve = ProgressionCurve.new()

const RARITIES: PackedStringArray = ["Comum", "Incomum", "Raro", "Épico", "Lendário", "Mítico"]
const RARITY_COLORS: PackedColorArray = [Color("a3adb8"), Color("74b996"), Color("78afe1"), Color("b291da"), Color("d1ab6f"), Color("dd8276")]

func xp_required(level: int) -> int:
	if progression_curve == null:
		progression_curve = ProgressionCurve.new()
	return progression_curve.xp_to_next(level)

func endgame_scale(level: int) -> float:
	if level <= endgame_level:
		return 1.0
	return 1.0 + minf(endgame_growth * float(level - endgame_level), endgame_cap)

func quest(id: String = "") -> Dictionary:
	var key: String = id if not id.is_empty() else main_quest_id
	var result: Variant = quests.get(key, {})
	return result if result is Dictionary else {}

func enemy(id: String) -> Dictionary:
	var result: Variant = enemies.get(id, {})
	return result if result is Dictionary else {}

func pool(kind: String, rarity: int) -> Array[String]:
	var result: Array[String] = []
	for id: String in contracts:
		var row: Dictionary = contracts[id]
		if row.kind == kind and int(row.rarity) == rarity:
			result.append(id)
	return result

func weighted_index(weights: PackedInt32Array, rng: RandomNumberGenerator) -> int:
	var total: int = 0
	for weight: int in weights:
		total += weight
	var roll: int = rng.randi_range(1, total)
	for i: int in weights.size():
		roll -= weights[i]
		if roll <= 0:
			return i
	return weights.size() - 1
