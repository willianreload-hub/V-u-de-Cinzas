class_name Minimap
extends Control

## Minimapa real: mundo x∈[-45,45], z∈[-165,35] mapeado no círculo.
## Jogador no centro da leitura (ponto dourado), missão ◆, NPCs pontos claros.

var player_position: Vector3 = Vector3(0, 0, 5)
var quest_position: Vector3 = Vector3(0, 0, -14)
var npc_positions: Array[Vector3] = []
var enemy_positions: Array[Vector3] = []

const WORLD_X: float = 45.0
const WORLD_Z_MIN: float = -165.0
const WORLD_Z_MAX: float = 35.0
const REGIONS: Array = [
	[35.0, -2.0, Color(0.16, 0.24, 0.18, 0.95)],
	[-2.0, -38.0, Color(0.22, 0.22, 0.20, 0.95)],
	[-38.0, -68.0, Color(0.24, 0.20, 0.15, 0.95)],
	[-68.0, -95.0, Color(0.14, 0.13, 0.17, 0.95)],
	[-95.0, -135.0, Color(0.12, 0.20, 0.23, 0.95)],
	[-135.0, -165.0, Color(0.10, 0.16, 0.20, 0.95)],
]

func update_positions(player: Vector3, quest: Vector3, npcs: Array[Vector3], enemies: Array[Vector3]) -> void:
	player_position = player
	quest_position = quest
	npc_positions = npcs
	enemy_positions = enemies
	queue_redraw()

func _to_map(point: Vector3) -> Vector2:
	var u: float = clampf((point.x + WORLD_X) / (WORLD_X * 2.0), 0.0, 1.0)
	var v: float = clampf((WORLD_Z_MAX - point.z) / (WORLD_Z_MAX - WORLD_Z_MIN), 0.0, 1.0)
	return Vector2(u * size.x, v * size.y)

func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	draw_circle(center, radius, Color(0.05, 0.07, 0.06, 0.92))
	for region: Array in REGIONS:
		var top: float = _to_map(Vector3(0, 0, float(region[0]))).y
		var bottom: float = _to_map(Vector3(0, 0, float(region[1]))).y
		draw_rect(Rect2(Vector2(center.x - radius * 0.42, top), Vector2(radius * 0.84, bottom - top)), region[2])
	# estrada central
	draw_line(_to_map(Vector3(0, 0, 30)), _to_map(Vector3(0, 0, -155)), Color(0.75, 0.68, 0.52, 0.7), 2.0)
	for point: Vector3 in enemy_positions:
		draw_circle(_to_map(point), 2.2, Color(0.85, 0.3, 0.28, 0.9))
	for point: Vector3 in npc_positions:
		draw_circle(_to_map(point), 2.6, Color(0.75, 0.9, 0.85, 0.95))
	var quest_point: Vector2 = _to_map(quest_position)
	draw_colored_polygon(PackedVector2Array([
		quest_point + Vector2(0, -6), quest_point + Vector2(5, 0),
		quest_point + Vector2(0, 6), quest_point + Vector2(-5, 0)]), Color("ffe08a"))
	draw_circle(_to_map(player_position), 4.0, Color("ffd76a"))
	draw_arc(center, radius - 1.5, 0, TAU, 48, Color("b98d5e"), 2.5)
	draw_texture_rect(UIStyle.ORB_RING, Rect2(Vector2(-6, -6), size + Vector2(12, 12)), false)
	var n_font: Font = UIStyle.DISPLAY
	draw_string(n_font, Vector2(center.x - 5, 14), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffe9bb"))
