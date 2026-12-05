class_name SpawnDirector
extends Node3D

## Runs a mission encounter: spawns each wave, waits for the arena to clear, then reports
## back so the mission can move to the next encounter.

signal encounter_cleared(encounter_id: String)

var encounter: Dictionary = {}
var arena_center := Vector3.ZERO
var arena_radius := 18.0
var power := 10
var wave_index := 0
var running := false
var alive: Array[Enemy] = []


func begin(encounter_data: Dictionary, center: Vector3, radius: float, mission_power: int) -> void:
	encounter = encounter_data
	arena_center = center
	arena_radius = radius
	power = mission_power
	wave_index = 0
	running = true
	_spawn_wave()


func _spawn_wave() -> void:
	var waves: Array = encounter.get("waves", [])
	if wave_index >= waves.size():
		_finish()
		return
	var wave: Array = waves[wave_index]
	wave_index += 1
	for enemy_id in wave:
		_spawn_enemy(str(enemy_id))
	EventBus.notify.emit("Wave %d" % wave_index)


func _spawn_enemy(enemy_id: String) -> void:
	var definition := ContentDB.get_enemy(enemy_id)
	if definition == null:
		return
	var enemy := Enemy.new()
	enemy.setup(definition, 1.0 + float(power) * 0.015)
	add_child(enemy)
	enemy.global_position = _spawn_position()
	enemy.died.connect(_on_enemy_died)
	alive.append(enemy)
	VFX.burst(get_parent(), enemy.global_position, definition.accent_color, 1.6)


func _spawn_position() -> Vector3:
	var player_node := Combat.player(get_tree())
	for attempt in range(12):
		var angle := randf() * TAU
		var radius := randf_range(arena_radius * 0.35, arena_radius * 0.8)
		var point := arena_center + Vector3(cos(angle) * radius, 0.6, sin(angle) * radius)
		if player_node == null or point.distance_to(player_node.global_position) > 8.0:
			return point
	return arena_center + Vector3(arena_radius * 0.6, 0.6, 0.0)


func _on_enemy_died(enemy: Enemy) -> void:
	alive.erase(enemy)
	call_deferred("_advance")


func _advance() -> void:
	if not running:
		return
	for enemy in alive:
		if enemy != null and is_instance_valid(enemy) and enemy.is_alive():
			return
	var waves: Array = encounter.get("waves", [])
	if wave_index < waves.size():
		_spawn_wave()
	else:
		_finish()


func _finish() -> void:
	running = false
	alive.clear()
	encounter_cleared.emit(str(encounter.get("id", "")))


func enemies_remaining() -> int:
	var count := 0
	for enemy in alive:
		if enemy != null and is_instance_valid(enemy) and enemy.is_alive():
			count += 1
	return count
