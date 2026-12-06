class_name TrainingRange
extends Node3D

## Three respawning dummies and a live damage tally. Any damage a player deals is tallied
## through EventBus; press E at the range to reset.

const OFFSETS := [Vector3(-2.4, 0, 0), Vector3(0, 0, 0), Vector3(2.4, 0, 0)]

var total_damage := 0.0

var _label: Label3D
var _definition: EnemyDef
var _dummies: Array[Enemy] = []
var _first_hit_msec := 0


func _ready() -> void:
	add_to_group("interactable")
	_definition = _make_definition()
	_label = Label3D.new()
	_label.font_size = 42
	_label.pixel_size = 0.008
	_label.modulate = Palette.GOLD
	_label.outline_size = 10
	_label.outline_modulate = Color(0.03, 0.02, 0.05, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 2.3, 0)
	add_child(_label)
	EventBus.player_damage_dealt.connect(_on_player_damage)
	_update_label()
	for offset in OFFSETS:
		_spawn_dummy(offset)


func interact(_player: Node) -> void:
	reset_range()
	EventBus.notify.emit("Training tally reset")


func reset_range() -> void:
	total_damage = 0.0
	_first_hit_msec = 0
	_update_label()


func dps() -> float:
	if _first_hit_msec == 0:
		return 0.0
	var seconds := maxf(float(Time.get_ticks_msec() - _first_hit_msec) / 1000.0, 1.0)
	return total_damage / seconds


func _on_player_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	if _first_hit_msec == 0:
		_first_hit_msec = Time.get_ticks_msec()
	total_damage += amount
	_update_label()


func _update_label() -> void:
	if _label == null:
		return
	_label.text = "Training range\nTotal %d · DPS %d" % [roundi(total_damage), roundi(dps())]


func _spawn_dummy(offset: Vector3) -> void:
	var dummy := Enemy.new()
	dummy.name = "TrainingDummy"
	dummy.setup(_definition, 1.0)
	dummy.training = true
	dummy.set_meta("range_offset", offset)
	add_child(dummy)
	dummy.global_position = global_position + offset
	dummy.died.connect(_on_dummy_died)
	_dummies.append(dummy)


func _on_dummy_died(dummy: Enemy) -> void:
	_dummies.erase(dummy)
	var offset: Vector3 = dummy.get_meta("range_offset", Vector3.ZERO)
	var timer := get_tree().create_timer(3.0)
	timer.timeout.connect(_respawn.bind(offset))


func _respawn(offset: Vector3) -> void:
	if is_inside_tree():
		_spawn_dummy(offset)


func _make_definition() -> EnemyDef:
	var definition := EnemyDef.new()
	definition.id = "training_dummy"
	definition.display_name = "Training Dummy"
	definition.archetype = "dummy"
	definition.health = 4000.0
	definition.damage = 0.0
	definition.speed = 0.0
	definition.attack_range = 0.5
	definition.attack_cooldown = 99.0
	definition.poise = 2000.0
	definition.xp = 0
	definition.body_color = Color("#8a7c63")
	definition.accent_color = Color("#ffd479")
	return definition
