class_name Boss
extends Enemy

## Two-phase boss with telegraphed patterns, an elemental shield, a stagger window and
## adds in phase two. Phase two swaps the pattern list and speeds up the cadence.

var phase := 1
var display_name := ""
var _pattern_lock := false
var _phase_two_at := 0.5


func _ready() -> void:
	super._ready()
	display_name = definition.display_name
	add_to_group("boss")
	EventBus.boss_spawned.emit(self, display_name)
	EventBus.boss_health_changed.emit(health.current, health.max_health, phase)
	health.health_changed.connect(_emit_boss_bar)
	EventBus.notify.emit("%s awakens" % display_name)


func _emit_boss_bar(current: float, maximum: float) -> void:
	EventBus.boss_health_changed.emit(current, maximum, phase)


func _physics_process(delta: float) -> void:
	if health == null or health.dead:
		return
	if phase == 1 and health.current <= health.max_health * _phase_two_at:
		_enter_phase_two()
	super._physics_process(delta)


func _enter_phase_two() -> void:
	phase = 2
	EventBus.notify.emit("%s enters phase two" % display_name)
	EventBus.camera_shake.emit(0.4)
	VFX.shockwave(get_parent(), global_position, definition.accent_color, 9.0)
	for index in range(3):
		var add_def := ContentDB.get_enemy(definition.summon_id)
		if add_def == null:
			continue
		var add := Enemy.new()
		add.setup(add_def, 1.4)
		get_parent().add_child(add)
		var angle := TAU * float(index) / 3.0
		add.global_position = global_position + Vector3(cos(angle), 0.0, sin(angle)) * 4.0 + Vector3(0, 0.4, 0)
	if definition.shield > 0.0:
		health.add_shield(definition.shield * 0.6, definition.shield_element)
	EventBus.boss_health_changed.emit(health.current, health.max_health, phase)


func _perform_attack() -> void:
	if _pattern_lock:
		return
	attack_timer = maxf(definition.attack_cooldown * (1.0 if phase == 1 else 0.7), 1.2)
	var roll := randf()
	if phase == 1:
		if roll < 0.55:
			_slam()
		else:
			_volley()
	elif roll < 0.4:
		_slam()
	elif roll < 0.75:
		_volley()
	else:
		_charge()


func _slam() -> void:
	_pattern_lock = true
	VFX.shockwave(get_parent(), global_position, definition.accent_color, 5.0)
	await get_tree().create_timer(0.55).timeout
	if not is_instance_valid(self) or health.dead:
		return
	_pattern_lock = false
	VFX.shockwave(get_parent(), global_position, definition.accent_color, 7.0)
	EventBus.camera_shake.emit(0.25)
	if target != null and target.has_method("take_damage"):
		var offset := target.global_position - global_position
		if offset.length() <= 6.0:
			target.call("take_damage", DamageInfo.make(definition.damage * 1.4, definition.element, self, "boss_slam"))
			if target.has_method("apply_knockback"):
				target.call("apply_knockback", offset.normalized(), 9.0)


func _volley() -> void:
	_pattern_lock = true
	var base_direction := (target.global_position + Vector3(0, 1.0, 0) - global_position).normalized()
	for offset in [-0.22, 0.0, 0.22]:
		var projectile := Projectile.new()
		projectile.start_position = global_position + Vector3(0, 2.0, 0)
		projectile.direction = base_direction.rotated(Vector3.UP, offset)
		projectile.speed = 18.0
		projectile.damage = definition.damage * 0.8
		projectile.element = definition.element
		projectile.shooter = self
		projectile.hostile = true
		get_parent().add_child(projectile)
	VFX.burst(get_parent(), global_position + Vector3(0, 2.0, 0), definition.accent_color, 2.0)
	_pattern_lock = false


func _charge() -> void:
	_pattern_lock = true
	var direction := (target.global_position - global_position)
	direction.y = 0.0
	direction = direction.normalized()
	VFX.burst(get_parent(), global_position, definition.accent_color, 2.4)
	await get_tree().create_timer(0.4).timeout
	if not is_instance_valid(self) or health.dead:
		return
	for step in range(6):
		if not is_instance_valid(self) or health.dead:
			return
		global_position += direction * 2.0
		for node in get_tree().get_nodes_in_group("player"):
			var player_node := node as Node3D
			if player_node != null and player_node.global_position.distance_to(global_position) < 2.6:
				if player_node.has_method("take_damage"):
					player_node.call("take_damage", DamageInfo.make(definition.damage, definition.element, self, "boss_charge"))
		await get_tree().physics_frame
	_pattern_lock = false


func _on_died() -> void:
	if _dead_handled:
		return
	EventBus.boss_defeated.emit()
	EventBus.notify.emit("%s falls" % display_name)
	super._on_died()
