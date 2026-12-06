class_name Enemy
extends CharacterBody3D

## Five archetypes share one body: approach, attack, stagger, die. Definition data drives
## health, damage, speed, range and whether it throws projectiles.

signal died(enemy: Enemy)

var definition: EnemyDef = null
var health: Health
var status: StatusContainer

var poise_max := 40.0
var poise := 40.0
var stagger_time := 0.0
var attack_timer := 0.0
var xp_value := 20
var power_scale := 1.0
var target: Node3D = null
var body_scale := 1.0
var body_mesh: Node3D
var shield_mesh: MeshInstance3D
var spawn_position := Vector3.ZERO
## Training dummies award no XP and drop no loot.
var training := false

var _flash := 0.0
var _dead_handled := false
var _separation := Vector3.ZERO


func setup(def: EnemyDef, scale_value: float = 1.0) -> void:
	definition = def
	power_scale = scale_value
	body_scale = def.body_scale * scale_value
	xp_value = def.xp
	add_to_group("enemies")


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.3
	if definition == null:
		definition = ContentDB.get_enemy("husk")
	health = Health.new()
	health.name = "Health"
	add_child(health)
	health.setup(definition.health * (0.9 + power_scale * 0.1), definition.shield, definition.shield_element)
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	health.health_changed.connect(_on_health_changed)

	status = StatusContainer.new()
	status.name = "Status"
	add_child(status)

	poise_max = definition.poise
	poise = poise_max
	_build_body()
	spawn_position = global_position


func _build_body() -> void:
	body_mesh = Node3D.new()
	body_mesh.name = "Body"
	add_child(body_mesh)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42 * body_scale
	capsule.height = 1.7 * body_scale
	collision.shape = capsule
	collision.position = Vector3(0, 0.9 * body_scale, 0)
	add_child(collision)

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34 * body_scale
	torso_mesh.height = 1.05 * body_scale
	torso.mesh = torso_mesh
	torso.material_override = Palette.toon(definition.body_color)
	torso.position = Vector3(0, 0.95 * body_scale, 0)
	body_mesh.add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.2 * body_scale
	head_mesh.height = 0.4 * body_scale
	head.mesh = head_mesh
	head.material_override = Palette.toon(definition.body_color.darkened(0.2))
	head.position = Vector3(0, 1.58 * body_scale, 0)
	body_mesh.add_child(head)

	var eyes := MeshInstance3D.new()
	var eye_mesh := BoxMesh.new()
	eye_mesh.size = Vector3(0.26, 0.05, 0.04) * body_scale
	eyes.mesh = eye_mesh
	eyes.material_override = Palette.emissive(definition.accent_color, 3.0)
	eyes.position = Vector3(0, 1.6 * body_scale, -0.17 * body_scale)
	body_mesh.add_child(eyes)

	var trim := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(0.62, 0.16, 0.42) * body_scale
	trim.mesh = trim_mesh
	trim.material_override = Palette.toon(definition.accent_color, 0.5)
	trim.position = Vector3(0, 1.36 * body_scale, 0)
	body_mesh.add_child(trim)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.1 * body_scale
		leg_mesh.bottom_radius = 0.085 * body_scale
		leg_mesh.height = 0.46 * body_scale
		leg.mesh = leg_mesh
		leg.material_override = Palette.toon(definition.body_color.darkened(0.15))
		leg.position = Vector3(0.15 * body_scale * side, 0.23 * body_scale, 0)
		body_mesh.add_child(leg)

		var arm := MeshInstance3D.new()
		var arm_mesh := CylinderMesh.new()
		arm_mesh.top_radius = 0.08 * body_scale
		arm_mesh.bottom_radius = 0.06 * body_scale
		arm_mesh.height = 0.62 * body_scale
		arm.mesh = arm_mesh
		arm.material_override = Palette.toon(definition.body_color.darkened(0.1))
		arm.position = Vector3(0.36 * body_scale * side, 1.05 * body_scale, 0)
		arm.rotation.z = 0.12 * side
		body_mesh.add_child(arm)

	if definition.archetype in ["brute", "elite", "boss"]:
		var weapon := MeshInstance3D.new()
		var weapon_mesh := BoxMesh.new()
		weapon_mesh.size = Vector3(0.14, 1.0, 0.14) * body_scale
		weapon.mesh = weapon_mesh
		weapon.material_override = Palette.toon(Palette.STEEL_DARK)
		weapon.position = Vector3(0.45 * body_scale, 1.0 * body_scale, -0.2)
		weapon.rotation.z = -0.2
		body_mesh.add_child(weapon)

	if definition.shield > 0.0:
		# A ring at the feet, not a bubble: the shell must never hide the body it protects.
		shield_mesh = MeshInstance3D.new()
		var shield := TorusMesh.new()
		shield.inner_radius = 0.75 * body_scale
		shield.outer_radius = 1.0 * body_scale
		shield.rings = 24
		shield.ring_segments = 8
		shield_mesh.mesh = shield
		shield_mesh.material_override = Palette.emissive(definition.accent_color, 1.2)
		shield_mesh.position = Vector3(0, 0.14, 0)
		shield_mesh.transparency = 0.35
		body_mesh.add_child(shield_mesh)


func set_target(node: Node3D) -> void:
	target = node


func forward() -> Vector3:
	return -global_transform.basis.z


func is_alive() -> bool:
	return not health.dead


func _physics_process(delta: float) -> void:
	if health == null or health.dead or definition == null:
		return
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		body_mesh.scale = Vector3.ONE * (1.0 + _flash * 0.5)
	if stagger_time > 0.0:
		stagger_time -= delta
		velocity = Vector3(0, -1.0, 0)
		move_and_slide()
		body_mesh.rotation.z = sin(stagger_time * 18.0) * 0.12
		return
	body_mesh.rotation.z = 0.0
	attack_timer = maxf(attack_timer - delta, 0.0)
	_refresh_target()
	if target == null:
		return
	_think(delta)


func _refresh_target() -> void:
	if target != null and is_instance_valid(target):
		if target.has_method("is_alive") and not bool(target.call("is_alive")):
			target = Combat.player(get_tree())
		return
	target = Combat.player(get_tree())


func _think(delta: float) -> void:
	var offset := target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), clampf(delta * 9.0, 0.0, 1.0))
	var speed := definition.speed * status.speed_multiplier()
	var desired := Vector3.ZERO
	if stagger_time <= 0.0:
		if definition.ranged:
			if distance > definition.attack_range * 0.8:
				desired = offset.normalized() * speed
			elif distance < definition.attack_range * 0.45:
				desired = -offset.normalized() * speed * 0.7
		elif distance > definition.attack_range * 0.85:
			desired = offset.normalized() * speed
	desired += _separation * 2.0
	velocity.x = move_toward(velocity.x, desired.x, 24.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 24.0 * delta)
	velocity.y -= 26.0 * delta
	velocity.y = maxf(velocity.y, -40.0)
	move_and_slide()
	_separation = Vector3.ZERO

	if distance <= definition.attack_range + 0.4 and attack_timer <= 0.0:
		_perform_attack()


func _perform_attack() -> void:
	if target == null or definition == null:
		return
	attack_timer = definition.attack_cooldown
	if definition.ranged:
		_fire_projectile()
		return
	var offset := target.global_position - global_position
	offset.y = 0.0
	if offset.length() > definition.attack_range + 1.0:
		return
	if forward().dot(offset.normalized()) < 0.1:
		return
	if target.has_method("take_damage"):
		target.call("take_damage", DamageInfo.make(definition.damage * power_scale, definition.element, self, "enemy"))
		VFX.arc(get_parent(), global_position + Vector3(0, 1.1, 0), target.global_position + Vector3(0, 1.0, 0), definition.accent_color)


func _fire_projectile() -> void:
	if target == null:
		return
	var projectile := Projectile.new()
	projectile.start_position = global_position + Vector3(0, 1.3, 0)
	projectile.direction = (target.global_position + Vector3(0, 1.0, 0) - projectile.start_position).normalized()
	projectile.speed = definition.projectile_speed
	projectile.damage = definition.damage * power_scale
	projectile.element = definition.element
	projectile.shooter = self
	projectile.hostile = true
	get_parent().add_child(projectile)
	VFX.burst(get_parent(), projectile.start_position, definition.accent_color, 0.8)


func _separate_from_others() -> void:
	_separation = Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		if node == self:
			continue
		var other := node as Node3D
		if other == null:
			continue
		var offset := global_position - other.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > 0.01 and distance < 1.4:
			_separation += offset.normalized() * (1.4 - distance)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PHYSICS_PROCESS:
		pass


func _process(_delta: float) -> void:
	if definition != null and engine_every_other_frame():
		_separate_from_others()
	if shield_mesh != null and health != null:
		shield_mesh.visible = health.shield > 0.0
		if health.shield > 0.0:
			shield_mesh.transparency = 0.35 + sin(Time.get_ticks_msec() / 260.0) * 0.08


func engine_every_other_frame() -> bool:
	return (Engine.get_physics_frames() % 6) == 0


func take_damage(info: DamageInfo) -> float:
	if health == null or health.dead:
		return 0.0
	var dealt := health.apply(info)
	if dealt <= 0.0:
		return 0.0
	if info.source != null and is_instance_valid(info.source) and info.source.is_in_group("player"):
		EventBus.player_damage_dealt.emit(dealt)
	_flash = 0.14
	poise -= info.poise
	if poise <= 0.0 and not definition.is_boss:
		poise = poise_max
		stagger_time = 1.1
		VFX.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Palette.GOLD, 1.2)
	elif poise <= 0.0:
		poise = poise_max
		stagger_time = 1.0
	status.on_hit(info)
	return dealt


func scale_keyword_damage(_keyword: String) -> float:
	return 1.0


func apply_knockback(direction: Vector3, force: float) -> void:
	velocity += direction.normalized() * force


func _on_damaged(amount: float, info: DamageInfo) -> void:
	if bool(GameState.settings().get("damage_numbers", true)):
		VFX.damage_number(
			get_parent(), global_position + Vector3(0, 1.4 * body_scale, 0), amount,
			Elements.color_of(info.element) if info.element != Elements.NONE else Palette.BONE,
			info.crit
		)
	EventBus.hit_landed.emit(global_position, info.heavy)


func _on_health_changed(_current: float, _maximum: float) -> void:
	if shield_mesh != null:
		shield_mesh.visible = health.shield > 0.0


func _on_died() -> void:
	if _dead_handled:
		return
	_dead_handled = true
	VFX.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Elements.color_of(definition.element), 2.0)
	if training:
		died.emit(self)
		queue_free()
		return
	var drop := Loot.roll_enemy_drop(GameState.profile, definition)
	if drop != null and GameState.profile != null:
		GameState.profile.inventory.add(drop)
		EventBus.loot_dropped.emit(drop)
		EventBus.loot_dropped.emit(drop)
	EventBus.enemy_died.emit(self, xp_value)
	died.emit(self)
	queue_free()


func _exit_tree() -> void:
	pass
