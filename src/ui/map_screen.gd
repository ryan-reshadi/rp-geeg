class_name MapScreen
extends UIScreen

## Wayfinding: two destinations, their standings, and the activities available where
## the player currently stands.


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
	body.add_child(UIKit.title("Wayfinding"))
	body.add_child(UIKit.muted("Two roads: the Bastion hearth and the Stormbound coast. Activities belong to the place you are standing in."))

	for destination_id in ContentDB.all_destinations():
		var destination := ContentDB.destination(destination_id)
		if destination.is_empty():
			continue
		var accent := Color.from_string(str(destination.get("accent", "#e0a94a")), UIKit.ACCENT)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, accent, 1, 8, 14))
		body.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		card.add_child(column)
		column.add_child(UIKit.label(str(destination.get("name", destination_id)), 20, accent))
		column.add_child(UIKit.muted(str(destination.get("tagline", ""))))
		if destination_id == "glassfall":
			var reputation := GameState.reputation_for(TideMarket.FACTION)
			column.add_child(UIKit.muted(
				"Stormbound standing: %s · %d · %d Marks" % [
					TideMarket.rank_name(reputation), reputation, GameState.profile.marks if GameState.profile != null else 0
				]
			))
		var here := GameState.location == destination_id
		if here:
			column.add_child(UIKit.muted("You are here."))
			var current := UIKit.button("Current location")
			current.disabled = true
			column.add_child(current)
			continue
		var locked := destination_id == "glassfall" and not GameState.tutorial_ready_to_deploy()
		var travel := UIKit.button("Locked · First Light" if locked else "Travel")
		travel.disabled = locked
		travel.pressed.connect(_travel.bind(destination_id))
		column.add_child(travel)

	var destination := ContentDB.destination(GameState.location)
	var heading := str(destination.get("name", "Activities"))
	body.add_child(UIKit.label("Activities · %s" % heading, 18, UIKit.TEXT))
	var missions := ContentDB.missions_for_destination(GameState.location)
	if missions.is_empty():
		body.add_child(UIKit.muted("Nothing posted here yet."))
	for mission in missions:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, mission.accent, 1, 8, 14))
		body.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 12)
		column.add_child(header)
		header.add_child(UIKit.label(mission.display_name, 20, mission.accent))
		header.add_child(UIKit.label("Power %d" % mission.power, 14, UIKit.MUTED))
		column.add_child(UIKit.muted(mission.description))
		column.add_child(UIKit.muted(_reward_line(mission)))
		var reason := GameState.mission_locked_reason(mission)
		if GameState.mission_active:
			reason = "In an activity — return to a destination first"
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
	return "%d encounters · %s" % [mission.encounters.size(), ", ".join(parts)]


func _travel(destination_id: String) -> void:
	if hud != null and hud.main != null and hud.main.has_method("travel_to"):
		close()
		hud.main.call("travel_to", destination_id)


func _deploy(mission_id: String) -> void:
	var mission := ContentDB.get_mission(mission_id)
	if mission == null or GameState.mission_locked_reason(mission) != "" or GameState.mission_active:
		return
	if hud != null and hud.main != null and hud.main.has_method("start_mission"):
		close()
		hud.main.call("start_mission", mission_id)
