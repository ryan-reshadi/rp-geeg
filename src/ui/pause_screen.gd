class_name PauseScreen
extends UIScreen

## Pause menu plus accessibility and camera settings.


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
	actions.add_child(UIKit.button("Save now", _save_now))
	actions.add_child(UIKit.button("Return to Bastion", _return_to_hub))

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.label("Settings", 18, UIKit.ACCENT))

	var settings := GameState.settings()
	_add_slider("Field of view", 60.0, 110.0, float(settings.get("fov", 82.0)), 1.0, _set_fov)
	_add_slider("Mouse sensitivity", 0.0008, 0.006, float(settings.get("mouse_sensitivity", 0.0022)), 0.0001, _set_sensitivity)
	_add_slider("Master volume", 0.0, 1.0, float(settings.get("master_volume", 0.8)), 0.05, _set_volume)
	_add_toggle("Invert Y", bool(settings.get("invert_y", false)), _set_invert)
	_add_toggle("Screen shake", bool(settings.get("screen_shake", true)), _set_shake)
	_add_toggle("Damage numbers", bool(settings.get("damage_numbers", true)), _set_numbers)
	_add_toggle("Start in first person", bool(settings.get("camera_default_first_person", false)), _set_first_person)

	body.add_child(UIKit.spacer(6))
	body.add_child(UIKit.button("Close  ·  Esc", close))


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
	check.button_pressed = value
	check.toggled.connect(callback)
	body.add_child(check)


func _set_fov(value: float) -> void:
	GameState.settings()["fov"] = value
	if hud != null and hud.player != null:
		hud.player.camera_rig.default_fov = value


func _set_sensitivity(value: float) -> void:
	GameState.settings()["mouse_sensitivity"] = value


func _set_volume(value: float) -> void:
	GameState.settings()["master_volume"] = value
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.001)))


func _set_invert(value: bool) -> void:
	GameState.settings()["invert_y"] = value


func _set_shake(value: bool) -> void:
	GameState.settings()["screen_shake"] = value
	if hud != null and hud.player != null:
		hud.player.camera_rig.shake_enabled = value


func _set_numbers(value: bool) -> void:
	GameState.settings()["damage_numbers"] = value


func _set_first_person(value: bool) -> void:
	GameState.settings()["camera_default_first_person"] = value


func refresh() -> void:
	pass
