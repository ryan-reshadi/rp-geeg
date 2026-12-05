class_name Grenade
extends Node3D

## Thrown elemental grenade: arcs to a target point, bursts for area damage and
## elemental buildup, and leaves a frost floor if it is an Ice grenade.

var element := Elements.FIRE
var damage := 60.0
var radius := 3.4
var thrower: Node = null
var start := Vector3.ZERO
var target := Vector3.ZERO
var frost_floor := false

var _velocity := Vector3.ZERO
var _timer := 0.0
var _exploded := false


func _ready() -> void:
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	mesh_instance.mesh = sphere
	mesh_instance.material_override = Palette.emissive(Elements.color_of(element), 3.0)
	add_child(mesh_instance)
	global_position = start
	var flat := target - start
	var distance := Vector2(flat.x, flat.z).length()
	var air_time := clampf(distance / 16.0, 0.35, 1.4)
	_velocity = Vector3(flat.x / air_time, (flat.y + 0.5 * 26.0 * air_time * air_time) / air_time, flat.z / air_time)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_timer += delta
	_velocity.y -= 26.0 * delta
	global_position += _velocity * delta
	if global_position.y <= 0.25 or _timer > 2.2:
		_explode()


func _explode() -> void:
	_exploded = true
	var center := global_position
	var targets := Combat.enemies_in_radius(get_tree(), center, radius)
	Combat.damage_targets(targets, damage, element, thrower, 55.0, "grenade")
	VFX.burst(get_parent(), center, Elements.color_of(element), radius)
	VFX.shockwave(get_parent(), center, Elements.color_of(element), radius)
	if frost_floor:
		var field := Area3D.new()
		field.set_script(load("res://src/abilities/frost_field.gd"))
		field.set("duration", 5.0)
		field.set("radius", radius)
		field.set("owner_player", thrower)
		get_parent().add_child(field)
		field.global_position = Vector3(center.x, 0.1, center.z)
	if thrower != null and thrower is Player:
		(thrower as Player).camera_rig.shake(0.12)
	queue_free()
