class_name WeaponMesh
extends RefCounted

## Procedural weapon silhouettes so every family reads differently without an imported
## mesh. All share the toon palette; the accent follows the weapon's element.


static func build(kind: String, accent: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "WeaponMesh"
	match kind:
		"staff":
			_add(root, _cylinder(0.04, 0.04, 1.5), Vector3(0, 0.05, 0), Vector3.ZERO, Palette.STEEL_DARK)
			_add(root, _sphere(0.085), Vector3(0, 0.82, 0), Vector3.ZERO, accent, 1.6)
		"scepter":
			_add(root, _cylinder(0.03, 0.03, 1.1), Vector3.ZERO, Vector3.ZERO, Palette.STEEL)
			_add(root, _box(Vector3(0.16, 0.22, 0.1)), Vector3(0, 0.62, 0), Vector3.ZERO, accent, 1.8)
		"chakram":
			_add(root, _torus(0.22, 0.05), Vector3(0, 0.2, 0), Vector3(PI * 0.5, 0, 0), accent, 1.4)
		"focus":
			_add(root, _box(Vector3(0.16, 0.16, 0.16)), Vector3.ZERO, Vector3(0, 0.6, 0), accent, 1.4)
			_add(root, _sphere(0.09), Vector3(0, 0.0, 0.1), Vector3.ZERO, Palette.ARCANE, 2.0)
		"glaive":
			_add(root, _cylinder(0.035, 0.035, 1.5), Vector3.ZERO, Vector3.ZERO, Palette.STEEL_DARK)
			_add(root, _box(Vector3(0.07, 0.07, 0.5)), Vector3(0, 0.9, 0), Vector3.ZERO, Palette.STEEL)
		"greatsword":
			_add(root, _box(Vector3(0.1, 1.25, 0.03)), Vector3(0, 0.72, 0), Vector3.ZERO, Palette.STEEL)
			_add(root, _box(Vector3(0.42, 0.07, 0.09)), Vector3(0, 0.12, 0), Vector3.ZERO, Palette.GOLD)
			_add(root, _cylinder(0.045, 0.045, 0.3), Vector3(0, -0.05, 0), Vector3.ZERO, Palette.STONE_DARK)
		"maul":
			_add(root, _cylinder(0.06, 0.06, 1.2), Vector3.ZERO, Vector3.ZERO, Palette.STONE_DARK)
			_add(root, _box(Vector3(0.34, 0.34, 0.34)), Vector3(0, 0.7, 0), Vector3(0, 0.4, 0), accent, 0.8)
		"mace":
			_add(root, _cylinder(0.05, 0.05, 0.9), Vector3.ZERO, Vector3.ZERO, Palette.STEEL_DARK)
			_add(root, _box(Vector3(0.22, 0.22, 0.22)), Vector3(0, 0.5, 0), Vector3(0, 0.6, 0), accent, 0.8)
		"shield":
			_add(root, _box(Vector3(0.62, 0.9, 0.09)), Vector3(0, 0.35, 0), Vector3.ZERO, Palette.STEEL_DARK)
			_add(root, _box(Vector3(0.4, 0.4, 0.03)), Vector3(0, 0.42, 0.06), Vector3(0, 0, 0.8), accent, 1.2)
		"axe":
			_add(root, _cylinder(0.04, 0.04, 0.8), Vector3.ZERO, Vector3.ZERO, Palette.STONE_DARK)
			_add(root, _box(Vector3(0.28, 0.3, 0.06)), Vector3(0.14, 0.35, 0), Vector3(0, 0, 0.3), Palette.STEEL)
		"daggers":
			_add(root, _box(Vector3(0.075, 0.62, 0.03)), Vector3(-0.08, 0.36, 0), Vector3(0, 0, 0.12), Palette.STEEL)
			_add(root, _box(Vector3(0.075, 0.62, 0.03)), Vector3(0.08, 0.36, 0), Vector3(0, 0, -0.12), Palette.STEEL)
		"katana":
			_add(root, _box(Vector3(0.045, 1.15, 0.02)), Vector3(0, 0.6, 0), Vector3(0, 0, 0.04), Palette.STEEL)
			_add(root, _cylinder(0.02, 0.02, 0.22), Vector3(0, -0.02, 0), Vector3(PI * 0.5, 0, 0), Palette.STONE_DARK)
		"spear":
			_add(root, _cylinder(0.03, 0.03, 1.55), Vector3(0, 0.05, 0), Vector3.ZERO, Palette.STONE_DARK)
			_add(root, _cone(0.075, 0.28), Vector3(0, 0.9, 0), Vector3.ZERO, accent, 1.0)
		"trident":
			_add(root, _cylinder(0.035, 0.035, 1.6), Vector3(0, 0.05, 0), Vector3.ZERO, Palette.STONE_DARK)
			_add(root, _box(Vector3(0.34, 0.04, 0.04)), Vector3(0, 0.86, 0), Vector3.ZERO, accent, 0.8)
			for offset in [-0.15, 0.0, 0.15]:
				_add(root, _cone(0.045, 0.26), Vector3(offset, 1.02, 0), Vector3.ZERO, accent, 1.2)
		"knives":
			for index in range(3):
				_add(root, _box(Vector3(0.03, 0.22, 0.01)), Vector3(-0.09 + index * 0.09, 0.1, 0), Vector3(0, 0, 0.2), Palette.STEEL)
		"bow":
			_add(root, _box(Vector3(0.32, 0.05, 0.05)), Vector3(0, 0.25, 0), Vector3(0, 0, 0.1), Palette.STONE_DARK)
			_add(root, _box(Vector3(0.03, 0.5, 0.02)), Vector3(0, 0.25, -0.02), Vector3.ZERO, accent, 1.0)
		_:
			_add(root, _box(Vector3(0.08, 0.9, 0.04)), Vector3(0, 0.45, 0), Vector3.ZERO, Palette.STEEL)
	return root


static func _add(
	parent: Node3D, mesh: Mesh, position: Vector3, rotation_value: Vector3, color: Color, emission: float = 0.0
) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Palette.toon(color, emission)
	instance.position = position
	instance.rotation = rotation_value
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	return mesh


static func _torus(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 16
	mesh.ring_segments = 6
	return mesh


static func _cone(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	return mesh
