class_name RiftField
extends Area3D

## Mage class ability: a field that heals and empowers whoever stands in it.
## Shared by all three Mage subclasses, which is the point of a class ability.

var owner_player: Player = null
var duration := 8.0
var radius := 2.2
var heal_per_second := 14.0
var damage_bonus := 0.15
var _tick := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 3.0
	shape.shape = cylinder
	shape.position = Vector3(0, 1.5, 0)
	add_child(shape)

	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.08
	mesh.radial_segments = 24
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.emissive(Palette.ARCANE, 1.1)
	mesh_instance.position = Vector3(0, 0.06, 0)
	add_child(mesh_instance)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.92
	torus.outer_radius = radius
	torus.rings = 28
	ring.mesh = torus
	ring.material_override = Palette.emissive(Palette.ARCANE, 2.2)
	ring.position = Vector3(0, 0.12, 0)
	add_child(ring)


func _process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	if owner_player == null or not is_instance_valid(owner_player):
		return
	if owner_player.global_position.distance_to(global_position) <= radius + 0.4:
		owner_player.heal(heal_per_second * 0.25)
		owner_player.effects.grant_damage_buff(damage_bonus, 0.4)
