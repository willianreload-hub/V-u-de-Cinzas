class_name DialogueBalloon
extends CanvasLayer
## Adapted from Dialogue Manager 4.2.0's example_balloon/example_balloon.gd.
## Copyright (c) Nathan Hoad and contributors; MIT. See
## res://addons/dialogue_manager/LICENSE.md for the complete license notice.

signal service_requested(service: String)
signal claim_requested
signal closed

@export var next_action: StringName = &"ui_accept"
@export var skip_action: StringName = &"ui_cancel"

var dialogue_resource: DialogueResource
var dialogue_line: DialogueLine:
	set(value):
		dialogue_line = value
		if is_instance_valid(dialogue_label):
			apply_dialogue_line()
	get:
		return dialogue_line
var temporary_game_states: Array = []
var is_waiting_for_input: bool = false
var _service_sent: bool = false

@onready var balloon: Control = %Balloon
@onready var character_label: RichTextLabel = %CharacterLabel
@onready var dialogue_label: DialogueLabel = %DialogueLabel
@onready var responses_menu: DialogueResponsesMenu = %ResponsesMenu
@onready var progress: Polygon2D = %Progress

var portrait: TextureRect
const PORTRAITS: Dictionary = {"Vigia Iara": "npc_iara", "Mestra Vael": "npc_vael", "Boticária Suri": "npc_suri", "Zelador Corvo": "npc_corvo", "Batedor Orin": "npc_orin", "Faroleiro Mael": "npc_mael"}

func _ready() -> void:
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 120)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Retrato pequeno DENTRO da caixa inferior (referência Diablo).
	portrait.anchor_left = 0.16
	portrait.anchor_top = 0.66
	portrait.anchor_right = 0.16
	portrait.anchor_bottom = 0.97
	portrait.offset_left = 30
	portrait.offset_right = 126
	portrait.offset_top = 30
	portrait.offset_bottom = -30
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	balloon.hide()
	balloon.theme = UIStyle.build_theme()
	var panel: PanelContainer = balloon.get_node("Panel") as PanelContainer
	if panel != null:
		panel.add_theme_stylebox_override("panel", UIStyle.panel_box(18))
		# Conteúdo deslocado para abrir espaço ao retrato interno.
		var heavy: StyleBoxTexture = panel.get_theme_stylebox("panel") as StyleBoxTexture
		if heavy != null:
			heavy.content_margin_left = 148
			heavy.content_margin_top = 42
	var template: Button = responses_menu.get_node_or_null("ResponseExample") as Button
	if template != null:
		template.alignment = HORIZONTAL_ALIGNMENT_LEFT
		template.custom_minimum_size.y = 30
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var line_style: StyleBoxFlat = UIStyle.box(Color(0.10, 0.07, 0.05, 0.55) if state != "normal" else Color(0, 0, 0, 0.25), UIStyle.GOLD if state in ["hover", "focus"] else Color("4a3a28"), 6)
			template.add_theme_stylebox_override(state, line_style)
	balloon.gui_input.connect(_on_balloon_gui_input)
	if responses_menu.next_action.is_empty():
		responses_menu.next_action = next_action
	responses_menu.response_selected.connect(_on_response_selected)

func start(with_dialogue_resource: DialogueResource = null, cue: String = "", extra_game_states: Array = []) -> void:
	temporary_game_states = [self] + extra_game_states
	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource
	if not is_instance_valid(dialogue_resource):
		close()
		return
	dialogue_line = await dialogue_resource.get_next_dialogue_line(cue if not cue.is_empty() else "start", temporary_game_states)
	show()

func apply_dialogue_line() -> void:
	if not is_instance_valid(dialogue_line):
		close()
		return
	progress.hide()
	is_waiting_for_input = false
	balloon.focus_mode = Control.FOCUS_ALL
	balloon.grab_focus()
	character_label.visible = not dialogue_line.character.is_empty()
	character_label.text = tr(dialogue_line.character, "dialogue")
	var portrait_id: String = str(PORTRAITS.get(dialogue_line.character, ""))
	portrait.visible = not portrait_id.is_empty()
	if portrait.visible:
		portrait.texture = load("res://assets/ui/portraits/%s.png" % portrait_id)
	dialogue_label.hide()
	dialogue_label.dialogue_line = dialogue_line
	responses_menu.hide()
	responses_menu.responses = dialogue_line.responses
	balloon.show()
	dialogue_label.show()
	if not dialogue_line.text.is_empty():
		dialogue_label.type_out()
		await dialogue_label.finished_typing
	if not is_instance_valid(self) or not is_instance_valid(dialogue_line):
		return
	progress.visible = not dialogue_label.is_typing and dialogue_line.responses.is_empty()
	if dialogue_line.responses.size() > 0:
		balloon.focus_mode = Control.FOCUS_NONE
		responses_menu.show()
		responses_menu.focus_first_item()
	elif dialogue_line.time != "":
		var delay: float = dialogue_line.text.length() * 0.02 if dialogue_line.time == "auto" else dialogue_line.time.to_float()
		await get_tree().create_timer(delay).timeout
		next(dialogue_line.next_id)
	else:
		is_waiting_for_input = true
		balloon.focus_mode = Control.FOCUS_ALL
		balloon.grab_focus()

func next(next_id: String) -> void:
	if not is_instance_valid(dialogue_resource):
		close()
		return
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)

func _process(_delta: float) -> void:
	if dialogue_line != null:
		progress.visible = not dialogue_label.is_typing and dialogue_line.responses.is_empty() and not dialogue_line.has_tag("voice")

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.is_action_pressed(&"ui_cancel") or event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func _unhandled_input(_event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()

func _on_balloon_gui_input(event: InputEvent) -> void:
	if dialogue_label.is_typing and (event.is_action_pressed(skip_action) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		get_viewport().set_input_as_handled()
		dialogue_label.skip_typing()
		return
	if is_waiting_for_input and dialogue_line.responses.is_empty() and event.is_action_pressed(next_action):
		get_viewport().set_input_as_handled()
		next(dialogue_line.next_id)

func _on_response_selected(response: DialogueResponse) -> void:
	if not _service_sent and is_instance_valid(response):
		if response.has_tag("claim"):
			claim_requested.emit()
		var service: String = response.get_tag_value("service")
		if not service.is_empty():
			_service_sent = true
			service_requested.emit(service)
	next(response.next_id)

func close() -> void:
	closed.emit()
	queue_free()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(dialogue_label) and is_instance_valid(dialogue_line):
		var ratio: float = dialogue_label.visible_ratio
		await dialogue_line.refresh()
		if ratio < 1.0:
			dialogue_label.skip_typing()
