class_name PauseScreen
extends UIScreen

## Pause menu, audio mix, accessibility settings and control rebinding.

var _listen_action := ""
var _listen_button: Button = null
var _binding_buttons := {}


func _build() -> void:
	body.add_child(UIKit.title("Paused"))
	body.add_child(UIKit.muted("The Emberfall Bastion is quiet. Take your time."))

	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 10)
	actions.add_theme_constant_override("v_separation", 8)
	body.add_child(actions)
	actions.add_child(UIKit.button("Resume", close))
	actions.add_child(UIKit.button("Loadout  ·  I", _open_inventory))
	actions.add_child(UIKit.button("Subclass  ·  K", _open_subclass))
	actions.add_child(UIKit.button("Mission board  ·  M", _open_missions))
	actions.add_child(UIKit.button("Map", _open_map))
	actions.add_child(UIKit.button("Save now", _save_now))
	actions.add_child(UIKit.button("Return to Bastion", _return_to_hub))

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.label("Settings", 18, UIKit.ACCENT))

	var settings := GameState.settings()
	_add_slider("Field of view", 60.0, 110.0, float(settings.get("fov", 82.0)), 1.0, _set_fov)
	_add_slider("Mouse sensitivity", 0.0008, 0.006, float(settings.get("mouse_sensitivity", 0.0022)), 0.0001, _set_sensitivity)
	_add_slider("Stick sensitivity", 1.0, 6.0, float(settings.get("stick_sensitivity", 2.6)), 0.1, _set_stick_sensitivity)
	_add_slider("Master volume", 0.0, 1.0, float(settings.get("master_volume", 0.8)), 0.05, _set_master)
	_add_slider("Music volume", 0.0, 1.0, float(settings.get("music_volume", 0.6)), 0.05, _set_music)
	_add_slider("Effects volume", 0.0, 1.0, float(settings.get("sfx_volume", 0.8)), 0.05, _set_sfx)
	_add_toggle("Invert Y", bool(settings.get("invert_y", false)), _set_invert)
	_add_toggle("Screen shake", bool(settings.get("screen_shake", true)), _set_shake)
	_add_toggle("Damage numbers", bool(settings.get("damage_numbers", true)), _set_numbers)
	_add_toggle("Start in first person", bool(settings.get("camera_default_first_person", false)), _set_first_person)

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.label("Accessibility", 18, UIKit.ACCENT))
	_add_toggle("Reduce motion (no shake, hit-stop or FOV kick)", bool(settings.get("reduce_motion", false)), _set_reduce_motion)
	_add_slider("Damage flash", 0.0, 1.0, float(settings.get("hit_flash", 0.6)), 0.05, _set_hit_flash)

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.label("Controls", 18, UIKit.ACCENT))
	body.add_child(UIKit.muted(
		"Click a binding, then press a key, mouse button or pad button. Escape cancels. Gamepad defaults are kept until you rebind a pad button."
	))

	var controls := GridContainer.new()
	controls.columns = 2
	controls.add_theme_constant_override("h_separation", 12)
	controls.add_theme_constant_override("v_separation", 6)
	body.add_child(controls)
	for entry in GameInput.REBIND_ACTIONS:
		var action: String = str(entry[0])
		controls.add_child(UIKit.label(str(entry[1]), 14, UIKit.MUTED))
		var binding_button := UIKit.button(GameInput.describe_binding(action))
		binding_button.custom_minimum_size = Vector2(240, 32)
		binding_button.pressed.connect(_start_rebind.bind(action, binding_button))
		controls.add_child(binding_button)
		_binding_buttons[action] = binding_button

	var reset_row := HBoxContainer.new()
	reset_row.add_theme_constant_override("separation", 8)
	body.add_child(reset_row)
	reset_row.add_child(UIKit.button("Reset controls", _reset_controls))

	body.add_child(UIKit.spacer(6))
	body.add_child(UIKit.button("Close  ·  Esc", close))


func _open_map() -> void:
	if hud != null:
		hud.open_screen("map")


func refresh() -> void:
	for action in _binding_buttons.keys():
		var button: Button = _binding_buttons[action]
		if is_instance_valid(button):
			button.text = GameInput.describe_binding(str(action))


func close() -> void:
	_cancel_rebind()
	super.close()


func _input(event: InputEvent) -> void:
	if _listen_action == "":
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			_cancel_rebind()
		else:
			_commit_rebind(key)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_commit_rebind(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		_commit_rebind(event)
		get_viewport().set_input_as_handled()


func _start_rebind(action: String, button: Button) -> void:
	if _listen_button != null and is_instance_valid(_listen_button) and _listen_action != "":
		_listen_button.text = GameInput.describe_binding(_listen_action)
	_listen_action = action
	_listen_button = button
	button.text = "Press a key…"
	GameState.binding_capture = true


func _commit_rebind(event: InputEvent) -> void:
	GameInput.set_binding(_listen_action, event)
	if not GameState.settings().has("bindings"):
		GameState.settings()["bindings"] = {}
	GameState.settings()["bindings"][_listen_action] = GameInput.serialize_binding(event)
	SaveSystem.save_game()
	var bound := GameInput.describe_binding(_listen_action)
	_finish_rebind()
	EventBus.notify.emit("Bound to %s" % bound)


func _cancel_rebind() -> void:
	if _listen_button != null and is_instance_valid(_listen_button) and _listen_action != "":
		_listen_button.text = GameInput.describe_binding(_listen_action)
	_listen_action = ""
	_listen_button = null
	GameState.binding_capture = false


func _finish_rebind() -> void:
	if _listen_button != null and is_instance_valid(_listen_button) and _listen_action != "":
		_listen_button.text = GameInput.describe_binding(_listen_action)
	_listen_action = ""
	_listen_button = null
	GameState.binding_capture = false


func _reset_controls() -> void:
	GameInput.reset_to_defaults()
	GameState.settings()["bindings"] = {}
	SaveSystem.save_game()
	refresh()
	EventBus.notify.emit("Controls reset to defaults")


func _open_inventory() -> void:
	hud.open_screen("inventory")


func _open_subclass() -> void:
	hud.open_screen("subclass")


func _open_missions() -> void:
	hud.open_screen("missions")


func _save_now() -> void:
	SaveSystem.save_game()
	EventBus.notify.emit("Progress saved")


func _return_to_hub() -> void:
	close()
	Audio.play_music("hub")
	if hud.main != null and hud.main.has_method("show_hub"):
		hud.main.call("show_hub")


func _add_slider(
	label_text: String, minimum: float, maximum: float, value: float, step: float, callback: Callable
) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.add_child(UIKit.label(label_text, 13, UIKit.MUTED))
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(420, 22)
	slider.value_changed.connect(callback)
	row.add_child(slider)
	body.add_child(row)


func _add_toggle(label_text: String, value: bool, callback: Callable) -> void:
	var check := CheckButton.new()
	check.text = label_text
	check.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	check.button_pressed = value
	check.toggled.connect(callback)
	body.add_child(check)


func _set_fov(value: float) -> void:
	GameState.settings()["fov"] = value
	if hud != null and hud.player != null:
		hud.player.camera_rig.default_fov = value


func _set_sensitivity(value: float) -> void:
	GameState.settings()["mouse_sensitivity"] = value


func _set_stick_sensitivity(value: float) -> void:
	GameState.settings()["stick_sensitivity"] = value


func _set_master(value: float) -> void:
	GameState.settings()["master_volume"] = value
	Audio.apply_settings()


func _set_music(value: float) -> void:
	GameState.settings()["music_volume"] = value
	Audio.apply_settings()


func _set_sfx(value: float) -> void:
	GameState.settings()["sfx_volume"] = value
	Audio.apply_settings()


func _set_invert(value: bool) -> void:
	GameState.settings()["invert_y"] = value


func _set_shake(value: bool) -> void:
	GameState.settings()["screen_shake"] = value
	_apply_camera_settings()


func _set_numbers(value: bool) -> void:
	GameState.settings()["damage_numbers"] = value


func _set_first_person(value: bool) -> void:
	GameState.settings()["camera_default_first_person"] = value


func _set_reduce_motion(value: bool) -> void:
	GameState.settings()["reduce_motion"] = value
	_apply_camera_settings()


func _set_hit_flash(value: float) -> void:
	GameState.settings()["hit_flash"] = value


func _apply_camera_settings() -> void:
	if hud == null or hud.player == null:
		return
	var shake := bool(GameState.settings().get("screen_shake", true))
	var reduce := bool(GameState.settings().get("reduce_motion", false))
	hud.player.camera_rig.shake_enabled = shake and not reduce
