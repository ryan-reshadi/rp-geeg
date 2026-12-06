extends Node

## Runtime game state: the profile, UI/pause flag, mission tracking and currency.

var profile: PlayerProfile = null
var ui_open := false
var binding_capture := false
var mission_active := false
var current_mission_id := ""
var mission_progress := {}
var runs_completed := 0
## Runtime location, not persisted: the game always boots into the Bastion.
var location := "emberfall"
var _booted := false

## The first-run flow. Deployment from the board or map waits for all five steps.
const TUTORIAL_STEPS := [
	{"id": "move", "text": "Walk 10 m"},
	{"id": "melee", "text": "Land a melee hit"},
	{"id": "ability", "text": "Use a grenade or class ability"},
	{"id": "super", "text": "Cast your super"},
	{"id": "deploy", "text": "Deploy on Cinder Vault"},
]
const TUTORIAL_REWARD := 150


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	profile = PlayerProfile.new()
	profile.ensure_valid()


func boot(loaded: PlayerProfile) -> void:
	profile = loaded
	profile.ensure_valid()
	_booted = true
	EventBus.player_stats_changed.emit()


func reset_profile() -> void:
	profile = PlayerProfile.new()
	profile.class_id = "mage"
	profile.subclass_id = "mage_fire"
	profile.ensure_valid()
	GearDB.beginner_loadout(profile)
	GameInput.reset_to_defaults()
	SaveSystem.save_game()
	EventBus.player_stats_changed.emit()


## Character creation's one runtime path: a fresh journey with the chosen name and
## class, the class's single basic weapon, and no carried progression. Settings and
## key bindings survive because they belong to the player, not the character.
func new_character(character_name: String, class_id: String) -> bool:
	if ContentDB.get_class_def(class_id) == null:
		return false
	var kept_settings: Dictionary = profile.settings.duplicate(true) if profile != null else {}
	var fresh := PlayerProfile.new()
	fresh.character_name = PlayerProfile.sanitize_name(character_name)
	fresh.class_id = class_id
	fresh.subclass_id = class_id + "_fire"
	fresh.ensure_valid()
	GearDB.beginner_loadout(fresh)
	if not kept_settings.is_empty():
		fresh.settings = kept_settings
	profile = fresh
	location = "emberfall"
	mission_active = false
	current_mission_id = ""
	mission_progress = {}
	runs_completed = 0
	EventBus.player_stats_changed.emit()
	return true


func stats() -> PlayerStats:
	return PlayerStats.build(profile)


func set_ui_open(open: bool) -> void:
	if ui_open == open:
		return
	ui_open = open
	get_tree().paused = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	EventBus.ui_state_changed.emit(open)


func toggle_ui(state: bool) -> void:
	set_ui_open(state)


func mark_tutorial(step: String) -> void:
	if profile == null or not profile.tutorial.has(step) or bool(profile.tutorial.get(step, false)):
		return
	profile.tutorial[step] = true
	EventBus.tutorial_changed.emit(step)
	# Saving is left to deployment, mission end and the pause menu so gameplay
	# checkpoints never write the profile mid-combat.


## First Light hands out a full super gauge, so its super step never waits on the
## meter. Any pending super step counts, even before the earlier steps are done.
func tutorial_super_pending() -> bool:
	if profile == null:
		return false
	return not bool(profile.tutorial.get("super", false))


## Deployment unlocks after the four in-hub steps; the deploy step itself is the first launch.
func tutorial_ready_to_deploy() -> bool:
	if profile == null:
		return false
	for step in TUTORIAL_STEPS:
		if str(step["id"]) == "deploy":
			continue
		if not bool(profile.tutorial.get(str(step["id"]), false)):
			return false
	return true


func tutorial_complete() -> bool:
	if profile == null:
		return false
	for step in TUTORIAL_STEPS:
		if not bool(profile.tutorial.get(str(step["id"]), false)):
			return false
	return true


func tutorial_remaining() -> int:
	if profile == null:
		return TUTORIAL_STEPS.size()
	var remaining := 0
	for step in TUTORIAL_STEPS:
		if not bool(profile.tutorial.get(str(step["id"]), false)):
			remaining += 1
	return remaining


## One path for trainers and tests; the class always lands on its fire subclass.
func set_class(new_class_id: String) -> bool:
	if profile == null or ContentDB.get_class_def(new_class_id) == null:
		return false
	if profile.class_id == new_class_id:
		return true
	profile.class_id = new_class_id
	profile.subclass_id = new_class_id + "_fire"
	profile.ensure_valid()
	GearDB.ensure_basic_weapon(profile)
	SaveSystem.save_game()
	EventBus.player_stats_changed.emit()
	return true


func claim_tutorial_reward() -> bool:
	if profile == null or profile.quest_claimed or not tutorial_complete():
		return false
	profile.quest_claimed = true
	add_shards(TUTORIAL_REWARD)
	SaveSystem.save_game()
	EventBus.player_stats_changed.emit()
	EventBus.notify.emit("First Light claimed — %d Ember Shards" % TUTORIAL_REWARD)
	return true


func set_location(destination_id: String) -> void:
	location = destination_id


func reputation_for(faction: String) -> int:
	if profile == null:
		return 0
	return int(profile.reputation.get(faction, 0))


func add_reputation(amount: int, faction: String = "glassfall") -> void:
	if profile == null or amount <= 0:
		return
	var before := TideMarket.rank_for(reputation_for(faction))
	profile.reputation[faction] = reputation_for(faction) + amount
	var after := TideMarket.rank_for(reputation_for(faction))
	if after > before:
		EventBus.notify.emit("Glassfall standing: %s" % TideMarket.rank_name(reputation_for(faction)))


func mission_completed(mission_id: String) -> bool:
	return profile != null and mission_id in profile.completed_missions


## Empty when deployable, otherwise the sentence the board and map show.
func mission_locked_reason(mission: MissionDef) -> String:
	if mission == null:
		return "Unknown activity"
	if not tutorial_ready_to_deploy():
		var left := tutorial_remaining()
		return "Finish First Light first — %d step%s left" % [left, "" if left == 1 else "s"]
	if mission.requires_mission != "" and not mission_completed(mission.requires_mission):
		var required := ContentDB.get_mission(mission.requires_mission)
		return "Clear %s first" % (required.display_name if required != null else mission.requires_mission)
	return ""


func add_xp(amount: int) -> void:
	if profile == null or amount <= 0:
		return
	EventBus.xp_gained.emit(amount)
	var levels := profile.add_xp(amount)
	if levels > 0:
		EventBus.player_leveled.emit(profile.level)
		EventBus.notify.emit("Level %d reached" % profile.level)
		SaveSystem.save_game()


func add_shards(amount: int) -> void:
	if profile == null:
		return
	profile.shards = maxi(profile.shards + amount, 0)


func spend_shards(amount: int) -> bool:
	if profile == null or profile.shards < amount:
		return false
	profile.shards -= amount
	return true


func infusion_cost(item: ItemInstance) -> int:
	if item == null:
		return 0
	return 25 * maxi(item.power, 1)


## Raises an owned item's power by one, spending Ember Shards. One path for UI and tests.
func infuse(item: ItemInstance) -> bool:
	if profile == null or item == null or item.power >= 60:
		return false
	var cost := infusion_cost(item)
	if not spend_shards(cost):
		return false
	item.power = clampi(item.power + 1, 1, 60)
	return true


func start_mission(mission_id: String) -> void:
	current_mission_id = mission_id
	mission_active = true
	mission_progress = {}
	EventBus.mission_started.emit(mission_id)


func finish_mission(mission_id: String) -> void:
	mission_active = false
	runs_completed += 1
	var mission := ContentDB.get_mission(mission_id)
	if mission == null:
		return
	add_xp(mission.xp_reward)
	add_shards(mission.shard_reward)
	if profile != null:
		profile.marks += mission.marks_reward
		add_reputation(mission.rep_reward, mission.destination_id)
		if mission.id not in profile.completed_missions:
			profile.completed_missions.append(mission.id)
	EventBus.mission_completed.emit(mission_id)
	SaveSystem.save_game()


func settings() -> Dictionary:
	return profile.settings if profile != null else {}


## Capture is disabled when the game is driven by an automated render pass, so the
## harness never steals the mouse from whoever is using the machine.
func wants_mouse_capture() -> bool:
	return not OS.get_cmdline_user_args().has("--no-mouse-capture")


func save_position() -> void:
	SaveSystem.save_game()
