class_name Player
extends CharacterBody3D

## Fast, melee-first controller: sprint, i-frame dash, slide, triple jump for rogues,
## hover glide for mages, shoulder-charge weight for tanks, ledge mantle, soft lock-on,
## 1P/3P camera and passive regeneration.

signal died
signal respawned

const GRAVITY := 26.0
const DASH_SPEED := 26.0
const DASH_TIME := 0.15
const DASH_RECHARGE := 1.15
const COYOTE_TIME := 0.12
const TERMINAL_VELOCITY := 55.0

var profile: PlayerProfile = null
var stats: PlayerStats = null
var class_def: ClassDef = null
var subclass: SubclassDef = null

var health: Health
var status: StatusContainer
var effects: PlayerEffects
var melee: MeleeController
var abilities: AbilityManager
var camera_rig: PlayerCamera

var model: Node3D
var head_mesh: MeshInstance3D
var weapon_pivot: Node3D

var yaw := 0.0
var pitch := -0.1
var first_person := false

var move_speed := 6.4
var jump_velocity := 8.2
var jumps_max := 2
var jumps_left := 2
var coyote := 0.0
var dash_max := 2
var dash_charges := 2
var dash_timer := 0.0
var dash_dir := Vector3.ZERO
var _dash_recharge := 0.0
var i_frames := 0.0
var stealth := 0.0
var super_meter := 0.0
var lock_target: Node3D = null
var is_dead := false
var spawn_point := Vector3.ZERO
var _mantle_cooldown := 0.0
var _slide_timer := 0.0
var attack_lunge_timer := 0.0
var attack_lunge_velocity := Vector3.ZERO
var _stats_ready := false
var hover := false
var speed_bonus := 0.0
var last_hit_heavy := false
var torso_mesh_instance: MeshInstance3D = null
var shoulders_mesh: MeshInstance3D = null
var fp_pivot: Node3D = null
var _walked := 0.0
var _last_walk_position := Vector3.INF


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(52.0)
	slide_on_ceiling = true

	health = Health.new()
	health.name = "Health"
	add_child(health)

	status = StatusContainer.new()
	status.name = "Status"
	status.freeze_immune = true
	add_child(status)

	effects = PlayerEffects.new()
	effects.name = "Effects"
	add_child(effects)

	_build_model()
	_build_camera()

	melee = MeleeController.new()
	melee.name = "Melee"
	add_child(melee)
	melee.setup(self)

	abilities = AbilityManager.new()
	abilities.name = "Abilities"
	add_child(abilities)
	abilities.setup(self)

	EventBus.keyword_triggered.connect(_on_keyword_triggered)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.health_changed.connect(_on_health_changed)
	health.healed.connect(_on_healed)

	refresh_stats()
	if GameState.wants_mouse_capture():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not GameState.ui_open else Input.MOUSE_MODE_VISIBLE


# --- setup ---------------------------------------------------------------------

func _build_model() -> void:
	model = Node3D.new()
	model.name = "Model"
	add_child(model)

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = capsule
	collision.position = Vector3(0, 0.9, 0)
	add_child(collision)

	var body_material := Palette.toon(Palette.STONE_DARK)
	var trim_color := Elements.color_of(Elements.NONE)

	torso_mesh_instance = MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.3
	torso_mesh.height = 0.95
	torso_mesh_instance.mesh = torso_mesh
	torso_mesh_instance.material_override = body_material
	torso_mesh_instance.position = Vector3(0, 1.12, 0)
	model.add_child(torso_mesh_instance)

	head_mesh = MeshInstance3D.new()
	var head_sphere := SphereMesh.new()
	head_sphere.radius = 0.18
	head_sphere.height = 0.36
	head_mesh.mesh = head_sphere
	head_mesh.material_override = Palette.toon(Palette.BONE)
	head_mesh.position = Vector3(0, 1.62, 0)
	model.add_child(head_mesh)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.1
		leg_mesh.bottom_radius = 0.09
		leg_mesh.height = 0.85
		leg.mesh = leg_mesh
		leg.material_override = body_material
		leg.position = Vector3(0.14 * side, 0.42, 0)
		model.add_child(leg)

		var arm := MeshInstance3D.new()
		var arm_mesh := CylinderMesh.new()
		arm_mesh.top_radius = 0.075
		arm_mesh.bottom_radius = 0.07
		arm_mesh.height = 0.6
		arm.mesh = arm_mesh
		arm.material_override = body_material
		arm.position = Vector3(0.34 * side, 1.15, 0)
		arm.rotation.z = 0.16 * side
		model.add_child(arm)

	shoulders_mesh = MeshInstance3D.new()
	var shoulder_mesh := BoxMesh.new()
	shoulder_mesh.size = Vector3(0.68, 0.12, 0.3)
	shoulders_mesh.mesh = shoulder_mesh
	shoulders_mesh.material_override = Palette.toon(trim_color, 0.18)
	shoulders_mesh.position = Vector3(0, 1.47, 0)
	model.add_child(shoulders_mesh)

	weapon_pivot = Node3D.new()
	weapon_pivot.name = "WeaponPivot"
	weapon_pivot.position = Vector3(0.34, 1.1, -0.12)
	weapon_pivot.rotation = Vector3(0.0, 0.0, -0.25)
	model.add_child(weapon_pivot)


func _build_camera() -> void:
	camera_rig = PlayerCamera.new()
	camera_rig.name = "CameraRig"
	camera_rig.position = Vector3(0, 1.58, 0)
	add_child(camera_rig)

	# The body is hidden in first person, so the weapon needs its own camera-side mount.
	fp_pivot = Node3D.new()
	fp_pivot.name = "FirstPersonWeapon"
	fp_pivot.position = Vector3(0.44, -0.5, -1.05)
	fp_pivot.rotation = Vector3(0.05, -0.4, 0.9)
	fp_pivot.scale = Vector3.ONE * 0.3
	camera_rig.camera.add_child(fp_pivot)


func refresh_stats() -> void:
	profile = GameState.profile
	if profile == null:
		return
	stats = PlayerStats.build(profile)
	class_def = profile.class_def()
	subclass = profile.subclass_def()
	effects.setup(self, stats)
	if class_def != null:
		move_speed = class_def.base_speed * stats.move_speed_mult()
		jumps_max = class_def.jump_count
		jump_velocity = 8.2 if class_def.id != "tank" else 7.6
	health.max_health = stats.max_health()
	if not _stats_ready or health.current <= 0.0:
		health.current = health.max_health
		_stats_ready = true
	else:
		health.current = minf(health.current, health.max_health)
	dash_max = 2 + int(stats.mod("dash_charges"))
	dash_charges = clampi(dash_charges, 0, dash_max)
	status.freeze_multiplier = 1.0 + stats.mod("freeze_duration")

	if class_def != null:
		if torso_mesh_instance != null:
			torso_mesh_instance.material_override = Palette.toon(class_def.accent.darkened(0.55))
		if shoulders_mesh != null:
			shoulders_mesh.material_override = Palette.toon(class_def.accent, 0.5)
	rebuild_weapon_mesh()

	var settings := GameState.settings()
	first_person = bool(settings.get("camera_default_first_person", false))
	camera_rig.setup(float(settings.get("fov", 82.0)), first_person, bool(settings.get("screen_shake", true)))
	_apply_view_visibility()
	EventBus.player_health_changed.emit(health.current, health.max_health, health.shield, health.shield_element)
	EventBus.player_stats_changed.emit()


func rebuild_weapon_mesh() -> void:
	if weapon_pivot == null or profile == null:
		return
	for child in weapon_pivot.get_children():
		child.queue_free()
	if fp_pivot != null:
		for child in fp_pivot.get_children():
			child.queue_free()
	var item := profile.inventory.equipped_in("primary")
	if item == null:
		return
	var definition := item.definition() as WeaponDef
	if definition == null:
		return
	var cosmetic := profile.transmog_definition("primary")
	var model_kind := definition.model_kind if cosmetic == null else cosmetic.model_kind
	var element := definition.element
	if cosmetic != null and cosmetic.element != Elements.NONE:
		element = cosmetic.element
	if element == Elements.NONE and subclass != null:
		element = subclass.element
	weapon_pivot.add_child(WeaponMesh.build(model_kind, Elements.color_of(element)))
	if fp_pivot != null:
		fp_pivot.add_child(WeaponMesh.build(model_kind, Elements.color_of(element)))


func _apply_view_visibility() -> void:
	if model == null:
		return
	model.visible = not first_person and not camera_rig.is_too_close()
	if fp_pivot != null:
		fp_pivot.visible = first_person


func set_spawn_point(point: Vector3) -> void:
	spawn_point = point


## A short committed step on the active frames of a swing, so heavy attacks close
## distance without the player steering through them.
func begin_attack_lunge(direction: Vector3, distance: float, duration: float) -> void:
	if is_dead or distance <= 0.0 or duration <= 0.0:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.01:
		return
	attack_lunge_velocity = flat.normalized() * (distance / duration)
	attack_lunge_timer = duration


## Attacker-side keyword reactions: exotic weapons and aspects that turn an enemy's
## elemental trigger into something extra.
func _on_keyword_triggered(target: Node, keyword: String, world_position: Vector3) -> void:
	effects.on_keyword(keyword)
	match keyword:
		"ignite":
			if mod("ignite_spread") > 0.0:
				for enemy in Combat.enemies_in_radius(get_tree(), world_position, 5.0):
					if enemy == target:
						continue
					Combat.apply_buildup(enemy, Elements.FIRE, 55.0, self)
					VFX.burst(enemy.get_parent(), enemy.global_position, Elements.color_of(Elements.FIRE), 1.2)
		"chain":
			var extra := int(mod("chain_targets"))
			var hits := 0
			for enemy in Combat.enemies_in_radius(get_tree(), world_position, 9.0):
				if hits >= extra:
					break
				Combat.deal_damage(enemy, DamageInfo.make(30.0, Elements.LIGHTNING, self, "chain"))
				hits += 1
		"shatter":
			if mod("shatter_field") > 0.0:
				_spawn_frost_field(world_position, 4.0)


func _spawn_frost_field(at_position: Vector3, radius: float) -> void:
	var field := Area3D.new()
	field.set_script(load("res://src/abilities/frost_field.gd"))
	field.set("duration", 6.0)
	field.set("radius", radius)
	field.set("owner_player", self)
	get_parent().add_child(field)
	field.global_position = Vector3(at_position.x, 0.15, at_position.z)


# --- input ---------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if GameState.ui_open or is_dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := float(GameState.settings().get("mouse_sensitivity", 0.0022))
		var invert := bool(GameState.settings().get("invert_y", false))
		var relative := event as InputEventMouseMotion
		yaw -= relative.relative.x * sensitivity
		var vertical := relative.relative.y * (-1.0 if invert else 1.0)
		pitch = clampf(pitch - vertical * sensitivity, -1.35, 1.05)


func _handle_actions() -> void:
	if Input.is_action_just_pressed("toggle_view"):
		first_person = not first_person
		camera_rig.set_first_person(first_person)
		_apply_view_visibility()
		EventBus.notify.emit("Camera: %s" % ("First person" if first_person else "Third person"))
	if Input.is_action_just_pressed("lock_on"):
		_toggle_lock()
	if Input.is_action_just_pressed("jump"):
		_try_jump()
	if Input.is_action_just_pressed("dash"):
		_try_dash()
	if Input.is_action_just_pressed("slide"):
		_try_slide()
	if Input.is_action_just_pressed("attack_light"):
		melee.try_attack(false)
	if Input.is_action_just_pressed("attack_heavy"):
		melee.try_attack(true)
	if Input.is_action_just_pressed("secondary_attack"):
		abilities.use_secondary()
	if Input.is_action_just_pressed("ability_grenade"):
		abilities.use_grenade()
	if Input.is_action_just_pressed("ability_melee"):
		abilities.use_charged_melee()
	if Input.is_action_just_pressed("ability_class"):
		abilities.use_class_ability()
	if Input.is_action_just_pressed("ability_super"):
		abilities.use_super()
	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("debug_kill"):
		var target := Combat.nearest_enemy(get_tree(), global_position, 12.0)
		if target != null:
			Combat.deal_damage(target, DamageInfo.make(9999.0, Elements.NONE, self, "debug"))
	if Input.is_action_just_pressed("debug_respawn"):
		_respawn()


func _try_jump() -> void:
	if is_on_floor() or coyote > 0.0:
		velocity.y = jump_velocity
		jumps_left = jumps_max - 1
		coyote = 0.0
		melee.cancel()
		return
	if jumps_left > 0:
		velocity.y = jump_velocity * 0.95
		jumps_left -= 1
		VFX.burst(get_parent(), global_position, Palette.STEEL, 0.9)
		return
	if class_def != null and class_def.id == "rogue" and is_on_wall():
		velocity.y = jump_velocity * 0.9
		velocity += get_wall_normal() * 5.5
		jumps_left = 1


func _try_dash() -> void:
	if dash_timer > 0.0 or dash_charges <= 0 or is_dead:
		return
	attack_lunge_timer = 0.0
	var direction := _input_direction()
	if direction.length() < 0.1:
		direction = -global_transform.basis.z
	dash_dir = direction.normalized()
	dash_timer = DASH_TIME
	dash_charges -= 1
	i_frames = 0.4 if class_def != null and class_def.id == "rogue" else 0.26
	melee.cancel()
	camera_rig.kick(12.0)
	VFX.trail(get_parent(), global_position + Vector3(0, 0.9, 0), Palette.STEEL)


func _try_slide() -> void:
	if not is_on_floor() or velocity.length() < 3.0:
		return
	_slide_timer = 0.45
	velocity += -global_transform.basis.z * 4.0


func _toggle_lock() -> void:
	if lock_target != null:
		lock_target = null
		EventBus.notify.emit("Lock-on released")
		return
	var candidate := Combat.nearest_enemy(get_tree(), global_position, 22.0)
	if candidate == null:
		EventBus.notify.emit("No target in range")
		return
	if not _in_front(candidate, 0.35):
		EventBus.notify.emit("Target is behind you")
		return
	lock_target = candidate
	EventBus.notify.emit("Locked on")


func _in_front(target: Node3D, minimum_dot: float) -> bool:
	var to_target := (target.global_position - global_position).normalized()
	return (-global_transform.basis.z).dot(to_target) > minimum_dot


func _try_interact() -> void:
	var nearest: Node3D = null
	var nearest_distance := 3.2
	for node in get_tree().get_nodes_in_group("interactable"):
		var candidate := node as Node3D
		if candidate == null:
			continue
		var distance := candidate.global_position.distance_to(global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	if nearest != null and nearest.has_method("interact"):
		nearest.call("interact", self)


# --- physics -------------------------------------------------------------------

func _input_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input.length() < 0.05:
		return Vector3.ZERO
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
	return direction.normalized()


func _physics_process(delta: float) -> void:
	if stats == null:
		return
	_tick_timers(delta)
	if GameState.ui_open or is_dead:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	rotation.y = yaw
	_gamepad_look(delta)
	_handle_lock_camera(delta)
	_handle_actions()
	_apply_movement(delta)
	move_and_slide()
	_post_move(delta)
	_track_tutorial_movement()
	_update_camera(delta)
	_passive_regen(delta)


## First-run movement step: ten metres actually walked, not a spawn teleport.
func _track_tutorial_movement() -> void:
	if GameState.profile == null or bool(GameState.profile.tutorial.get("move", false)):
		return
	if _last_walk_position == Vector3.INF:
		_last_walk_position = global_position
		return
	var step := global_position - _last_walk_position
	step.y = 0.0
	_last_walk_position = global_position
	if not is_alive() or Vector2(velocity.x, velocity.z).length() < 2.0:
		return
	_walked += step.length()
	if _walked >= 10.0:
		GameState.mark_tutorial("move")


func _tick_timers(delta: float) -> void:
	i_frames = maxf(i_frames - delta, 0.0)
	stealth = maxf(stealth - delta, 0.0)
	_mantle_cooldown = maxf(_mantle_cooldown - delta, 0.0)
	_slide_timer = maxf(_slide_timer - delta, 0.0)
	attack_lunge_timer = maxf(attack_lunge_timer - delta, 0.0)
	if dash_timer > 0.0:
		dash_timer = maxf(dash_timer - delta, 0.0)
	if dash_charges < dash_max:
		_dash_recharge += delta
		if _dash_recharge >= DASH_RECHARGE:
			_dash_recharge = 0.0
			dash_charges = mini(dash_charges + 1, dash_max)
	else:
		_dash_recharge = 0.0
	model.visible = stealth <= 0.0 and not first_person and not camera_rig.is_too_close()


## Right stick look, so the game is playable without a mouse.
func _gamepad_look(delta: float) -> void:
	if GameState.ui_open or is_dead or GameState.binding_capture:
		return
	var look := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	if look.length() < 0.18:
		return
	var sensitivity := float(GameState.settings().get("stick_sensitivity", 2.6))
	var invert := bool(GameState.settings().get("invert_y", false))
	yaw -= look.x * sensitivity * delta
	var vertical := look.y * (-1.0 if invert else 1.0)
	pitch = clampf(pitch - vertical * sensitivity * 0.7 * delta, -1.35, 1.05)


func _handle_lock_camera(delta: float) -> void:
	if lock_target == null:
		return
	if not is_instance_valid(lock_target) or lock_target.is_queued_for_deletion():
		lock_target = null
		return
	var target_health = lock_target.get_node_or_null("Health") as Health
	if target_health != null and target_health.dead:
		lock_target = null
		return
	var to_target := lock_target.global_position + Vector3(0, 0.9, 0) - camera_rig.global_position
	var flat := Vector2(to_target.x, to_target.z).length()
	yaw = lerp_angle(yaw, atan2(-to_target.x, -to_target.z), clampf(delta * 12.0, 0.0, 1.0))
	pitch = lerpf(pitch, clampf(atan2(to_target.y, maxf(flat, 0.01)), -1.0, 0.9), clampf(delta * 9.0, 0.0, 1.0))


func _apply_movement(delta: float) -> void:
	if dash_timer > 0.0:
		velocity.x = dash_dir.x * DASH_SPEED
		velocity.z = dash_dir.z * DASH_SPEED
		velocity.y = 0.0
		camera_rig.kick(10.0)
		return

	if attack_lunge_timer > 0.0:
		velocity.x = attack_lunge_velocity.x
		velocity.z = attack_lunge_velocity.z
		if not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY * delta, -TERMINAL_VELOCITY)
		return

	var direction := _input_direction()
	var sprinting := Input.is_action_pressed("sprint") and _slide_timer <= 0.0
	var target_speed := move_speed * (1.5 if sprinting else 1.0)
	if _slide_timer > 0.0:
		target_speed *= 1.15
	target_speed *= status.speed_multiplier() * (1.0 + speed_bonus)
	target_speed *= melee.movement_scale() if melee != null else 1.0
	var acceleration := 72.0 if is_on_floor() else 26.0
	velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)

	if hover:
		velocity.y = 0.0
	elif not is_on_floor():
		var gravity := GRAVITY
		if class_def != null and class_def.id == "tank":
			gravity *= 0.88
		if class_def != null and class_def.id == "mage" and Input.is_action_pressed("jump") and velocity.y < 0.0:
			# Hover glide: trade fall speed for a little horizontal reach.
			velocity.y = maxf(velocity.y, -2.4)
		else:
			velocity.y -= gravity * delta
		velocity.y = maxf(velocity.y, -TERMINAL_VELOCITY)
	elif velocity.y < 0.0:
		velocity.y = -1.0
	if sprinting and is_on_floor():
		camera_rig.kick(5.0)


func _post_move(delta: float) -> void:
	if is_on_floor():
		jumps_left = jumps_max
		coyote = COYOTE_TIME
	else:
		coyote = maxf(coyote - delta, 0.0)
	if _mantle_cooldown <= 0.0 and not is_on_floor() and is_on_wall():
		var forward := -global_transform.basis.z
		var probe := global_position + Vector3(0, 1.3, 0) + forward * 0.7
		var query := PhysicsRayQueryParameters3D.create(probe, probe + Vector3(0, -1.1, 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit["normal"].y > 0.72:
			global_position = hit["position"] + Vector3(0, 0.05, 0) + forward * 0.25
			velocity.y = 2.0
			_mantle_cooldown = 0.6
			EventBus.notify.emit("Mantle")


func _update_camera(_delta: float) -> void:
	# The rig owns its distance; forcing it here fought set_first_person and made the
	# camera stay in third person.
	camera_rig.set_pitch(pitch)


func _passive_regen(delta: float) -> void:
	if health.dead:
		return
	if health.seconds_since_damage() >= stats.regen_delay():
		health.heal(stats.regen_rate() * delta)


# --- damage --------------------------------------------------------------------

func take_damage(info: DamageInfo) -> float:
	if is_dead or i_frames > 0.0 or stealth > 0.0:
		return 0.0
	var scaled := info.duplicate_info()
	scaled.amount = info.amount * (1.0 - stats.damage_resist()) * effects.resistance_multiplier()
	var dealt := health.apply(scaled)
	if dealt > 0.0:
		camera_rig.shake(clampf(dealt / 55.0, 0.05, 0.35))
		EventBus.camera_shake.emit(clampf(dealt / 55.0, 0.05, 0.35))
		HitStop.request(0.04, 0.35)
	return dealt


func _on_damaged(amount: float, info: DamageInfo) -> void:
	if bool(GameState.settings().get("damage_numbers", true)):
		VFX.damage_number(get_parent(), global_position + Vector3(0, 1.6, 0), amount, Palette.BLOOD, false)
	EventBus.hit_landed.emit(global_position, info.heavy)
	EventBus.player_health_changed.emit(health.current, health.max_health, health.shield, health.shield_element)


func _on_healed(_amount: float) -> void:
	EventBus.player_health_changed.emit(health.current, health.max_health, health.shield, health.shield_element)


func _on_health_changed(current: float, maximum: float) -> void:
	EventBus.player_health_changed.emit(current, maximum, health.shield, health.shield_element)


func _on_died() -> void:
	is_dead = true
	model.visible = true
	EventBus.player_died.emit()
	died.emit()
	VFX.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Palette.BLOOD, 3.0)
	await get_tree().create_timer(2.4).timeout
	_respawn()


func _respawn() -> void:
	health.setup(stats.max_health())
	global_position = spawn_point
	velocity = Vector3.ZERO
	attack_lunge_timer = 0.0
	is_dead = false
	_apply_view_visibility()
	i_frames = 1.2
	if GameState.wants_mouse_capture():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not GameState.ui_open else Input.MOUSE_MODE_VISIBLE
	EventBus.player_respawned.emit()
	respawned.emit()


# --- API used by abilities, gear and UI ----------------------------------------

func mod(key: String, default_value: float = 0.0) -> float:
	return effects.mod(key, default_value) if effects != null else default_value


func add_super(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var before := super_meter
	super_meter = clampf(super_meter + amount * stats.super_gain_mult() * stats.ability_energy_mult(), 0.0, 100.0)
	EventBus.super_gained.emit(super_meter)
	if before < 100.0 and super_meter >= 100.0:
		EventBus.notify.emit("Super ready")


## Fill the gauge outright. First Light uses this so its super step never waits.
func fill_super() -> void:
	if super_meter >= 100.0:
		return
	super_meter = 100.0
	EventBus.super_gained.emit(super_meter)
	EventBus.notify.emit("Super ready")


func spend_super() -> bool:
	if super_meter < 100.0:
		return false
	super_meter = 0.0
	EventBus.super_gained.emit(super_meter)
	return true


func add_energy(kind: String, fraction: float) -> void:
	if abilities != null:
		abilities.add_energy(kind, fraction)


func class_shift() -> void:
	i_frames = 0.5
	stealth = 0.9
	var direction := _input_direction()
	if direction.length() < 0.1:
		direction = -global_transform.basis.z
	velocity = direction.normalized() * 20.0
	melee.cancel()
	camera_rig.kick(16.0)
	VFX.trail(get_parent(), global_position + Vector3(0, 1.0, 0), Elements.color_of(Elements.LIGHTNING))


func aim_point(max_distance: float = 20.0) -> Vector3:
	var camera := camera_rig.camera
	var from := camera.global_position
	var direction := -camera.global_transform.basis.z
	var to := from + direction * max_distance
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit["position"]
	return to


func scale_keyword_damage(keyword: String) -> float:
	return effects.damage_multiplier(keyword)


func heal(amount: float) -> void:
	health.heal(amount)


func is_alive() -> bool:
	return not is_dead and health != null and not health.dead
