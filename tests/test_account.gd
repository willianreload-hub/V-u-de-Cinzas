extends SceneTree

const Catalog: GameCatalog = preload("res://features/progression/game_catalog.tres")
const PATH: String = "user://test_account.save"
const V3_PATH: String = "user://test_account_v3.save"
const V4_PATH: String = "user://test_account_v4.save"
const BAD_PATH: String = "user://test_account_bad.save"

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func wipe() -> void:
	for path: String in [PATH, V3_PATH, V4_PATH, BAD_PATH]:
		var repository: SaveRepository = SaveRepository.new()
		repository.path = path
		repository.erase()

func fresh() -> AccountState:
	var account: AccountState = AccountState.new(Catalog, PATH)
	account.store.erase()
	return account

func item_definition(account: AccountState, character_id: String, slot: String) -> String:
	var character: Dictionary = account.snapshot.characters.get(character_id, {})
	var uid: Variant = character.get("equipment", {}).get(slot)
	if not uid is int:
		return ""
	for item: Dictionary in character.get("items", []):
		if int(item.get("uid", -1)) == int(uid):
			return str(item.get("definition", ""))
	return ""

func load_campaign(path: String = PATH) -> CampaignState:
	var campaign: CampaignState = CampaignState.new(Catalog)
	campaign.persistence_enabled = false
	campaign.store.path = path
	campaign.start_or_resume()
	return campaign

func run() -> void:
	wipe()

	var empty: AccountState = fresh()
	check(empty.load_account(), "missing save loads as empty account")
	check(not empty.has_account() and not empty.has_characters(), "missing save has no account")
	check(empty.slots().size() == 4 and empty.slots()[0].empty, "fresh account exposes four empty slots")

	check(not empty.validate_name("A").is_empty(), "one-character name rejected")
	check(not empty.validate_name("   ").is_empty(), "blank name rejected")
	check(empty.validate_name("Nome com dezessete").is_empty() == false, "long name rejected")
	check(empty.validate_name("Cinza").is_empty(), "valid name accepted")
	check(not empty.create_character("A", "vanguard"), "creation rejects short name")
	check(not empty.create_character("Cinza", "necromante"), "creation rejects unknown class")
	check(not empty.create_character("Cinza", "vanguard", "unknown"), "creation rejects unknown presentation")
	check(not empty.has_account(), "failed creation leaves no account")

	check(empty.create_character("Cinza", "vanguard"), "vanguard created")
	check(empty.has_account() and empty.has_characters(), "account exists after creation")
	check(empty.snapshot.get("schema") == WorldState.SCHEMA, "account uses current schema")
	check(empty.snapshot.profiles.p1.max_slots == 4, "profile exposes four slots")
	check(empty.active_character_id() == "c1", "first character becomes active")
	var rows: Array[Dictionary] = empty.slots()
	check(not rows[0].empty and rows[0].name == "Cinza" and rows[0].active, "first slot mirrors active character")
	check(rows[0].class_name == str(Catalog.classes.vanguard.name) and rows[0].level == 1, "slot shows class and level")
	check(rows[1].empty and rows[2].empty and rows[3].empty, "remaining slots stay empty")
	var vanguard: Dictionary = empty.snapshot.characters.c1
	check(vanguard.get("presentation_id") == PlayerAppearanceCatalog.DEFAULT_PRESENTATION, "new character receives default presentation")
	var unknown_appearance_snapshot: Dictionary = empty.snapshot.duplicate(true)
	unknown_appearance_snapshot.characters.c1.presentation_id = "legacy_unknown"
	var normalized_appearance: Dictionary = WorldState.migrate_snapshot(unknown_appearance_snapshot)
	check(normalized_appearance.characters.c1.presentation_id == PlayerAppearanceCatalog.DEFAULT_PRESENTATION, "unknown saved appearance falls back safely")
	check(int(vanguard.get("gold", 0)) == int(Catalog.starter.gold), "starter gold applies")
	check(int(vanguard.get("tickets", 0)) == int(Catalog.starter.tickets), "starter tickets apply")
	check(int(vanguard.get("materials", 0)) == int(Catalog.starter.materials), "starter materials apply")
	check(item_definition(empty, "c1", "weapon") == "iron_sword", "vanguard starts with sword")
	check(item_definition(empty, "c1", "armor") == "leather_armor", "starter armor equipped")
	check(vanguard.get("classes", {}).size() == Catalog.classes.size(), "every class starts at level one")
	check(vanguard.get("quests", {}).has(Catalog.main_quest_id), "starter quest present")
	check(str(vanguard.get("position", {}).get("region_id", "")) == WorldState.DEFAULT_REGION, "character starts in Ashvale")
	check(int(empty.snapshot.get("next_item_uid", 0)) > 1, "item uid counter advanced")

	var campaign: CampaignState = load_campaign()
	check(campaign.world != null and campaign.validate_snapshot(campaign.data), "campaign loads account save")
	check(campaign.data.class_id == "vanguard", "campaign uses vanguard class")
	check(campaign.world.character().name == "Cinza", "campaign exposes character name")
	check(CampaignView.build(campaign).character_name == "Cinza", "campaign view carries character name")
	check(int(campaign.data.gold) == int(Catalog.starter.gold), "campaign keeps starter wallet")
	check(campaign.data.active_quest == Catalog.main_quest_id, "campaign resumes first contract")

	check(empty.create_character("Sombra", "ranger"), "ranger created in second slot")
	check(empty.active_character_id() == "c2", "new character becomes active")
	check(empty.snapshot.characters.c2.get("presentation_id") == PlayerAppearanceCatalog.DEFAULT_PRESENTATION, "ranger presentation persists")
	check(item_definition(empty, "c2", "weapon") == "ash_bow", "ranger starts with bow")
	var ranger_campaign: CampaignState = load_campaign()
	check(ranger_campaign.data.class_id == "ranger", "campaign follows selected ranger")
	check(int(ranger_campaign.data.equipment.weapon) > 0, "ranger weapon equipped in campaign")

	check(empty.select_character("c1"), "switch back to first character")
	check(empty.active_character_id() == "c1", "selection updates active character")
	var back: CampaignState = load_campaign()
	check(back.data.class_id == "vanguard", "campaign follows switched character")
	check(not empty.select_character("c9"), "unknown character cannot be selected")

	var reloaded: AccountState = AccountState.new(Catalog, PATH)
	check(reloaded.load_account(), "account reloads from disk")
	check(reloaded.slots()[0].name == "Cinza" and reloaded.slots()[1].name == "Sombra", "slots survive reload")
	check(reloaded.active_character_id() == "c1", "active character survives reload")
	check(int(reloaded.snapshot.next_character_uid) == 3, "character uid counter survives reload")

	check(reloaded.create_character("Corvo", "vanguard"), "third character created")
	check(reloaded.create_character("Brasa", "ranger"), "fourth character created")
	check(reloaded.slots()[3].name == "Brasa", "fourth slot filled")
	var limit_before: int = reloaded.slots().filter(func(row: Dictionary) -> bool: return not row.empty).size()
	check(not reloaded.create_character("Quinto", "vanguard"), "fifth character rejected")
	var limit_after: int = reloaded.slots().filter(func(row: Dictionary) -> bool: return not row.empty).size()
	check(limit_before == 4 and limit_after == 4, "slot limit keeps four characters")

	check(reloaded.delete_character("c2"), "inactive character deleted")
	check(not reloaded.snapshot.characters.has("c2"), "deleted character leaves save")
	check(reloaded.active_character_id() == "c4", "deleting inactive keeps active character")
	check(reloaded.delete_character("c4"), "active character deleted")
	check(reloaded.active_character_id() == "c1", "deletion falls back to first remaining")
	check(not reloaded.delete_character("c9"), "unknown character cannot be deleted")

	var v3_snapshot: Dictionary = reloaded.snapshot.duplicate(true)
	v3_snapshot.schema = 3
	v3_snapshot.erase("next_character_uid")
	for id: Variant in v3_snapshot.profiles:
		v3_snapshot.profiles[id].erase("max_slots")
	var v3_store: SaveRepository = SaveRepository.new()
	v3_store.path = V3_PATH
	check(v3_store.write(v3_snapshot) == OK, "legacy v3 fixture written")
	var migrated: AccountState = AccountState.new(Catalog, V3_PATH)
	check(migrated.load_account(), "v3 save migrates on load")
	check(migrated.snapshot.get("schema") == WorldState.SCHEMA, "v3 save upgraded to current schema")
	check(migrated.slots().size() == 4, "migrated profile gains four slots")
	check(int(migrated.snapshot.next_character_uid) == 4, "migrated uid counter follows existing ids")
	check(migrated.has_characters(), "migrated characters remain available")

	var v4_snapshot: Dictionary = migrated.snapshot.duplicate(true)
	v4_snapshot.schema = 4
	v4_snapshot.profiles.p1.active_character = "c1"
	v4_snapshot.characters.c1.gold = 999
	v4_snapshot.characters.c1.classes.vanguard.level = 6
	v4_snapshot.characters.c1.classes.vanguard.xp = 37
	for character_id: Variant in v4_snapshot.characters:
		v4_snapshot.characters[character_id].erase("presentation_id")
	var v4_store: SaveRepository = SaveRepository.new()
	v4_store.path = V4_PATH
	check(v4_store.write(v4_snapshot) == OK, "legacy v4 fixture written")
	var migrated_v4: AccountState = AccountState.new(Catalog, V4_PATH)
	check(migrated_v4.load_account(), "v4 save migrates on load")
	check(migrated_v4.snapshot.schema == WorldState.SCHEMA, "v4 schema upgraded")
	check(migrated_v4.snapshot.characters.c1.presentation_id == PlayerAppearanceCatalog.DEFAULT_PRESENTATION, "v4 character gains safe appearance")
	check(migrated_v4.snapshot.characters.c1.name == "Cinza", "v4 migration preserves nickname")
	check(migrated_v4.snapshot.characters.c1.active_class == "vanguard", "v4 migration preserves active class")
	check(migrated_v4.active_character_id() == "c1", "v4 migration preserves active slot")
	check(migrated_v4.snapshot.characters.c1.gold == 999, "v4 migration preserves wallet")
	check(migrated_v4.snapshot.characters.c1.classes.vanguard.level == 6 and migrated_v4.snapshot.characters.c1.classes.vanguard.xp == 37, "v4 migration preserves progression")
	check(item_definition(migrated_v4, "c1", "weapon") == "iron_sword", "v4 migration preserves equipped weapon")

	var bad_file: FileAccess = FileAccess.open(BAD_PATH, FileAccess.WRITE)
	bad_file.store_string("not a save")
	bad_file.close()
	var bad: AccountState = AccountState.new(Catalog, BAD_PATH)
	check(not bad.load_account(), "invalid save is rejected")
	check(bad.safe_mode and not bad.has_account(), "invalid save enters safe mode")
	check(not bad.create_character("Cinza", "vanguard"), "safe mode blocks overwrite")
	check(FileAccess.file_exists(BAD_PATH), "invalid save is preserved")

	while reloaded.has_characters():
		var next_id: String = str(reloaded.snapshot.profiles.p1.characters[0])
		check(reloaded.delete_character(next_id), "character removed from account")
	check(not FileAccess.file_exists(PATH), "empty account removes save file")
	var after_wipe: AccountState = AccountState.new(Catalog, PATH)
	check(after_wipe.load_account() and not after_wipe.has_account(), "deleted account reloads empty")

	wipe()
	print("ACCOUNT TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
