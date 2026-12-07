class_name GameInput
extends Node

signal command(action: String)
signal world_clicked(position: Vector2)

func _ready() -> void:
	var mappings: Dictionary = {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "move_forward": [KEY_W, KEY_UP], "move_backward": [KEY_S, KEY_DOWN], "descend": [KEY_SHIFT]}
	for action: String in mappings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code: int in mappings[action]:
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = code
			if not InputMap.action_has_event(action, key):
				InputMap.action_add_event(action, key)

func direction() -> Vector3:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	return Vector3(input.x, 0, input.y)

func descend_held() -> bool:
	return Input.is_action_pressed("descend")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var actions: Dictionary = {KEY_1: "attack", KEY_2: "skill_1", KEY_3: "skill_2", KEY_4: "skill_3", KEY_5: "auto", KEY_T: "target", KEY_I: "inventory", KEY_P: "character", KEY_N: "summon", KEY_C: "collection", KEY_M: "mount", KEY_G: "glide", KEY_SPACE: "jump", KEY_E: "talk", KEY_ESCAPE: "close"}
		if actions.has(event.physical_keycode):
			command.emit(actions[event.physical_keycode])
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		world_clicked.emit(event.position)
