class_name MapScreen
extends UIScreen

## The Bastion map. One road out: Cinder Vault, once the first-run checklist is done.


func _build() -> void:
	_populate()


func refresh() -> void:
	if body == null:
		return
	UIKit.clear(body)
	_populate()
	if visible:
		focus_default()


func _populate() -> void:
	body.add_child(UIKit.title("The Bastion map"))
	body.add_child(UIKit.muted("The Bastion sits on one road. The Cinder Vault is at the end of it."))

	var home := PanelContainer.new()
	home.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, UIKit.ACCENT, 1, 8, 14))
	body.add_child(home)
	var home_column := VBoxContainer.new()
	home_column.add_theme_constant_override("separation", 4)
	home.add_child(home_column)
	home_column.add_child(UIKit.label("Emberfall Bastion", 20, UIKit.ACCENT))
	home_column.add_child(UIKit.muted("Hearth, trainers, vault, vendor and the mission board."))
	home_column.add_child(UIKit.muted("You are here." if not GameState.mission_active else "Return here from the pause menu."))

	for mission in ContentDB.all_missions():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, mission.accent, 1, 8, 14))
		body.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		column.add_child(UIKit.label(mission.display_name, 20, mission.accent))
		column.add_child(UIKit.muted(mission.description))
		var unlocked := GameState.tutorial_ready_to_deploy() or GameState.mission_active
		var deploy := UIKit.button("Deploy" if unlocked else "Locked · First Light (%d left)" % GameState.tutorial_remaining())
		deploy.disabled = not unlocked
		deploy.pressed.connect(_deploy.bind(mission.id))
		column.add_child(deploy)

	body.add_child(UIKit.label("Travel", 18, UIKit.TEXT))
	var return_row := HBoxContainer.new()
	return_row.add_theme_constant_override("separation", 10)
	body.add_child(return_row)
	var return_button := UIKit.button("Return to the Bastion")
	return_button.disabled = not GameState.mission_active
	return_button.pressed.connect(_return_home)
	return_row.add_child(return_button)

	body.add_child(UIKit.button("Close  ·  Esc", close))


func _deploy(mission_id: String) -> void:
	if not GameState.tutorial_ready_to_deploy():
		EventBus.notify.emit("Finish First Light before deploying")
		return
	if hud != null and hud.main != null and hud.main.has_method("start_mission"):
		close()
		hud.main.call("start_mission", mission_id)


func _return_home() -> void:
	if hud != null and hud.main != null and hud.main.has_method("show_hub"):
		close()
		hud.main.call("show_hub")
