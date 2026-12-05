class_name Projectile
extends Area3D

## Simple travelling hit. Used by enemy casters and the Rogue wristbow.

var start_position := Vector3.ZERO
var direction := Vector3.FORWARD
var speed := 24.0
var damage := 20.0
var element := Elements.NONE
var shooter: Node = null
var hostile := true
var lifetime := 3.0
var _spawned := false


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	monitoring = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	shape.shape = sphere
	add_child(shape)

	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.emissive(Elements.color_of(element), 3.0)
	add_child(mesh_instance)

	global_position = start_position
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta
	VFX.trail(get_parent(), global_position, Elements.color_of(element))


func _on_body_entered(body: Node3D) -> void:
	if body == shooter or body.is_in_group("projectile"):
		return
	if hostile and body.is_in_group("enemies"):
		return
	if not hostile and body.is_in_group("player"):
		return
	if body.has_method("take_damage"):
		var source: Node = null
		if is_instance_valid(shooter):
			source = shooter
		body.call("take_damage", DamageInfo.make(damage, element, source, "projectile"))
	VFX.burst(get_parent(), global_position, Elements.color_of(element), 0.9)
	queue_free()


func _on_area_entered(_area: Area3D) -> void:
	pass
