extends Node

## JSON save in user://. Schema version on the profile drives migration; a corrupt or
## unreadable save falls back to a fresh profile instead of crashing the boot.

const SAVE_PATH := "user://profile.json"
const BACKUP_PATH := "user://profile.backup.json"

var last_error := ""
## True only when a real save file was read successfully. A first boot writes a
## default profile, but that must not advertise Continue.
var loaded_existing := false
## Defaults to the real save; tests point this at a scratch file.
var save_path := SAVE_PATH


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()
	EventBus.mission_completed.connect(_on_mission_completed)
	EventBus.player_leveled.connect(func(_level: int) -> void: save_game())


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> bool:
	if GameState.profile == null:
		return false
	var payload := {
		"version": PlayerProfile.SCHEMA_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"profile": GameState.profile.to_dict(),
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		last_error = "could not open save for writing"
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_game() -> bool:
	loaded_existing = FileAccess.file_exists(save_path)
	if not loaded_existing:
		GameState.reset_profile()
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		last_error = "could not open save for reading"
		loaded_existing = false
		GameState.reset_profile()
		return false
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "save is not valid JSON"
		loaded_existing = false
		GameState.reset_profile()
		return false
	var data: Dictionary = parsed
	var version := int(data.get("version", 1))
	var profile_data: Dictionary = data.get("profile", {})
	var migrated := version < PlayerProfile.SCHEMA_VERSION
	if migrated:
		profile_data = _migrate(profile_data, version)
	GameState.boot(PlayerProfile.from_dict(profile_data))
	GameInput.apply_overrides(GameState.settings().get("bindings", {}))
	# Persist the migration immediately so the old gear stash does not come back.
	if migrated:
		save_game()
	return true


## Migrations are additive: each step only fills in what the old schema lacked.
func _migrate(profile_data: Dictionary, from_version: int) -> Dictionary:
	var data := profile_data.duplicate(true)
	if from_version < 2:
		if not data.has("fragments"):
			data["fragments"] = []
		if not data.has("aspects"):
			data["aspects"] = []
		var inventory: Dictionary = data.get("inventory", {})
		if not inventory.has("equipped"):
			inventory["equipped"] = {}
		data["inventory"] = inventory
	if from_version < 3:
		if not data.has("tutorial"):
			data["tutorial"] = {"move": false, "melee": false, "ability": false, "super": false, "deploy": false}
		if not data.has("quest_claimed"):
			data["quest_claimed"] = false
		if not data.has("transmog"):
			data["transmog"] = {}
	if from_version < 4:
		if not data.has("marks"):
			data["marks"] = 0
		if not data.has("reputation"):
			data["reputation"] = {"glassfall": 0}
		if not data.has("completed_missions"):
			data["completed_missions"] = []
	if from_version < 5:
		if not data.has("character_name"):
			data["character_name"] = "Wanderer"
	return data


func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		var backup := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
		if backup != null:
			backup.store_string(FileAccess.get_file_as_string(save_path))
			backup.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


func _on_mission_completed(_mission_id: String) -> void:
	save_game()
