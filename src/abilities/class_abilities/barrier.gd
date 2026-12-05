class_name Barrier
extends StaticBody3D

## Tank class ability: a physical barrier that blocks bodies and projectiles.
## Shared by all three Tank subclasses.

var owner_player: Player = null
var duration := 9.0
var width := 3.2
var height := 2.4
var _chain_timer := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 0.35)
	shape.shape = box
	shape.position = Vector3(0, height * 0.5, 0)
	add_child(shape)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, height, 0.35)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.toon(Palette.GOLD, 0.25, 4.0)
	mesh_instance.position = Vector3(0, height * 0.5, 0)
	add_child(mesh_instance)

	var trim := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(width * 0.82, height * 0.82, 0.42)
	trim.mesh = trim_mesh
	trim.material_override = Palette.emissive(Palette.GOLD, 1.6)
	trim.position = Vector3(0, height * 0.5, 0)
	add_child(trim)


func _process(delta: float) -> void:
	duration -= delta
	_chain_timer -= delta
	if _chain_timer <= 0.0 and owner_player != null and is_instance_valid(owner_player):
		_chain_timer = 0.7
		if owner_player.mod("barrier_chain") > 0.0:
			for enemy in Combat.enemies_in_radius(get_tree(), global_position, 5.5):
				Combat.deal_damage(enemy, DamageInfo.make(16.0, Elements.LIGHTNING, owner_player, "barrier"))
				VFX.arc(
					get_parent(), global_position + Vector3(0, 1.2, 0), enemy.global_position,
					Elements.color_of(Elements.LIGHTNING)
				)
	if duration <= 0.0:
		VFX.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Palette.GOLD, 2.0)
		queue_free()
