class_name MissionRunner
extends Node3D

## Encounter chain -> boss -> rewards. Mission definitions drive this entirely; a second
## mission needs data, not code.

signal mission_finished

var mission: MissionDef = null
var player: Player = null
var director: SpawnDirector = null
var boss: Boss = null
var encounter_index := -1
var state := "idle"


func start(mission_def: MissionDef, player_node: Player) -> void:
	mission = mission_def
	player = player_node
	director = SpawnDirector.new()
	director.name = "SpawnDirector"
	add_child(director)
	director.encounter_cleared.connect(_on_encounter_cleared)
	_begin_next_encounter()


func _begin_next_encounter() -> void:
	encounter_index += 1
	if encounter_index >= mission.encounters.size():
		_spawn_boss()
		return
	var encounter: Dictionary = mission.encounters[encounter_index]
	state = "encounter"
	EventBus.objective_changed.emit(str(encounter.get("objective", "Clear the arena")))
	director.begin(encounter, Vector3.ZERO, mission.arena_radius, mission.power)


func _on_encounter_cleared(_encounter_id: String) -> void:
	if player != null and player.is_alive():
		player.heal(player.health.max_health * 0.3)
		EventBus.notify.emit("Encounter cleared — health restored")
	_begin_next_encounter()


func _spawn_boss() -> void:
	if mission.boss_id == "":
		_complete_mission()
		return
	state = "boss"
	EventBus.objective_changed.emit("Defeat the %s" % mission.boss_name)
	var definition := ContentDB.get_enemy(mission.boss_id)
	if definition == null:
		return
	boss = Boss.new()
	boss.setup(definition, 1.0)
	add_child(boss)
	boss.global_position = Vector3(0, 1.2, 8.0)
	if player != null:
		boss.set_target(player)
	boss.died.connect(_on_boss_died)


func _on_boss_died(_enemy: Enemy) -> void:
	_complete_mission()


func _complete_mission() -> void:
	state = "complete"
	EventBus.objective_changed.emit("%s cleared" % mission.display_name)
	var rewards := Loot.roll_mission_reward(GameState.profile, mission)
	for item in rewards:
		if item != null and GameState.profile != null:
			GameState.profile.inventory.add(item)
			EventBus.loot_dropped.emit(item)
	GameState.finish_mission(mission.id)
	mission_finished.emit()
	var return_name := "Glassfall Outpost" if mission.destination_id == "glassfall" else "Bastion"
	EventBus.notify.emit("%s cleared — return to the %s" % [mission.display_name, return_name])


func remaining_enemies() -> int:
	if director != null and director.running:
		return director.enemies_remaining()
	if boss != null and is_instance_valid(boss) and boss.is_alive():
		return 1
	return 0
