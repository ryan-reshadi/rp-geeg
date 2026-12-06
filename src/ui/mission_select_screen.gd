class_name MissionSelectScreen
extends UIScreen

## Mission board. Missions are data; this screen just lists them and deploys.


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
	body.add_child(UIKit.title("Mission board"))
	body.add_child(UIKit.muted("Power matters. Gear below the mission's power level will feel soft; bring your best."))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(list)
	for mission in ContentDB.all_missions():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, mission.accent, 1, 8, 14))
		list.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 12)
		column.add_child(header)
		header.add_child(UIKit.label(mission.display_name, 20, mission.accent))
		header.add_child(UIKit.label("Power %d" % mission.power, 14, UIKit.MUTED))
		column.add_child(UIKit.muted(mission.description))
		column.add_child(UIKit.muted(
			"%d encounters · boss: %s · rewards %d XP, %d shards" % [
				mission.encounters.size(), mission.boss_name, mission.xp_reward, mission.shard_reward
			]
		))
		var unlocked := GameState.tutorial_ready_to_deploy()
		if not unlocked:
			column.add_child(UIKit.muted(
				"Locked until First Light is complete — %d steps left." % GameState.tutorial_remaining()
			))
		var deploy := UIKit.button("Deploy" if unlocked else "Locked · First Light")
		deploy.disabled = not unlocked
		deploy.pressed.connect(_deploy.bind(mission.id))
		column.add_child(deploy)
	body.add_child(UIKit.button("Close  ·  Esc", close))


func _deploy(mission_id: String) -> void:
	if hud != null and hud.main != null and hud.main.has_method("start_mission"):
		close()
		hud.main.call("start_mission", mission_id)
