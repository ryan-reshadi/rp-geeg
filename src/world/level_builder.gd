class_name LevelBuilder
extends RefCounted

## Builds the hub and mission arenas in code: floors, walls, cover, braziers, spawn
## markers and the interactables. One palette and one light rig keep them consistent.


static func setup_environment(root: Node3D) -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#171330")
	sky_material.sky_horizon_color = Color("#3d2540")
	sky_material.ground_bottom_color = Color("#08070d")
	sky_material.ground_horizon_color = Color("#2a1f30")
	sky_material.sun_angle_max = 12.0
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.9
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_light_color = Color("#241d33")
	environment.fog_density = 0.008
	environment.fog_sky_affect = 0.4
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.15
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.environment = environment
	root.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("#c8d2ff")
	sun.light_energy = 0.9
	sun.shadow_enabled = false
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_max_distance = 60.0
	root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.rotation_degrees = Vector3(-24, 140, 0)
	fill.light_color = Color("#6a7fd0")
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	root.add_child(fill)


static func solid_box(
	parent: Node3D,
	position: Vector3,
	size: Vector3,
	color: Color,
	collision: bool = true,
	emission: float = 0.0
) -> Node3D:
	var node: Node3D
	if collision:
		node = StaticBody3D.new()
		(node as StaticBody3D).collision_layer = 1
		(node as StaticBody3D).collision_mask = 0
	else:
		node = Node3D.new()
	parent.add_child(node)
	node.global_position = position

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = Palette.toon(color, emission)
	node.add_child(mesh_instance)

	if collision:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		node.add_child(shape)
	return node


static func build_hub(parent: Node3D, _main: Node) -> void:
	parent.name = "Hub"
	solid_box(parent, Vector3(0, -0.5, 0), Vector3(30, 1, 30), Palette.STONE_DARK)
	# Perimeter walls sit on the floor edge. They must not cross the floor itself.
	solid_box(parent, Vector3(0, 3.0, -15.0), Vector3(30, 6, 1), Palette.STONE)
	solid_box(parent, Vector3(0, 3.0, 15.0), Vector3(30, 6, 1), Palette.STONE)
	solid_box(parent, Vector3(-15.0, 3.0, 0), Vector3(1, 6, 30), Palette.STONE)
	solid_box(parent, Vector3(15.0, 3.0, 0), Vector3(1, 6, 30), Palette.STONE)
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var point := Vector3(cos(angle) * 11.0, 2.5, sin(angle) * 11.0)
		solid_box(parent, point, Vector3(1.0, 5, 1.0), Palette.STONE_LIGHT)
		_brazier(parent, point + Vector3(0, 2.5, 0), Palette.EMBER)

	# A single hearth light keeps the middle of the hall from going black.
	var hearth := OmniLight3D.new()
	hearth.light_color = Palette.EMBER.lerp(Color.WHITE, 0.35)
	hearth.light_energy = 1.1
	hearth.omni_range = 15.0
	hearth.shadow_enabled = false
	parent.add_child(hearth)
	hearth.global_position = Vector3(0, 6.0, -1.0)

	# Dais and mission board.
	solid_box(parent, Vector3(0, 0.2, -8.0), Vector3(7, 0.4, 5), Palette.STONE_LIGHT)
	solid_box(parent, Vector3(0, 1.6, -9.4), Vector3(4.2, 2.6, 0.4), Palette.STONE)
	solid_box(parent, Vector3(0, 2.7, -9.15), Vector3(3.4, 1.4, 0.12), Palette.EMBER, false, 1.4)
	_add_interactable(parent, Vector3(0, 0, -7.4), "MissionBoard")

	# Vendor counter.
	solid_box(parent, Vector3(7.5, 0.5, 4.0), Vector3(4, 1, 1.2), Palette.STONE_LIGHT)
	solid_box(parent, Vector3(7.5, 1.6, 4.0), Vector3(4.2, 0.25, 1.4), Palette.GOLD, false, 0.6)
	# Stall awning so the counter reads as a shop rather than a bare block.
	solid_box(parent, Vector3(7.5, 3.1, 4.0), Vector3(4.6, 0.12, 2.0), Palette.EMBER, false, 0.35)
	solid_box(parent, Vector3(5.7, 1.55, 4.8), Vector3(0.1, 3.1, 0.1), Palette.STEEL, false)
	solid_box(parent, Vector3(9.3, 1.55, 4.8), Vector3(0.1, 3.1, 0.1), Palette.STEEL, false)
	_add_interactable(parent, Vector3(7.5, 0, 5.2), "Vendor")

	# Crates, tucked into the south-west corner so the trainers have clear floor.
	solid_box(parent, Vector3(-13.1, 0.8, 7.2), Vector3(1.0, 1.6, 1.0), Palette.BONE)
	solid_box(parent, Vector3(-13.4, 0.4, 8.6), Vector3(1.0, 0.8, 1.0), Palette.STONE)
	solid_box(parent, Vector3(-12.5, 0.4, 9.8), Vector3(0.9, 0.8, 0.9), Palette.STONE)
	# Hanging banner: a pole with a crossbar and cloth, not a floating lamp.
	solid_box(parent, Vector3(0.2, 2.2, 5.6), Vector3(0.16, 4.4, 0.16), Palette.STEEL, false)
	solid_box(parent, Vector3(0.2, 4.3, 5.6), Vector3(1.7, 0.12, 0.12), Palette.STEEL, false)
	solid_box(parent, Vector3(0.2, 3.2, 5.53), Vector3(1.2, 2.0, 0.05), Palette.EMBER, false, 0.8)

	# The Bastion's people. Positions keep clear of the pillars and the player spawn.
	_add_npc(parent, Vector3(-5.0, 0, -6.2), "quest_giver", "Mara", "Keeper of the First Light", Color("#ffb070"))
	_add_npc(parent, Vector3(-8.9, 0, 2.4), "mage_trainer", "Sable", "Riftwarden · Mage", Color("#c9a0ff"))
	_add_npc(parent, Vector3(-8.2, 0, -2.0), "tank_trainer", "Brann", "Bulwark · Tank", Color("#ffd479"))
	_add_npc(parent, Vector3(-9.8, 0, 4.2), "rogue_trainer", "Vess", "Duelist · Rogue", Color("#8fe3ff"))
	_add_npc(parent, Vector3(11.2, 0, -3.2), "vault_keeper", "Orin", "Keeper of the Vault", Color("#9fe0c0"))
	_add_npc(parent, Vector3(3.8, 0, 7.0), "wayfinder", "Iona", "Wayfinder", Color("#7fd0ff"))

	# Training range: three dummies and a live tally, behind the spawn point.
	_add_training_range(parent, Vector3(9, 0, 12.3))



static func build_outpost(parent: Node3D, _main: Node) -> void:
	parent.name = "Outpost"
	var stone := Color("#2f4a55")
	var stone_light := Color("#3c5a66")
	var stone_dark := Color("#23343d")
	var sea := Color("#6fd6c6")

	solid_box(parent, Vector3(0, -0.5, 0), Vector3(24, 1, 24), stone_dark)
	solid_box(parent, Vector3(0, 2.5, -12.0), Vector3(24, 5, 0.8), stone)
	solid_box(parent, Vector3(0, 2.5, 12.0), Vector3(24, 5, 0.8), stone)
	solid_box(parent, Vector3(-12.0, 2.5, 0), Vector3(0.8, 5, 24), stone)
	solid_box(parent, Vector3(12.0, 2.5, 0), Vector3(0.8, 5, 24), stone)
	solid_box(parent, Vector3(0, 1.2, -11.55), Vector3(20, 0.12, 0.1), sea, false, 1.1)

	for index in range(4):
		var angle := TAU * float(index) / 4.0 + PI * 0.25
		var point := Vector3(cos(angle) * 9.0, 2.5, sin(angle) * 9.0)
		solid_box(parent, point, Vector3(1.0, 5, 1.0), stone_light)
		_brazier(parent, point + Vector3(0, 2.5, 0), sea)

	var light := OmniLight3D.new()
	light.light_color = sea.lerp(Color.WHITE, 0.3)
	light.light_energy = 1.2
	light.omni_range = 14.0
	light.shadow_enabled = false
	parent.add_child(light)
	light.global_position = Vector3(0, 6.0, 0)

	# Mission board on a low dais.
	solid_box(parent, Vector3(0, 0.2, -7.0), Vector3(6, 0.4, 4), stone_light)
	solid_box(parent, Vector3(0, 1.6, -8.2), Vector3(3.6, 2.4, 0.3), stone)
	solid_box(parent, Vector3(0, 2.6, -8.0), Vector3(3.0, 1.2, 0.1), sea, false, 1.2)
	_add_interactable(parent, Vector3(0, 0, -6.6), "MissionBoard")

	# Broker stall and the waystone back to the Bastion.
	solid_box(parent, Vector3(6.5, 0.5, 1.5), Vector3(3.6, 1, 1.2), stone_light)
	solid_box(parent, Vector3(6.5, 1.6, 1.5), Vector3(3.8, 0.22, 1.4), sea, false, 0.5)
	solid_box(parent, Vector3(6.5, 3.0, 1.5), Vector3(4.2, 0.12, 1.9), Color("#2f7f78"), false, 0.3)
	_add_interactable(parent, Vector3(6.5, 0, 2.6), "TideVendor")

	solid_box(parent, Vector3(-6.5, 0.7, 1.5), Vector3(1.2, 1.4, 1.2), stone_light)
	solid_box(parent, Vector3(-6.5, 1.6, 1.42), Vector3(0.8, 0.7, 0.08), sea, false, 1.4)
	_add_interactable(parent, Vector3(-6.5, 0, 2.4), "MapStone")

	_add_npc(parent, Vector3(4.3, 0, 5.4), "tidewarden", "Yara", "Tidewarden of Glassfall", Color("#6fd6c6"))
	_coast_decor(parent, 11.0)


static func build_mission_arena(parent: Node3D, mission: MissionDef) -> void:
	parent.name = "Arena"
	var accent := mission.accent
	var radius := mission.arena_radius
	var coast := mission.destination_id == "glassfall"
	var floor_color := Color("#1f3038") if coast else Palette.STONE_DARK
	var wall_color := Color("#2f4a55") if coast else Palette.STONE
	var light_color := Color("#3c5a66") if coast else Palette.STONE_LIGHT

	# Circular floor.
	var floor_body := StaticBody3D.new()
	floor_body.name = "ArenaFloor"
	floor_body.collision_layer = 1
	parent.add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = 1.0
	cylinder.radial_segments = 32
	floor_mesh.mesh = cylinder
	floor_mesh.material_override = Palette.toon(floor_color)
	floor_mesh.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_mesh)
	var floor_shape := CollisionShape3D.new()
	var floor_cylinder := CylinderShape3D.new()
	floor_cylinder.radius = radius
	floor_cylinder.height = 1.0
	floor_shape.shape = floor_cylinder
	floor_shape.position = Vector3(0, -0.5, 0)
	floor_body.add_child(floor_shape)

	# Ring wall built from segments so it reads as masonry.
	var segments := 24
	# Segment length follows the arc so the ring closes instead of leaving gaps.
	var segment_length := (TAU * (radius + 0.6) / float(segments)) * 1.18
	for index in range(segments):
		var angle := TAU * float(index) / float(segments)
		var point := Vector3(cos(angle) * (radius + 0.6), 3.0, sin(angle) * (radius + 0.6))
		var wall := solid_box(parent, point, Vector3(segment_length, 6.0, 1.4), wall_color)
		wall.rotation.y = -angle + PI * 0.5

	# Pillars and cover.
	for index in range(6):
		var angle := TAU * float(index) / 6.0 + 0.3
		var point := Vector3(cos(angle) * radius * 0.62, 3.0, sin(angle) * radius * 0.62)
		solid_box(parent, point, Vector3(1.6, 6.0, 1.6), light_color)
		_brazier(parent, point + Vector3(0, 3.0, 0), accent)

	# Center dais: boss stage.
	solid_box(parent, Vector3(0, 0.1, 0), Vector3(10, 0.4, 10), light_color)
	solid_box(parent, Vector3(0, 0.0, 0), Vector3(6, 0.2, 6), accent, false, 0.12)

	for index in range(8):
		var angle := TAU * float(index) / 8.0 + 0.4
		var point := Vector3(cos(angle) * radius * 0.78, 0.5, sin(angle) * radius * 0.78)
		solid_box(parent, point, Vector3(1.2, 1.0, 1.2), wall_color)

	if coast:
		_coast_decor(parent, radius * 0.55)

	# Stage light so the boss and its adds read against the dark floor.
	var stage := OmniLight3D.new()
	stage.light_color = accent.lerp(Color.WHITE, 0.35)
	stage.light_energy = 1.4
	stage.omni_range = 17.0
	stage.shadow_enabled = false
	parent.add_child(stage)
	stage.global_position = Vector3(0, 7.5, 0)

	# Entry arch behind the spawn point.
	solid_box(parent, Vector3(0, 2.4, radius * 0.92), Vector3(6, 4.8, 0.8), wall_color)
	solid_box(parent, Vector3(0, 3.6, radius * 0.9), Vector3(4.4, 2.4, 0.1), accent, false, 1.2)


## Wreck ribs and shallow tide pools. Decorative only, so the arena flow is unchanged.
static func _coast_decor(parent: Node3D, spread: float) -> void:
	for index in range(4):
		var angle := TAU * float(index) / 4.0 + 0.25
		var point := Vector3(cos(angle) * spread * 0.55, 0.035, sin(angle) * spread * 0.55)
		var pool := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.2
		disc.height = 0.07
		disc.radial_segments = 16
		pool.mesh = disc
		pool.material_override = Palette.emissive(Color("#2f7f78"), 0.7)
		parent.add_child(pool)
		pool.global_position = point


static func _brazier(parent: Node3D, position: Vector3, color: Color) -> void:
	var bowl := MeshInstance3D.new()
	var bowl_mesh := CylinderMesh.new()
	bowl_mesh.top_radius = 0.45
	bowl_mesh.bottom_radius = 0.25
	bowl_mesh.height = 0.5
	bowl.mesh = bowl_mesh
	bowl.material_override = Palette.toon(Palette.STEEL_DARK)
	parent.add_child(bowl)
	bowl.global_position = position

	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.28
	flame_mesh.height = 0.56
	flame.mesh = flame_mesh
	flame.material_override = Palette.emissive(color, 2.2)
	parent.add_child(flame)
	flame.global_position = position + Vector3(0, 0.45, 0)

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.7
	light.omni_range = 6.5
	light.shadow_enabled = false
	parent.add_child(light)
	light.global_position = position + Vector3(0, 0.8, 0)


static func _add_npc(
	parent: Node3D,
	position: Vector3,
	conversation_id: String,
	display_name: String,
	role: String,
	accent: Color
) -> void:
	var node := Node3D.new()
	node.name = display_name
	node.set_script(load("res://src/world/interactables/npc.gd"))
	node.set("conversation_id", conversation_id)
	node.set("display_name", display_name)
	node.set("role", role)
	node.set("accent", accent)
	parent.add_child(node)
	node.global_position = position
	node.look_at(Vector3(0, node.global_position.y, 0), Vector3.UP)


static func _add_training_range(parent: Node3D, position: Vector3) -> void:
	var node := Node3D.new()
	node.name = "TrainingRange"
	node.set_script(load("res://src/world/training_range.gd"))
	parent.add_child(node)
	node.global_position = position


static func _add_interactable(parent: Node3D, position: Vector3, kind: String) -> void:
	var script: Script = null
	match kind:
		"MissionBoard":
			script = load("res://src/world/interactables/mission_board.gd")
		"Vendor":
			script = load("res://src/world/interactables/vendor.gd")
		"TideVendor":
			script = load("res://src/world/interactables/tide_vendor.gd")
		"MapStone":
			script = load("res://src/world/interactables/map_stone.gd")
		_:
			return
	var node := Node3D.new()
	node.set_script(script)
	node.name = kind
	parent.add_child(node)
	node.global_position = position
