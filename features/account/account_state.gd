class_name AccountState
extends RefCounted

signal changed
signal message(text: String)

const SLOTS: int = WorldState.MAX_CHARACTERS
const PROFILE_ID: String = "p1"

var catalog: GameCatalog
var store: SaveRepository = SaveRepository.new()
var snapshot: Dictionary = {}
var safe_mode: bool = false

func _init(definitions: GameCatalog, save_path: String = "") -> void:
	catalog = definitions
	if not save_path.is_empty():
		store.path = save_path

func load_account() -> bool:
	var saved: Dictionary = store.read_snapshot()
	if saved.is_empty():
		snapshot = {}
		safe_mode = store.exists()
		if safe_mode:
			message.emit("Save inválido preservado. A conta não será sobrescrita.")
			return false
		return true
	var upgraded: Dictionary = WorldState.migrate_snapshot(saved)
	var checked: WorldState = WorldState.from_snapshot(upgraded) if not upgraded.is_empty() else null
	if checked == null:
		snapshot = {}
		safe_mode = true
		message.emit("Save inválido preservado. A conta não será sobrescrita.")
		return false
	snapshot = upgraded
	safe_mode = false
	changed.emit()
	return true

func has_account() -> bool:
	return not snapshot.is_empty()

func needs_account() -> bool:
	return snapshot.is_empty() and not safe_mode

func account_name() -> String:
	return str(_profile().get("name", ""))

func create_account(raw_name: String) -> bool:
	if safe_mode:
		message.emit("Save inválido preservado. A conta não será sobrescrita.")
		return false
	if has_account():
		return true
	var error: String = validate_name(raw_name)
	if not error.is_empty():
		message.emit(error)
		return false
	return _commit(WorldState.empty_account(raw_name.strip_edges()), "Conta %s criada." % raw_name.strip_edges())

func has_characters() -> bool:
	return not _character_ids().is_empty()

func active_character_id() -> String:
	return str(_profile().get("active_character", ""))

func slots() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var ids: Array = _character_ids()
	var active: String = active_character_id()
	for index: int in SLOTS:
		if index < ids.size():
			var id: String = str(ids[index])
			var row: Dictionary = snapshot.characters.get(id, {})
			var class_id: String = str(row.get("active_class", ""))
			var progress: Dictionary = row.get("classes", {}).get(class_id, {})
			rows.append({
				"index": index + 1,
				"empty": false,
				"id": id,
				"name": str(row.get("name", "Sem nome")),
				"class_id": class_id,
				"class_name": class_display_name(class_id),
				"level": int(progress.get("level", 1)),
				"presentation_id": str(row.get("presentation_id", "masculine")),
				"region_id": str(row.get("position", {}).get("region_id", "ashvale")),
				"active": id == active
			})
		else:
			rows.append({"index": index + 1, "empty": true, "id": "", "name": "", "class_id": "", "class_name": "", "level": 0, "active": false})
	return rows

func class_display_name(id: String) -> String:
	var definition: Dictionary = catalog.classes.get(id, {})
	return str(definition.get("name", id))

func validate_name(raw: String) -> String:
	var trimmed: String = raw.strip_edges()
	if trimmed.length() < 2:
		return "Use ao menos 2 caracteres."
	if trimmed.length() > 16:
		return "Use no máximo 16 caracteres."
	for index: int in trimmed.length():
		var code: int = trimmed.unicode_at(index)
		if code < 32 or code == 127:
			return "O nome contém caracteres inválidos."
	return ""

func create_character(raw_name: String, class_id: String, presentation_id: String = PlayerAppearanceCatalog.DEFAULT_PRESENTATION, tint_id: String = PlayerAppearanceCatalog.DEFAULT_TINT) -> bool:
	if safe_mode:
		message.emit("Crie um novo save em outro perfil; este arquivo está preservado.")
		return false
	var error: String = validate_name(raw_name)
	if not error.is_empty():
		message.emit(error)
		return false
	if not catalog.classes.has(class_id):
		message.emit("Classe desconhecida.")
		return false
	if not PlayerAppearanceCatalog.supports(class_id, presentation_id):
		message.emit("Aparência desconhecida para esta classe.")
		return false
	var next: Dictionary = snapshot.duplicate(true) if not snapshot.is_empty() else WorldState.empty_account()
	var profile: Dictionary = _profile_of(next)
	var ids: Array = profile.get("characters", [])
	if ids.size() >= SLOTS:
		message.emit("Limite de %d personagens por conta." % SLOTS)
		return false
	var character_id: String = "c%d" % int(next.get("next_character_uid", 1))
	if next.characters.has(character_id):
		message.emit("Não foi possível reservar um espaço livre.")
		return false
	var built: Dictionary = _build_character(raw_name.strip_edges(), class_id, int(next.get("next_item_uid", 1)))
	built.character.presentation_id = presentation_id
	built.character.appearance_tint = PlayerAppearanceCatalog.normalize_tint(tint_id)
	next.characters[character_id] = built.character
	next.next_item_uid = int(built.next_uid)
	next.next_character_uid = int(character_id.substr(1)) + 1
	ids.append(character_id)
	profile.characters = ids
	profile.active_character = character_id
	return _commit(next, "%s entrou no Véu." % raw_name.strip_edges())

func select_character(id: String) -> bool:
	var profile: Dictionary = _profile()
	if not profile.get("characters", []).has(id):
		return false
	if str(profile.get("active_character", "")) == id:
		return true
	var next: Dictionary = snapshot.duplicate(true)
	_profile_of(next).active_character = id
	return _commit(next, "Personagem selecionado.")

func delete_character(id: String) -> bool:
	if safe_mode:
		return false
	var next: Dictionary = snapshot.duplicate(true)
	var profile: Dictionary = _profile_of(next)
	var ids: Array = profile.get("characters", []).duplicate()
	if not ids.has(id):
		return false
	ids.erase(id)
	next.characters.erase(id)
	profile.characters = ids
	if str(profile.get("active_character", "")) == id:
		profile.active_character = str(ids[0]) if not ids.is_empty() else ""
	if ids.is_empty():
		var error: Error = store.erase()
		if error != OK:
			message.emit("Não foi possível remover o save (erro %d)." % error)
			return false
		snapshot = {}
		changed.emit()
		message.emit("Personagem excluído. A conta está vazia.")
		return true
	return _commit(next, "Personagem excluído.")

func _profile() -> Dictionary:
	return _profile_of(snapshot)

func _profile_of(data: Dictionary) -> Dictionary:
	var profiles: Dictionary = data.get("profiles", {})
	var active: String = str(data.get("active_profile", PROFILE_ID))
	var result: Variant = profiles.get(active, {})
	return result if result is Dictionary else {}

func _character_ids() -> Array:
	var profile: Dictionary = _profile()
	var ids: Variant = profile.get("characters", [])
	return ids if ids is Array else []

func _build_character(name: String, class_id: String, first_uid: int) -> Dictionary:
	var classes: Dictionary = {}
	var proficiency: Dictionary = {}
	for id: String in catalog.classes:
		classes[id] = {"level": 1, "xp": 0, "attributes": AttributeRules.empty()}
		proficiency[id] = {"level": 1, "xp": 0}
	var items: Array = []
	var uids: Dictionary = {}
	var uid: int = first_uid
	var starter: Dictionary = catalog.starter
	for value: Variant in starter.get("items", []):
		var definition: String = str(value)
		if not catalog.items.has(definition) or uids.has(definition):
			continue
		items.append({"uid": uid, "definition": definition, "enhancement": 0})
		uids[definition] = uid
		uid += 1
	var weapon: String = str(catalog.classes[class_id].get("weapon", ""))
	if not weapon.is_empty() and not uids.has(weapon) and catalog.items.has(weapon):
		items.append({"uid": uid, "definition": weapon, "enhancement": 0})
		uids[weapon] = uid
		uid += 1
	var equipment: Dictionary = {}
	if uids.has(weapon):
		equipment.weapon = uids[weapon]
	var armor: String = str(starter.get("equipment", {}).get("armor", ""))
	if uids.has(armor):
		equipment.armor = uids[armor]
	var quest_id: String = catalog.main_quest_id
	var objective: Dictionary = {"kills": 0, "bosses": 0, "elites": 0, "collected": 0}
	var quest: Dictionary = {"status": "active", "objectives": objective, "claimed": false}
	var character: Dictionary = {
		"profile_id": PROFILE_ID,
		"name": name,
		"active_class": class_id,
		"classes": classes,
		"gold": int(starter.get("gold", 0)),
		"tickets": int(starter.get("tickets", 0)),
		"materials": int(starter.get("materials", 0)),
		"items": items,
		"equipment": equipment,
		"contracts": {},
		"collection": [],
		"item_collection": [],
		"active_contracts": {},
		"combine_failures": {},
		"side_contracts": {},
		"arena_clears": 0,
		"milestones": {},
		"elites": 0,
		"story": {},
		"active_quest": quest_id,
		"quests": {quest_id: quest},
		"position": {"region_id": WorldState.DEFAULT_REGION, "x": 0.0, "y": 0.0, "z": 5.0},
		"stats": {"kills": 0, "deaths": 0},
		"runes": [],
		"rune_inventory": {},
		"alchemy": {},
		"potions": {},
		"potion_buff": {},
		"proficiency": proficiency,
		"creed": {},
		"skills": {},
		"tutorial": {"step": 0, "done": false},
		"learned_skills": [],
		"skill_loadout": []
	}
	return {"character": character, "next_uid": uid}

func _commit(next: Dictionary, text: String) -> bool:
	if next.is_empty():
		return false
	next.meta.last_saved = int(Time.get_unix_time_from_system())
	if WorldState.from_snapshot(next) == null:
		message.emit("Estado da conta inválido. Operação cancelada.")
		return false
	var error: Error = store.write(next)
	if error != OK:
		message.emit("Não foi possível salvar a conta (erro %d)." % error)
		return false
	snapshot = next
	changed.emit()
	message.emit(text)
	return true
