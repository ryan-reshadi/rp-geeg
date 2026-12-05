extends Node

## Registers every gameplay action at boot. One file to read, no fragile project.godot
## InputMap block, and gamepad bindings stay next to their keyboard twin. Rebinds are
## stored in the save as one event per action and applied over the defaults.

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

## The actions the controls screen offers, in reading order.
const REBIND_ACTIONS := [
	["move_forward", "Move forward"],
	["move_back", "Move back"],
	["move_left", "Move left"],
	["move_right", "Move right"],
	["jump", "Jump"],
	["sprint", "Sprint"],
	["dash", "Dash"],
	["attack_light", "Light attack"],
	["attack_heavy", "Heavy attack"],
	["secondary_attack", "Secondary weapon"],
	["ability_grenade", "Grenade"],
	["ability_melee", "Charged melee"],
	["ability_class", "Class ability"],
	["ability_super", "Super"],
	["interact", "Interact"],
	["lock_on", "Lock on"],
	["toggle_view", "Toggle camera"],
	["inventory", "Loadout"],
	["subclass", "Subclass"],
	["mission_board", "Mission board"],
	["pause", "Pause"],
]

var _registered := false


func _enter_tree() -> void:
	register_actions()


func register_actions() -> void:
	_apply_defaults()
	_registered = true


func reset_to_defaults() -> void:
	_apply_defaults()


func _apply_defaults() -> void:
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


# --- rebinding -----------------------------------------------------------------

## Replaces only the events of the same device kind, so rebinding a key keeps the gamepad
## default and vice versa.
func set_binding(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action) or event == null:
		return
	var kind := event_kind(event)
	for existing in InputMap.action_get_events(action):
		if event_kind(existing) == kind:
			InputMap.action_erase_event(action, existing)
	InputMap.action_add_event(action, event)


func apply_overrides(bindings: Dictionary) -> void:
	for action in bindings.keys():
		if not InputMap.has_action(str(action)):
			continue
		var data: Dictionary = bindings[action]
		var event := _event_from_binding(data)
		if event != null:
			set_binding(str(action), event)


func describe_binding(action: String) -> String:
	if not InputMap.has_action(action):
		return "Unbound"
	var fallback := "Unbound"
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string((event as InputEventKey).physical_keycode)
		if event is InputEventMouseButton:
			fallback = _mouse_name((event as InputEventMouseButton).button_index)
		elif event is InputEventJoypadButton and fallback == "Unbound":
			fallback = "Pad %d" % (event as InputEventJoypadButton).button_index
	return fallback


static func event_kind(event: InputEvent) -> String:
	if event is InputEventKey:
		return "key"
	if event is InputEventMouseButton:
		return "mouse"
	if event is InputEventJoypadButton:
		return "joy_button"
	if event is InputEventJoypadMotion:
		return "joy_axis"
	return "other"


static func serialize_binding(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"type": "key", "index": (event as InputEventKey).physical_keycode}
	if event is InputEventMouseButton:
		return {"type": "mouse", "index": (event as InputEventMouseButton).button_index}
	if event is InputEventJoypadButton:
		return {"type": "joy_button", "index": (event as InputEventJoypadButton).button_index}
	if event is InputEventJoypadMotion:
		return {
			"type": "joy_axis",
			"index": (event as InputEventJoypadMotion).axis,
			"value": (event as InputEventJoypadMotion).axis_value,
		}
	return {}


func _event_from_binding(data: Dictionary) -> InputEvent:
	var kind := str(data.get("type", ""))
	var index := int(data.get("index", 0))
	match kind:
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = index
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = index
			return mouse
		"joy_button":
			var button := InputEventJoypadButton.new()
			button.button_index = index
			return button
		"joy_axis":
			var axis := InputEventJoypadMotion.new()
			axis.axis = index
			axis.axis_value = float(data.get("value", 1.0))
			return axis
	return null


func _mouse_name(button: int) -> String:
	match button:
		MOUSE_BUTTON_LEFT:
			return "Mouse Left"
		MOUSE_BUTTON_RIGHT:
			return "Mouse Right"
		MOUSE_BUTTON_MIDDLE:
			return "Mouse Middle"
		MOUSE_BUTTON_XBUTTON1:
			return "Mouse 4"
		MOUSE_BUTTON_XBUTTON2:
			return "Mouse 5"
	return "Mouse %d" % button
