class_name SuperBase
extends Node

## Common lifecycle for all nine supers. Roaming supers tick for their duration;
## immediate supers do their work on activate and finish after their wind-down.
## Helpers here keep each individual super short and readable.

var player: Node3D = null
var duration := 6.0
var time_left := 0.0
var active := false
var tick_interval := 0.5
var _tick_timer := 0.0


func activate(player_node: Node3D) -> void:
	player = player_node
	active = true
	time_left = duration
	EventBus.super_activated.emit(super_id(), duration)
	_on_activate()


func super_id() -> String:
	return "super"


func finish() -> void:
	if not active:
		return
	active = false
	_on_end()
	EventBus.super_ended.emit(super_id())
	queue_free()


func _physics_process(delta: float) -> void:
	if not active:
		return
	time_left -= delta
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		_on_tick(tick_interval)
	_tick(delta)
	if time_left <= 0.0:
		finish()


# --- overridable hooks ---------------------------------------------------------

func _on_activate() -> void:
	pass


func _on_tick(_interval: float) -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _on_end() -> void:
	pass


# --- helpers -------------------------------------------------------------------

func forward() -> Vector3:
	if player == null:
		return Vector3.FORWARD
	return -player.global_transform.basis.z


func origin() -> Vector3:
	return player.global_position if player != null else Vector3.ZERO


func tree() -> SceneTree:
	return get_tree()


func mod(key: String, default_value: float = 0.0) -> float:
	if player != null and player.has_method("mod"):
		return float(player.call("mod", key, default_value))
	return default_value


func damage_area(
	center: Vector3, radius: float, damage: float, element: int, buildup: float = 0.0, keyword: String = ""
) -> float:
	var targets := Combat.enemies_in_radius(get_tree(), center, radius)
	return Combat.damage_targets(targets, damage, element, player, buildup, keyword)


func damage_cone(
	radius: float, angle: float, damage: float, element: int, buildup: float = 0.0, keyword: String = ""
) -> float:
	var targets := Combat.enemies_in_cone(get_tree(), origin(), forward(), radius, angle)
	return Combat.damage_targets(targets, damage, element, player, buildup, keyword)


func freeze_area(center: Vector3, radius: float) -> void:
	for enemy in Combat.enemies_in_radius(get_tree(), center, radius):
		var status = enemy.get("status")
		if status is StatusContainer:
			var container := status as StatusContainer
			container.freeze_multiplier = 1.0 + mod("freeze_duration")
			container.apply_buildup(Elements.ICE, 140.0)


func dash_to(target: Vector3) -> void:
	if player == null:
		return
	var offset := target - player.global_position
	player.global_position += Vector3(offset.x, 0.2, offset.z)


func spawn_wall(center: Vector3, wall_forward: Vector3, width: float = 3.2) -> void:
	var barrier := StaticBody3D.new()
	barrier.name = "IceWall"
	barrier.collision_layer = 1
	barrier.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(width, 2.4, 0.4)
	shape.shape = box_shape
	shape.position = Vector3(0, 1.2, 0)
	barrier.add_child(shape)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 2.4, 0.4)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.toon(Elements.color_of(Elements.ICE), 0.6)
	mesh_instance.position = Vector3(0, 1.2, 0)
	barrier.add_child(mesh_instance)
	get_parent().add_child(barrier)
	barrier.global_position = center - wall_forward * 1.2
	var flat := Vector3(wall_forward.x, 0.0, wall_forward.z)
	if flat.length() > 0.01:
		barrier.rotation.y = atan2(-flat.normalized().x, -flat.normalized().z)


func frost_floor(center: Vector3, radius: float) -> void:
	var field := Area3D.new()
	field.name = "FrostFloor"
	field.collision_layer = 0
	field.collision_mask = 2
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 0.4
	shape.shape = cylinder
	field.add_child(shape)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.05
	mesh.radial_segments = 24
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.emissive(Elements.color_of(Elements.ICE), 1.2)
	field.add_child(mesh_instance)
	mesh_instance.position = Vector3(0, -0.9, 0)
	field.set_script(preload("res://src/abilities/frost_field.gd"))
	get_parent().add_child(field)
	field.global_position = Vector3(center.x, center.y - 0.9, center.z)
