extends Node

## Registers every gameplay action at boot. One file to read, no fragile project.godot
## InputMap block, and gamepad bindings stay next to their keyboard twin.

const KEY_BINDINGS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	"dash": [KEY_CTRL],
	"slide": [KEY_C],
	"ability_grenade": [KEY_G],
	"ability_melee": [KEY_Q],
	"ability_class": [KEY_F],
	"ability_super": [KEY_R],
	"secondary_attack": [KEY_X],
	"lock_on": [KEY_TAB],
	"toggle_view": [KEY_V],
	"interact": [KEY_E],
	"inventory": [KEY_I],
	"subclass": [KEY_K],
	"mission_board": [KEY_M],
	"pause": [KEY_ESCAPE],
	"debug_kill": [KEY_F10],
	"debug_respawn": [KEY_F9],
}

const MOUSE_BINDINGS := {
	"attack_light": [MOUSE_BUTTON_LEFT],
	"attack_heavy": [MOUSE_BUTTON_RIGHT],
	"secondary_attack": [MOUSE_BUTTON_XBUTTON1],
	"lock_on": [MOUSE_BUTTON_MIDDLE],
}

const JOY_BUTTON_BINDINGS := {
	"jump": [JOY_BUTTON_A],
	"sprint": [JOY_BUTTON_LEFT_STICK],
	"dash": [JOY_BUTTON_B],
	"attack_light": [JOY_BUTTON_X],
	"attack_heavy": [JOY_BUTTON_Y],
	"ability_grenade": [JOY_BUTTON_LEFT_SHOULDER],
	"ability_melee": [JOY_BUTTON_RIGHT_SHOULDER],
	"ability_class": [JOY_BUTTON_DPAD_DOWN],
	"ability_super": [JOY_BUTTON_DPAD_UP],
	"lock_on": [JOY_BUTTON_RIGHT_STICK],
	"toggle_view": [JOY_BUTTON_DPAD_RIGHT],
	"interact": [JOY_BUTTON_DPAD_LEFT],
	"pause": [JOY_BUTTON_START],
	"inventory": [JOY_BUTTON_BACK],
}

const JOY_AXIS_BINDINGS := {
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
	"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
}

var _registered := false


func _enter_tree() -> void:
	register_actions()


func register_actions() -> void:
	if _registered:
		return
	_registered = true
	var actions := {}
	for action in KEY_BINDINGS.keys():
		actions[action] = true
	for action in MOUSE_BINDINGS.keys():
		actions[action] = true
	for action in JOY_BUTTON_BINDINGS.keys():
		actions[action] = true
	for action in JOY_AXIS_BINDINGS.keys():
		actions[action] = true
	for action in actions.keys():
		_ensure_action(action)

	for action in KEY_BINDINGS.keys():
		for keycode in KEY_BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)

	for action in MOUSE_BINDINGS.keys():
		for button in MOUSE_BINDINGS[action]:
			var event := InputEventMouseButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)

	for action in JOY_BUTTON_BINDINGS.keys():
		for button in JOY_BUTTON_BINDINGS[action]:
			var event := InputEventJoypadButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)

	for action in JOY_AXIS_BINDINGS.keys():
		var binding: Array = JOY_AXIS_BINDINGS[action]
		var event := InputEventJoypadMotion.new()
		event.axis = binding[0]
		event.axis_value = binding[1]
		InputMap.action_add_event(action, event)


func _ensure_action(action: String) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.2)
