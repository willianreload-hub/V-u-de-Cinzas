extends SceneTree

const MENU: PackedScene = preload("res://features/menu/main_menu.tscn")
const PATH: String = "user://test_menu.save"

var checks: int = 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func run() -> void:
	var store: SaveRepository = SaveRepository.new()
	store.path = PATH
	store.erase()

	var menu: Control = MENU.instantiate()
	menu.save_path = PATH
	root.add_child(menu)
	await process_frame
	check(menu.account != null and not menu.account.has_account(), "menu starts with an empty account")
	check(menu.slot_grid.get_child_count() == 4, "menu renders four slots")
	check(menu.enter_button.disabled, "enter button waits for a character")
	check(menu.account_overlay.visible, "first run asks to create local account")
	menu.account_name_edit.text = "Willian"
	menu._confirm_account()
	check(menu.account.has_account() and menu.account.account_name() == "Willian", "local account created with chosen name")
	check(not menu.account_overlay.visible, "account overlay closes after creation")

	menu._open_creation()
	check(menu.creation_overlay.visible and menu.chosen_class == "vanguard", "creation overlay opens with starter class")
	check(menu.chosen_presentation == "masculine", "creation defaults to masculine presentation")
	menu.name_edit.text = "A"
	menu._confirm_creation()
	check(not menu.creation_error.text.is_empty(), "creation overlay reports short name")
	check(not menu.account.has_characters(), "invalid creation does not write character")
	menu._close_creation()
	check(not menu.creation_overlay.visible, "creation overlay closes")

	menu._open_creation()
	check(menu.chosen_presentation == "masculine", "reopening creation restores safe default")
	menu._choose_presentation("feminine")
	menu._choose_class("ranger")
	check(menu.chosen_presentation == "feminine", "presentation remains selected when class changes")
	check(menu.presentation_buttons.feminine.button_pressed, "presentation toggle reflects current choice")
	menu._choose_class("vanguard")
	menu.name_edit.text = "Cinza"
	check(menu._create_character_from_form(), "creation flow accepts selected appearance")
	check(menu.account.snapshot.characters.c1.presentation_id == "feminine", "menu persists selected presentation")
	menu._refresh()
	check(menu.slot_grid.get_child_count() == 4 and not menu.enter_button.disabled, "menu enables play after creation")
	check(menu.account.active_character_id() == "c1", "created character becomes active")

	check(menu.account.create_character("Sombra", "ranger"), "menu account creates second character")
	menu._refresh()
	menu._select_character("c1")
	check(menu.account.active_character_id() == "c1", "menu selection updates active character")

	menu._open_settings()
	check(menu.settings_overlay.visible, "settings overlay opens")
	check(menu.fullscreen_toggle != null and menu.volume_slider != null, "settings expose display and audio controls")
	menu.settings_overlay.visible = false

	menu._ask_delete("c2")
	check(menu.delete_overlay.visible and menu.delete_label.text.contains("Sombra"), "delete overlay names the character")
	menu._confirm_delete()
	check(not menu.account.snapshot.characters.has("c2") and menu.slot_grid.get_child_count() == 4, "confirmed deletion refreshes slots")
	check(menu.account.active_character_id() == "c1", "deleting inactive keeps selection")

	menu._ask_delete("c1")
	menu._confirm_delete()
	check(not menu.account.has_characters() and menu.enter_button.disabled, "deleting last character empties account")
	check(not FileAccess.file_exists(PATH), "deleting last character removes save")

	root.remove_child(menu)
	menu.free()
	store.erase()
	print("MENU TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
