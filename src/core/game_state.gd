extends Node

## Runtime game state: the profile, UI/pause flag, mission tracking and currency.

var profile: PlayerProfile = null
var ui_open := false
var binding_capture := false
var mission_active := false
var current_mission_id := ""
var mission_progress := {}
var runs_completed := 0
var _booted := false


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
	GearDB.starter_loadout(profile)
	GameInput.reset_to_defaults()
	SaveSystem.save_game()
	EventBus.player_stats_changed.emit()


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
