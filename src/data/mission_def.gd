class_name MissionDef
extends Resource

## Encounter chain plus boss. `encounters` entries are dictionaries:
## { id, name, objective, waves: Array[Array[String enemy ids]], boss: String }

@export var id := ""
@export var display_name := ""
@export var description := ""
@export var power := 10
@export var xp_reward := 250
@export var shard_reward := 120
@export var encounters: Array = []
@export var boss_id := ""
@export var boss_name := ""
@export var arena_radius := 22.0
@export var accent := Color("#ff6a3d")
## Destination grouping used by the map, board and saves.
@export var destination_id := "emberfall"
@export var marks_reward := 0
@export var rep_reward := 0
@export var requires_mission := ""
