class_name MissionSelectScreen
extends UIScreen

## Mission board for the place the player is standing in. Missions are data; the board
## filters by destination, shows rewards and refuses locked entries.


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
	var destination := ContentDB.destination(GameState.location)
	body.add_child(UIKit.title("Mission board · %s" % str(destination.get("name", "Bastion"))))
	body.add_child(UIKit.muted("Power matters. Gear below the mission's power level will feel soft; bring your best."))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(list)
	var missions := ContentDB.missions_for_destination(GameState.location)
	if missions.is_empty():
		body.add_child(UIKit.muted("Nothing is posted here. Try the waystone."))
	for mission in missions:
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
		if GameState.mission_completed(mission.id):
			header.add_child(UIKit.label("Cleared", 13, UIKit.ACCENT))
		column.add_child(UIKit.muted(mission.description))
		column.add_child(UIKit.muted(_reward_line(mission)))
		var reason := GameState.mission_locked_reason(mission)
		if reason != "":
			column.add_child(UIKit.muted(reason))
		var deploy := UIKit.button("Deploy" if reason == "" else "Locked")
		deploy.disabled = reason != ""
		deploy.pressed.connect(_deploy.bind(mission.id))
		column.add_child(deploy)
	body.add_child(UIKit.button("Close  ·  Esc", close))


func _reward_line(mission: MissionDef) -> String:
	var parts := ["%d XP" % mission.xp_reward, "%d shards" % mission.shard_reward]
	if mission.marks_reward > 0:
		parts.append("%d Marks" % mission.marks_reward)
	if mission.rep_reward > 0:
		parts.append("+%d standing" % mission.rep_reward)
	var boss := mission.boss_name if mission.boss_name != "" else "none"
	return "%d encounters · boss: %s · %s" % [mission.encounters.size(), boss, ", ".join(parts)]


func _deploy(mission_id: String) -> void:
	var mission := ContentDB.get_mission(mission_id)
	if GameState.mission_locked_reason(mission) != "":
		return
	if hud != null and hud.main != null and hud.main.has_method("start_mission"):
		close()
		hud.main.call("start_mission", mission_id)
