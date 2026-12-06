extends Node3D

## A hub NPC: robed figure, floating nameplate, one conversation, occasional barks.
## All content comes from DialogueDB; this node only presents it.

var conversation_id := ""
var display_name := ""
var role := ""
var accent := Color("#ffb070")

var _body: Node3D
var _bark_timer: Timer
var _bark_index := 0
var _bob := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()
	_bark_timer = Timer.new()
	_bark_timer.one_shot = true
	_bark_timer.wait_time = 22.0 + randf() * 12.0
	_bark_timer.timeout.connect(_bark)
	add_child(_bark_timer)
	_bark_timer.start()


func _process(delta: float) -> void:
	if _body == null:
		return
	_bob += delta
	_body.position.y = sin(_bob * 1.4) * 0.025


func interact(_player: Node) -> void:
	if conversation_id != "":
		EventBus.dialogue_requested.emit(conversation_id)


func _build_visual() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)

	var robe := MeshInstance3D.new()
	var robe_mesh := CylinderMesh.new()
	robe_mesh.top_radius = 0.3
	robe_mesh.bottom_radius = 0.52
	robe_mesh.height = 1.25
	robe_mesh.radial_segments = 12
	robe.mesh = robe_mesh
	robe.material_override = Palette.toon(accent.darkened(0.62))
	robe.position = Vector3(0, 0.62, 0)
	_body.add_child(robe)

	var shoulders := MeshInstance3D.new()
	var shoulder_mesh := SphereMesh.new()
	shoulder_mesh.radius = 0.36
	shoulder_mesh.height = 0.34
	shoulders.mesh = shoulder_mesh
	shoulders.material_override = Palette.toon(accent.darkened(0.35))
	shoulders.position = Vector3(0, 1.2, 0)
	_body.add_child(shoulders)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	head.mesh = head_mesh
	head.material_override = Palette.toon(Color("#d9c3a5"))
	head.position = Vector3(0, 1.55, 0)
	_body.add_child(head)

	# Hood rim and sash give each NPC one readable accent instead of a uniform blob.
	var sash := MeshInstance3D.new()
	var sash_mesh := BoxMesh.new()
	sash_mesh.size = Vector3(0.16, 0.9, 0.06)
	sash.mesh = sash_mesh
	sash.material_override = Palette.emissive(accent, 0.9)
	sash.position = Vector3(0.16, 1.0, -0.31)
	_body.add_child(sash)

	var staff := MeshInstance3D.new()
	var staff_mesh := CylinderMesh.new()
	staff_mesh.top_radius = 0.035
	staff_mesh.bottom_radius = 0.045
	staff_mesh.height = 1.8
	staff.mesh = staff_mesh
	staff.material_override = Palette.toon(Palette.STEEL_DARK)
	staff.position = Vector3(-0.48, 0.9, 0.05)
	staff.rotation.z = 0.08
	_body.add_child(staff)

	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 0.1
	crown_mesh.height = 0.2
	crown.mesh = crown_mesh
	crown.material_override = Palette.emissive(accent, 2.2)
	crown.position = Vector3(-0.52, 1.84, 0.05)
	_body.add_child(crown)

	var plate := Label3D.new()
	plate.text = "%s\n%s" % [display_name, role]
	plate.font_size = 34
	plate.pixel_size = 0.006
	plate.modulate = accent
	plate.outline_size = 8
	plate.outline_modulate = Color(0.03, 0.02, 0.05, 0.95)
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = false
	plate.position = Vector3(0, 2.15, 0)
	add_child(plate)


func _bark() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var near := player != null and player.global_position.distance_to(global_position) < 9.0
	if near and not GameState.ui_open:
		var line := DialogueDB.bark(conversation_id, _bark_index)
		_bark_index += 1
		if line != "":
			EventBus.notify.emit(line)
	_bark_timer.start(24.0 + randf() * 14.0)
