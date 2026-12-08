class_name PlayerAppearanceCatalog
extends RefCounted

const DEFAULT_PRESENTATION: String = "masculine"
const PRESENTATIONS: Array[String] = ["masculine", "feminine"]
const TINTS: Dictionary = {
	"cinza": Color("8a8f98"),
	"cobre": Color("b87333"),
	"vinho": Color("7a2438"),
	"musgo": Color("4f7f5a"),
	"azul": Color("3a5a8a"),
}
const DEFAULT_TINT: String = "cobre"
const OUTFITS: Dictionary = {
	"vanguard": "peasant",
	"ranger": "ranger"
}

static func supports(class_id: String, presentation_id: String) -> bool:
	return OUTFITS.has(class_id) and PRESENTATIONS.has(presentation_id)

static func normalize(class_id: String, presentation_id: String) -> String:
	return presentation_id if supports(class_id, presentation_id) else DEFAULT_PRESENTATION

static func outfit_for(class_id: String) -> String:
	return str(OUTFITS.get(class_id, ""))

static func outfit_scene_path(class_id: String, presentation_id: String) -> String:
	if not supports(class_id, presentation_id):
		return ""
	var prefix: String = "Male" if presentation_id == "masculine" else "Female"
	var outfit: String = "Peasant" if class_id == "vanguard" else "Ranger"
	return "res://assets/characters/quaternius_player/outfits/%s_%s.gltf" % [prefix, outfit]

static func base_scene_path(presentation_id: String) -> String:
	if not PRESENTATIONS.has(presentation_id):
		return ""
	var prefix: String = "Male" if presentation_id == "masculine" else "Female"
	return "res://assets/characters/quaternius_player/base/Superhero_%s_FullBody.gltf" % prefix

static func animation_library_path(presentation_id: String) -> String:
	if not PRESENTATIONS.has(presentation_id):
		return ""
	var suffix: String = "male" if presentation_id == "masculine" else "female"
	return "res://assets/animations/ual/quaternius_%s.res" % suffix

static func tint_color(tint_id: String) -> Color:
	return TINTS.get(tint_id, TINTS[DEFAULT_TINT])

static func normalize_tint(tint_id: String) -> String:
	return tint_id if TINTS.has(tint_id) else DEFAULT_TINT
