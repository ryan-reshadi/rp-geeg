class_name VFX
extends RefCounted

## Small, tween-driven effects built from primitives. No particle setup in scenes and no
## textures to import, so effects work in a headless build under test as well as on screen.


static func burst(parent: Node, position: Vector3, color: Color, radius: float = 1.6) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	mesh.radial_segments = 10
	mesh.rings = 6
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Palette.emissive(color, 3.5)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	instance.global_position = position
	var tween := instance.create_tween()
	tween.set_parallel(true)
	tween.tween_property(instance, "scale", Vector3.ONE * radius, 0.26)
	tween.tween_property(instance, "transparency", 1.0, 0.26)
	tween.chain().tween_callback(instance.queue_free)


static func shockwave(parent: Node, position: Vector3, color: Color, radius: float = 5.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.7
	mesh.outer_radius = 1.0
	mesh.rings = 24
	mesh.ring_segments = 8
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Palette.emissive(color, 1.5)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	instance.global_position = Vector3(position.x, position.y + 0.1, position.z)
	var tween := instance.create_tween()
	tween.set_parallel(true)
	tween.tween_property(instance, "scale", Vector3(radius, 1.0, radius), 0.45)
	tween.tween_property(instance, "transparency", 1.0, 0.45)
	tween.chain().tween_callback(instance.queue_free)


## A camera-facing ribbon, not a 1px line: beams and chains have to read as a super.
static func arc(parent: Node, from: Vector3, to: Vector3, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mesh := ImmediateMesh.new()
	var material := Palette.emissive(color, 3.2)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

	var right := Vector3.RIGHT
	var camera := parent.get_viewport().get_camera_3d()
	if camera != null:
		right = camera.global_transform.basis.x.normalized()
	var local_right := (instance.global_transform.basis.inverse() * right).normalized() * 0.065

	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
	var segments := 8
	for index in range(segments + 1):
		var weight := float(index) / float(segments)
		var point := from.lerp(to, weight)
		point.y += sin(weight * PI) * 1.0 + randf_range(-0.15, 0.15)
		var local := instance.to_local(point)
		mesh.surface_add_vertex(local - local_right)
		mesh.surface_add_vertex(local + local_right)
	mesh.surface_end()
	var tween := instance.create_tween()
	tween.tween_property(instance, "transparency", 1.0, 0.32)
	tween.tween_callback(instance.queue_free)


static func damage_number(parent: Node, position: Vector3, amount: float, color: Color, crit: bool) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var label := Label3D.new()
	label.text = str(roundi(amount))
	label.font_size = 76 if crit else 52
	label.outline_size = 16
	label.modulate = color
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.0042
	label.render_priority = 10
	parent.add_child(label)
	label.global_position = position + Vector3(randf_range(-0.55, 0.55), 1.6, randf_range(-0.4, 0.4))
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position", label.global_position + Vector3(0, 1.4, 0), 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(label.queue_free)


static func trail(parent: Node, position: Vector3, color: Color) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var mesh := SphereMesh.new()
	mesh.radius = 0.4
	mesh.height = 0.8
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Palette.emissive(color, 3.0)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	instance.global_position = position
	var tween := instance.create_tween()
	tween.set_parallel(true)
	tween.tween_property(instance, "scale", Vector3(2.0, 0.2, 2.0), 0.3)
	tween.tween_property(instance, "transparency", 1.0, 0.3)
	tween.chain().tween_callback(instance.queue_free)
