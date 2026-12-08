extends Control

signal play_requested

const CATALOG: GameCatalog = preload("res://features/progression/game_catalog.tres")
const GAME_SCENE: String = "res://features/world/main.tscn"
const SETTINGS_PATH: String = "user://settings.cfg"

@export var save_path: String = "user://campaign.save"

var account: AccountState
var slot_grid: GridContainer
var enter_button: Button
var message_label: Label
var account_label: Label
var creation_overlay: Control
var name_edit: LineEdit
var class_description: Label
var preview_portrait: TextureRect
var preview_story: Label
var preview_stats: Label
var preview_skills: Label
var creation_error: Label
var class_buttons: Dictionary = {}
var chosen_class: String = ""
var presentation_buttons: Dictionary = {}
var chosen_presentation: String = PlayerAppearanceCatalog.DEFAULT_PRESENTATION
var chosen_tint: String = PlayerAppearanceCatalog.DEFAULT_TINT
var tint_buttons: Dictionary = {}
var delete_overlay: Control
var delete_label: Label
var delete_id: String = ""
var settings_overlay: Control
var account_overlay: Control
var account_name_edit: LineEdit
var account_error: Label
var ui_player: AudioStreamPlayer
var fullscreen_toggle: CheckButton
var volume_slider: HSlider
var settings: GameSettings = GameSettings.new()
var resolution_option: OptionButton
var quality_option: OptionButton
var sfx_slider: HSlider
var ambience_slider: HSlider

func _ready() -> void:
	theme = UIStyle.build_theme()
	account = AccountState.new(CATALOG, save_path)
	account.message.connect(_on_message)
	account.load_account()
	_build()
	_build_creation()
	_build_delete()
	_build_settings()
	_build_account()
	_refresh()
	if account.needs_account():
		account_overlay.visible = true
		account_name_edit.grab_focus()

func _build() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = UIStyle.INK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	if ResourceLoader.exists("res://assets/ui/menu_bg.png"):
		var art: TextureRect = TextureRect.new()
		art.texture = load("res://assets/ui/menu_bg.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		var shade: ColorRect = ColorRect.new()
		shade.color = Color(0.03, 0.04, 0.06, 0.28)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	ui_player = AudioStreamPlayer.new()
	ui_player.bus = &"SFX"
	add_child(ui_player)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	margin.add_child(column)

	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UIStyle.label("VÉU DE CINZAS", 46, UIStyle.PAPER, true))
	titles.add_child(UIStyle.label("Ashvale aguarda. Escolha quem atravessa o véu.", 19, UIStyle.MUTED))
	header.add_child(titles)
	var account_column: VBoxContainer = VBoxContainer.new()
	account_column.alignment = BoxContainer.ALIGNMENT_CENTER
	account_label = UIStyle.label("Conta local", 17, UIStyle.COPPER)
	account_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	account_column.add_child(account_label)
	account_column.add_child(UIStyle.label("Perfil único · 4 personagens", 15, UIStyle.MUTED))
	header.add_child(account_column)
	column.add_child(UIStyle.separator())

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	body.add_child(_build_modes())

	var slot_panel: PanelContainer = PanelContainer.new()
	slot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(slot_panel)
	var slot_column: VBoxContainer = VBoxContainer.new()
	slot_panel.add_child(slot_column)
	slot_column.add_child(UIStyle.label("JORNADA", 15, UIStyle.COPPER))
	slot_column.add_child(UIStyle.label("Personagens", 34, UIStyle.PAPER, true))
	slot_column.add_child(UIStyle.wrapped("Selecione um personagem para retomar a jornada ou crie um novo herói em um espaço livre.", UIStyle.MUTED))
	slot_grid = GridContainer.new()
	slot_grid.columns = 2
	slot_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slot_column.add_child(slot_grid)

	var footer: HBoxContainer = HBoxContainer.new()
	slot_column.add_child(footer)
	message_label = UIStyle.label("Seu progresso é salvo ao entrar ou sair do mundo.", 16, UIStyle.MUTED)
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(message_label)
	enter_button = UIStyle.button("Entrar no Véu", _enter_game)
	enter_button.custom_minimum_size.x = 220
	footer.add_child(enter_button)

	column.add_child(UIStyle.separator())
	var hint: HBoxContainer = HBoxContainer.new()
	column.add_child(hint)
	var hint_label: Label = UIStyle.label("Single-player offline · progresso local", 15, UIStyle.MUTED)
	hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_child(hint_label)
	hint.add_child(UIStyle.label("v0.7.0", 15, UIStyle.MUTED))

func _build_modes() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.heavy_box(18))
	panel.custom_minimum_size.x = 262
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	column.add_child(UIStyle.label("MODO DE JOGO", 15, UIStyle.COPPER))
	column.add_child(UIStyle.label("Single-player", 26, UIStyle.PAPER, true))
	column.add_child(UIStyle.wrapped("A jornada solo mantém o foco nas missões, classes e na reconstrução de Ashvale.", UIStyle.MUTED))
	var active_badge: PanelContainer = PanelContainer.new()
	active_badge.add_theme_stylebox_override("panel", UIStyle.box(Color("1c332e"), UIStyle.GREEN, 8))
	var active_row: HBoxContainer = HBoxContainer.new()
	active_badge.add_child(active_row)
	active_row.add_child(UIStyle.label("● ATIVO", 14, UIStyle.GREEN))
	active_row.add_child(UIStyle.label("mundo local", 14, UIStyle.MUTED))
	column.add_child(active_badge)
	column.add_child(UIStyle.separator())
	column.add_child(UIStyle.label("CO-OP", 15, UIStyle.COPPER))
	var coop: Button = UIStyle.button("Co-op — em breve", func() -> void: pass)
	coop.disabled = true
	coop.tooltip_text = "O co-op LAN será o último passo do plano."
	column.add_child(coop)
	column.add_child(UIStyle.wrapped("A segunda opção será liberada após o refinamento completo do single-player.", UIStyle.MUTED))
	column.add_child(UIStyle.separator())
	column.add_child(UIStyle.button("▶  Jogar", _enter_game))
	column.add_child(UIStyle.button("Configurações", _open_settings))
	column.add_child(UIStyle.button("Sair", func() -> void: get_tree().quit()))
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	column.add_child(UIStyle.label("CRÔNICA LOCAL", 15, UIStyle.COPPER))
	column.add_child(UIStyle.wrapped("As escolhas, missões e o progresso de cada herói ficam gravados nesta conta.", UIStyle.MUTED))
	return panel

func _refresh() -> void:
	if slot_grid == null:
		return
	UIStyle.clear(slot_grid)
	var rows: Array[Dictionary] = account.slots()
	for row: Dictionary in rows:
		slot_grid.add_child(_build_slot(row))
	var profile: Dictionary = account.snapshot.get("profiles", {}).get(AccountState.PROFILE_ID, {})
	var name: String = str(profile.get("name", "Conta local"))
	account_label.text = ("%s · %d/%d heróis" if account.has_account() else "Sem conta · %d/%d heróis") % [name, account.slots().filter(func(slot: Dictionary) -> bool: return not slot.empty).size(), AccountState.SLOTS]
	enter_button.disabled = not account.has_characters()
	if account.safe_mode:
		enter_button.disabled = true
		message_label.text = "Save inválido preservado. A conta não será sobrescrita."
		message_label.add_theme_color_override("font_color", UIStyle.RED)

func _build_slot(row: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 148)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border: Color = UIStyle.COPPER if bool(row.active) else Color("40525c")
	card.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.STEEL, border, 14))
	var column: VBoxContainer = VBoxContainer.new()
	card.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	top.add_child(UIStyle.label("ESPAÇO %d" % int(row.index), 14, UIStyle.COPPER))
	var status: Label = UIStyle.label("ATIVO" if bool(row.active) else ("LIVRE" if bool(row.empty) else "DORMENTE"), 13, UIStyle.GREEN if bool(row.active) else UIStyle.MUTED)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(status)
	if bool(row.empty):
		column.add_child(UIStyle.label("Espaço vazio", 24, UIStyle.PAPER, true))
		column.add_child(UIStyle.wrapped("Crie um herói para iniciar uma nova jornada em Ashvale.", UIStyle.MUTED))
		var create: Button = UIStyle.button("Criar personagem", _open_creation)
		create.disabled = account.safe_mode
		column.add_child(create)
		return card
	var identity: HBoxContainer = HBoxContainer.new()
	column.add_child(identity)
	var thumb: TextureRect = TextureRect.new()
	thumb.custom_minimum_size = Vector2(64, 80)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var specific: String = "res://assets/ui/portraits/%s_%s.png" % [str(row.class_id), str(row.get("presentation_id", "masculine"))]
	var fallback: String = "res://assets/ui/portraits/%s.png" % str(row.class_id)
	thumb.texture = load(specific) if ResourceLoader.exists(specific) else load(fallback)
	identity.add_child(thumb)
	var identity_text: VBoxContainer = VBoxContainer.new()
	identity.add_child(identity_text)
	identity_text.add_child(UIStyle.label(str(row.name), 26, UIStyle.PAPER, true))
	identity_text.add_child(UIStyle.label("%s · nível %d" % [str(row.class_name), int(row.level)], 17, UIStyle.COPPER))
	identity_text.add_child(UIStyle.label("Região: %s" % str(row.get("region_id", "ashvale")), 15, UIStyle.MUTED))
	var actions: HBoxContainer = HBoxContainer.new()
	column.add_child(actions)
	var choose: Button = UIStyle.button("Selecionado" if bool(row.active) else "Selecionar", _select_character.bind(str(row.id)))
	choose.disabled = bool(row.active)
	choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(choose)
	var remove: Button = UIStyle.button("Excluir", _ask_delete.bind(str(row.id)))
	remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(remove)
	return card

func _select_character(id: String) -> void:
	if account.select_character(id):
		_refresh()

func _enter_game() -> void:
	if not account.has_characters():
		message_label.text = "Crie um personagem antes de atravessar o véu."
		return
	play_requested.emit()
	get_tree().change_scene_to_file(GAME_SCENE)

func _on_message(text: String) -> void:
	if message_label != null:
		message_label.text = text
		message_label.add_theme_color_override("font_color", UIStyle.MUTED)

func _build_creation() -> void:
	creation_overlay = _overlay()
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	creation_overlay.get_node("Center").add_child(panel)
	var split: HBoxContainer = HBoxContainer.new()
	panel.add_child(split)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(column)
	var preview: VBoxContainer = VBoxContainer.new()
	preview.custom_minimum_size.x = 312
	split.add_child(preview)
	preview_portrait = TextureRect.new()
	preview_portrait.custom_minimum_size = Vector2(312, 248)
	preview_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.add_child(preview_portrait)
	preview_story = UIStyle.wrapped("", UIStyle.MUTED)
	preview.add_child(preview_story)
	preview_stats = UIStyle.wrapped("", UIStyle.COPPER)
	preview.add_child(preview_stats)
	preview.add_child(UIStyle.label("HABILIDADES", 14, UIStyle.COPPER))
	var skills_scroll: ScrollContainer = ScrollContainer.new()
	skills_scroll.custom_minimum_size = Vector2(0, 132)
	skills_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skills_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preview.add_child(skills_scroll)
	preview_skills = UIStyle.wrapped("", UIStyle.PAPER)
	preview_skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_scroll.add_child(preview_skills)
	column.add_child(UIStyle.label("NOVO HERÓI", 15, UIStyle.COPPER))
	column.add_child(UIStyle.label("Quem atravessa o véu?", 32, UIStyle.PAPER, true))
	column.add_child(UIStyle.wrapped("Escolha um nome e um caminho. Você poderá trocar de classe dentro do mundo, mas a jornada começa com a sua escolha.", UIStyle.MUTED))
	column.add_child(UIStyle.label("NOME", 14, UIStyle.COPPER))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "2 a 16 caracteres"
	name_edit.max_length = 16
	name_edit.custom_minimum_size.y = 44
	name_edit.add_theme_font_override("font", UIStyle.BODY)
	name_edit.add_theme_font_size_override("font_size", 20)
	name_edit.add_theme_stylebox_override("normal", UIStyle.box(UIStyle.INK, Color("40525c"), 10))
	name_edit.add_theme_stylebox_override("focus", UIStyle.box(UIStyle.INK, UIStyle.COPPER, 10))
	column.add_child(name_edit)
	column.add_child(UIStyle.label("CLASSE", 14, UIStyle.COPPER))
	var classes: HBoxContainer = HBoxContainer.new()
	column.add_child(classes)
	for id: String in CATALOG.classes:
		var definition: Dictionary = CATALOG.classes[id]
		var button: Button = UIStyle.button(str(definition.get("name", id)), _choose_class.bind(id))
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		class_buttons[id] = button
		classes.add_child(button)
	class_description = UIStyle.wrapped("", UIStyle.MUTED)
	column.add_child(class_description)
	column.add_child(UIStyle.label("APARÊNCIA", 14, UIStyle.COPPER))
	var presentations: HBoxContainer = HBoxContainer.new()
	column.add_child(presentations)
	for row: Dictionary in [
		{"id": "masculine", "label": "Masculina"},
		{"id": "feminine", "label": "Feminina"}
	]:
		var id: String = str(row.id)
		var button: Button = UIStyle.button(str(row.label), _choose_presentation.bind(id))
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		presentation_buttons[id] = button
		presentations.add_child(button)
	var appearance_hint: Label = UIStyle.wrapped("Vanguarda · Peasant   |   Patrulheiro · Ranger", UIStyle.MUTED)
	column.add_child(appearance_hint)
	column.add_child(UIStyle.label("COR DO CABELO / MANTO", 14, UIStyle.COPPER))
	var tints: HBoxContainer = HBoxContainer.new()
	column.add_child(tints)
	for tint_id: String in PlayerAppearanceCatalog.TINTS:
		var tint_button: Button = UIStyle.button(tint_id.capitalize(), _choose_tint.bind(tint_id))
		tint_button.toggle_mode = true
		tint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tint_button.modulate = PlayerAppearanceCatalog.tint_color(tint_id).lerp(Color.WHITE, 0.45)
		tint_buttons[tint_id] = tint_button
		tints.add_child(tint_button)
	_choose_tint(chosen_tint)
	creation_error = UIStyle.label("", 16, UIStyle.RED)
	column.add_child(creation_error)
	var actions: HBoxContainer = HBoxContainer.new()
	column.add_child(actions)
	var cancel: Button = UIStyle.button("Cancelar", _close_creation)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(cancel)
	var confirm: Button = UIStyle.button("Criar e entrar", _confirm_creation)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(confirm)
	creation_overlay.visible = false
	add_child(creation_overlay)

func _overlay() -> Control:
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.06, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	return overlay

func _open_creation() -> void:
	if account.safe_mode:
		return
	if account_overlay != null:
		account_overlay.visible = false
	name_edit.text = ""
	creation_error.text = ""
	_choose_class(str(CATALOG.starter.get("class_id", "vanguard")))
	_choose_presentation(PlayerAppearanceCatalog.DEFAULT_PRESENTATION)
	creation_overlay.visible = true
	name_edit.grab_focus()

func _close_creation() -> void:
	creation_overlay.visible = false

func _choose_class(id: String) -> void:
	chosen_class = id
	for key: Variant in class_buttons:
		class_buttons[key].button_pressed = str(key) == id
	var definition: Dictionary = CATALOG.classes.get(id, {})
	class_description.text = str(definition.get("description", ""))
	creation_error.text = ""
	_refresh_preview()

func _choose_presentation(id: String) -> void:
	if not PlayerAppearanceCatalog.PRESENTATIONS.has(id):
		return
	chosen_presentation = id
	for key: Variant in presentation_buttons:
		presentation_buttons[key].button_pressed = str(key) == id
	creation_error.text = ""
	_refresh_preview()

func _confirm_creation() -> void:
	if not _create_character_from_form():
		return
	creation_overlay.visible = false
	_refresh()
	_enter_game()

func _create_character_from_form() -> bool:
	var problem: String = account.validate_name(name_edit.text)
	if not problem.is_empty():
		creation_error.text = problem
		return false
	if chosen_class.is_empty():
		creation_error.text = "Escolha uma classe."
		return false
	if not account.create_character(name_edit.text, chosen_class, chosen_presentation, chosen_tint):
		creation_error.text = message_label.text
		return false
	return true

func _build_delete() -> void:
	delete_overlay = _overlay()
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 430
	delete_overlay.get_node("Center").add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	column.add_child(UIStyle.label("CONFIRMAR EXCLUSÃO", 15, UIStyle.RED))
	delete_label = UIStyle.label("", 24, UIStyle.PAPER, true)
	column.add_child(delete_label)
	column.add_child(UIStyle.wrapped("O progresso deste personagem será removido. Esta ação não pode ser desfeita.", UIStyle.MUTED))
	var actions: HBoxContainer = HBoxContainer.new()
	column.add_child(actions)
	var cancel: Button = UIStyle.button("Manter personagem", _close_delete)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(cancel)
	var confirm: Button = UIStyle.button("Excluir", _confirm_delete)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(confirm)
	delete_overlay.visible = false
	add_child(delete_overlay)

func _ask_delete(id: String) -> void:
	delete_id = id
	var character: Dictionary = account.snapshot.characters.get(id, {})
	delete_label.text = "Excluir %s?" % str(character.get("name", "este herói"))
	delete_overlay.visible = true

func _close_delete() -> void:
	delete_overlay.visible = false
	delete_id = ""

func _confirm_delete() -> void:
	if delete_id.is_empty():
		return
	account.delete_character(delete_id)
	delete_id = ""
	delete_overlay.visible = false
	_refresh()

func _build_settings() -> void:
	settings.load_settings()
	settings_overlay = _overlay()
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 500
	settings_overlay.get_node("Center").add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	column.add_child(UIStyle.label("CONFIGURAÇÕES", 15, UIStyle.COPPER))
	column.add_child(UIStyle.label("Ajustes locais", 30, UIStyle.PAPER, true))
	column.add_child(UIStyle.label("Resolução", 16, UIStyle.MUTED))
	resolution_option = OptionButton.new()
	for res: Vector2i in GameSettings.RESOLUTIONS:
		resolution_option.add_item("%d × %d" % [res.x, res.y])
	resolution_option.selected = settings.resolution_index
	column.add_child(resolution_option)
	fullscreen_toggle = CheckButton.new()
	fullscreen_toggle.text = "Tela cheia"
	fullscreen_toggle.button_pressed = settings.fullscreen
	column.add_child(fullscreen_toggle)
	column.add_child(UIStyle.label("Qualidade de efeitos (sombras, névoa, partículas)", 16, UIStyle.MUTED))
	quality_option = OptionButton.new()
	for label: String in GameSettings.QUALITIES:
		quality_option.add_item(label)
	quality_option.selected = settings.quality
	column.add_child(quality_option)
	volume_slider = _volume_row(column, "Volume geral", settings.volume_master)
	sfx_slider = _volume_row(column, "Efeitos sonoros", settings.volume_sfx)
	ambience_slider = _volume_row(column, "Ambiente", settings.volume_ambience)
	column.add_child(UIStyle.wrapped("As preferências ficam salvas neste computador e valem para todas as jornadas da conta.", UIStyle.MUTED))
	var close: Button = UIStyle.button("Voltar", _close_settings)
	column.add_child(close)
	resolution_option.item_selected.connect(func(i: int) -> void: settings.resolution_index = i; _apply_settings())
	quality_option.item_selected.connect(func(i: int) -> void: settings.quality = i; _apply_settings())
	fullscreen_toggle.toggled.connect(func(on: bool) -> void: settings.fullscreen = on; _apply_settings())
	volume_slider.value_changed.connect(func(v: float) -> void: settings.volume_master = v; _apply_settings())
	sfx_slider.value_changed.connect(func(v: float) -> void: settings.volume_sfx = v; _apply_settings())
	ambience_slider.value_changed.connect(func(v: float) -> void: settings.volume_ambience = v; _apply_settings())
	settings.apply()
	settings_overlay.visible = false
	add_child(settings_overlay)

func _volume_row(column: VBoxContainer, label: String, value: float) -> HSlider:
	column.add_child(UIStyle.label(label, 16, UIStyle.MUTED))
	var slider: HSlider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = value
	slider.custom_minimum_size.y = 30
	column.add_child(slider)
	return slider

func _apply_settings() -> void:
	settings.apply()
	settings.save_settings()

func _open_settings() -> void:
	_play_ui("res://assets/audio/ui/ui_click.wav")
	settings_overlay.visible = true

func _close_settings() -> void:
	_apply_settings()
	settings_overlay.visible = false

func _play_ui(path: String) -> void:
	if ui_player == null or not ResourceLoader.exists(path):
		return
	ui_player.stream = load(path)
	ui_player.play()

func _build_account() -> void:
	account_overlay = _overlay()
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 480
	account_overlay.get_node("Center").add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	column.add_child(UIStyle.label("PRIMEIRA ABERTURA", 15, UIStyle.COPPER))
	column.add_child(UIStyle.label("Criar conta local", 32, UIStyle.PAPER, true))
	column.add_child(UIStyle.wrapped("Sua conta fica neste computador e guarda até 4 personagens. Escolha um nome para a conta.", UIStyle.MUTED))
	column.add_child(UIStyle.label("NOME DA CONTA", 14, UIStyle.COPPER))
	account_name_edit = LineEdit.new()
	account_name_edit.placeholder_text = "2 a 16 caracteres"
	account_name_edit.max_length = 16
	account_name_edit.custom_minimum_size.y = 44
	account_name_edit.add_theme_font_override("font", UIStyle.BODY)
	account_name_edit.add_theme_font_size_override("font_size", 20)
	account_name_edit.add_theme_stylebox_override("normal", UIStyle.box(UIStyle.INK, Color("40525c"), 10))
	account_name_edit.add_theme_stylebox_override("focus", UIStyle.box(UIStyle.INK, UIStyle.COPPER, 10))
	account_name_edit.text_submitted.connect(func(_t: String) -> void: _confirm_account())
	column.add_child(account_name_edit)
	account_error = UIStyle.label("", 16, UIStyle.RED)
	column.add_child(account_error)
	column.add_child(UIStyle.button("Criar conta", _confirm_account))
	account_overlay.visible = false
	add_child(account_overlay)

func _confirm_account() -> void:
	if account.create_account(account_name_edit.text):
		_play_ui("res://assets/audio/ui/ui_confirm.wav")
		account_overlay.visible = false
		_refresh()
	else:
		_play_ui("res://assets/audio/ui/ui_error.wav")
		account_error.text = message_label.text

func _refresh_preview() -> void:
	if preview_portrait == null or chosen_class.is_empty():
		return
	var specific: String = "res://assets/ui/portraits/%s_%s.png" % [chosen_class, chosen_presentation]
	var fallback: String = "res://assets/ui/portraits/%s.png" % chosen_class
	preview_portrait.texture = load(specific) if ResourceLoader.exists(specific) else load(fallback)
	var definition: Dictionary = CATALOG.classes.get(chosen_class, {})
	preview_story.text = str(definition.get("story", definition.get("description", "")))
	preview_stats.text = "Ataque %d · Defesa %d · Vida %d · Velocidade %.1f · Crítico %d%%" % [int(definition.get("attack", 0)), int(definition.get("defense", 0)), int(definition.get("health", 0)), float(definition.get("speed", 0.0)), int(float(definition.get("critical", 0.0)) * 100.0)]
	var lines: Array[String] = ["Ataque básico — sempre disponível"]
	var rows: Array = []
	for id: String in CATALOG.skills:
		var skill: Dictionary = CATALOG.skills[id]
		if str(skill.get("class", "")) == chosen_class:
			rows.append(skill)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("slot", 0)) < int(b.get("slot", 0)))
	for skill: Dictionary in rows:
		lines.append("%s (Nv %d) — %s" % [str(skill.get("name", "")), int(skill.get("unlock_level", 1)), str(skill.get("description", ""))])
	preview_skills.text = "\n".join(lines)

func _choose_tint(tint_id: String) -> void:
	chosen_tint = PlayerAppearanceCatalog.normalize_tint(tint_id)
	for key: Variant in tint_buttons:
		tint_buttons[key].button_pressed = str(key) == chosen_tint
	if preview_portrait != null:
		preview_portrait.modulate = Color.WHITE.lerp(PlayerAppearanceCatalog.tint_color(chosen_tint), 0.18)
