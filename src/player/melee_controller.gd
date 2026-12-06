class_name MeleeController
extends Node

## Anticipation -> active -> recovery melee state machine. Left click walks each
## weapon family's three-move chain; right click uses its heavy finisher. Hit shapes
## come from the move (cone, thrust, overhead, spin, slam), not just the weapon stats.

const COMBO_WINDOW := 0.65
const LIGHT_BUILDUP := 26.0
const HEAVY_BUILDUP := 42.0
## Attack speed 1.4/s is the tempo the base windup/recovery numbers were authored at.
const REFERENCE_APS := 1.4

var player: Player = null
var weapon: WeaponDef = null
var item: ItemInstance = null

var phase := ""
var combo_index := 0
var attack_count := 0

var last_strike := {}

var _phase_time := 0.0
var _heavy := false
var _combo_window := 0.0
var _swing_tween: Tween = null
var _body_tween: Tween = null
var _fp_tween: Tween = null
var _buffered := false
var _buffered_heavy := false
var _move: Dictionary = {}
var _rest_rotation := Vector3(0.0, 0.0, -0.25)
var _rest_position := Vector3.ZERO
var _fp_rest_rotation := Vector3.ZERO
var _fp_rest_position := Vector3.ZERO


func setup(player_node: Player) -> void:
	player = player_node
	if player.weapon_pivot != null:
		_rest_rotation = player.weapon_pivot.rotation
		_rest_position = player.weapon_pivot.position
	if player.fp_pivot != null:
		_fp_rest_rotation = player.fp_pivot.rotation
		_fp_rest_position = player.fp_pivot.position
	refresh_weapon()


func refresh_weapon() -> void:
	item = player.profile.inventory.equipped_in("primary") if player.profile != null else null
	weapon = item.definition() as WeaponDef if item != null else null
	if weapon == null:
		_move = {}


## How long this weapon's next swing takes, before the player's attack-speed mods.
func swing_duration(heavy: bool = false) -> float:
	if weapon == null:
		return 0.0
	return float(_move_for(heavy).get("windup", 0.0)) * _swing_scale()


## Poise is how much a weapon rattles the world: heavier impact means longer hit-stop.
func impact_seconds(heavy: bool = false) -> float:
	if weapon == null:
		return 0.0
	var impact := minf(0.03 + weapon.poise * 0.0012, 0.16)
	return impact * (1.6 if heavy else 1.0)


## Attacks commit the body: slow while winding and swinging, freer while recovering.
func movement_scale() -> float:
	if phase == "windup" or phase == "active":
		return 0.28
	if phase == "recovery":
		return 0.55
	return 1.0


func _swing_scale() -> float:
	var tempo := 1.0
	if player != null and player.stats != null:
		tempo = maxf(player.stats.attack_speed_mult(), 0.25)
	return REFERENCE_APS / maxf(weapon.attacks_per_second, 0.2) / tempo


func _move_for(heavy: bool) -> Dictionary:
	if weapon == null:
		return {}
	var chain := AttackMoveset.chain_for(weapon.family)
	if heavy:
		return chain["heavy"]
	var options: Array = chain["light"]
	return options[clampi(combo_index, 0, options.size() - 1)]


func try_attack(heavy: bool) -> bool:
	if player == null or weapon == null or player.is_dead:
		return false
	# Elden Ring-style input buffer: a click during the swing is not thrown away.
	if phase == "windup" or phase == "active":
		_buffered = true
		_buffered_heavy = heavy
		return true
	var chained := phase == "recovery" or _combo_window > 0.0
	if heavy:
		combo_index = 0
	else:
		var count := AttackMoveset.light_chain(weapon.family).size()
		combo_index = (combo_index + 1) % count if chained else 0
	phase = "windup"
	_heavy = heavy
	_move = _move_for(heavy)
	_phase_time = maxf(float(_move.get("windup", 0.0)) * _swing_scale(), 0.03)
	_combo_window = 0.0
	attack_count += 1
	_buffered = false
	_animate_swing()
	return true


func cancel() -> void:
	phase = ""
	_phase_time = 0.0
	_combo_window = 0.0
	combo_index = 0
	_buffered = false
	_buffered_heavy = false
	_move = {}
	for tween in [_swing_tween, _body_tween, _fp_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_swing_tween = null
	_body_tween = null
	_fp_tween = null
	_reset_pose()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if _combo_window > 0.0:
		_combo_window = maxf(_combo_window - delta, 0.0)
		if _combo_window <= 0.0 and phase == "":
			combo_index = 0
	if phase == "":
		return
	_phase_time -= delta
	if phase == "windup" and _phase_time <= 0.0:
		_strike()
		phase = "active"
		_phase_time = maxf(float(_move.get("active", 0.1)) * _swing_scale(), 0.03)
	elif phase == "active" and _phase_time <= 0.0:
		phase = "recovery"
		_phase_time = maxf(float(_move.get("recovery", 0.15)) * _swing_scale(), 0.03)
	elif phase == "recovery" and _phase_time <= 0.0:
		phase = ""
		if _heavy:
			# A heavy finisher ends the chain; it does not count as a light hit.
			combo_index = 0
			_combo_window = 0.0
		else:
			_combo_window = COMBO_WINDOW
		if _buffered:
			var queued_heavy := _buffered_heavy
			_buffered = false
			try_attack(queued_heavy)


func _strike() -> void:
	if weapon == null or player == null or _move.is_empty():
		return
	var stats := player.stats
	var base := weapon.damage * (item.power_scale() if item != null else 1.0) * stats.weapon_damage_mult()
	base *= float(_move.get("damage", 1.0))
	if _heavy:
		base *= 1.65 * player.effects.heavy_multiplier()
	var element := weapon.element
	if element == Elements.NONE and player.subclass != null:
		element = player.subclass.element
	var color := Elements.color_of(element)
	player.last_hit_heavy = _heavy

	var center := player.global_position + Vector3(0, 1.0, 0)
	var forward := -player.global_transform.basis.z
	var right := player.global_transform.basis.x
	var kind := str(_move.get("kind", "slash"))
	var reach := weapon.reach * float(_move.get("reach", 1.0))
	var arc := weapon.arc * float(_move.get("arc", 1.0))
	var impact_center := center
	var targets: Array[Node3D] = []

	match kind:
		"thrust":
			# A point, not a sweep: extra reach, very little width.
			arc = 26.0
			reach += 0.45
			targets = Combat.enemies_in_cone(get_tree(), center, forward, reach, arc)
		"spin":
			arc = 360.0
			reach += 0.35
			targets = Combat.enemies_in_radius(get_tree(), center, reach)
		"slam":
			impact_center = center + forward * (weapon.reach * 0.35)
			reach = 1.2 + weapon.reach * 0.35
			arc = 360.0
			targets = Combat.enemies_in_radius(get_tree(), impact_center, reach)
		"overhead":
			reach += 0.3
			arc = minf(arc, 70.0)
			targets = Combat.enemies_in_cone(get_tree(), center, forward, reach, arc)
		_:
			reach += 0.35
			targets = Combat.enemies_in_cone(get_tree(), center, forward, reach, arc)

	var poise := weapon.poise * float(_move.get("poise", 1.0)) * (2.0 if _heavy else 1.0)
	last_strike = {
		"name": str(_move.get("name", "")),
		"kind": kind,
		"reach": reach,
		"arc": arc,
		"poise": poise,
		"damage": base,
		"targets": targets.size(),
		"heavy": _heavy,
		"step": float(_move.get("step", 0.0)),
		"swing": float(_move.get("windup", 0.0)) * _swing_scale(),
		"impact": impact_seconds(_heavy),
	}

	var total := 0.0
	for target in targets:
		if target == null or not is_instance_valid(target):
			continue
		var info := DamageInfo.make(base, element, player, "")
		info.heavy = _heavy
		info.poise = poise
		if _is_behind(target):
			info.backstab = true
			info.amount *= 1.5
			if player.mod("backstab_freeze") > 0.0:
				Combat.apply_buildup(target, Elements.ICE, 130.0)
		if randf() < stats.crit_chance():
			info.crit = true
			info.amount *= weapon.crit_mult
		var dealt := Combat.deal_damage(target, info)
		total += dealt
		var buildup := (HEAVY_BUILDUP if _heavy else LIGHT_BUILDUP) * player.mod(_buildup_key(element), 1.0)
		Combat.apply_buildup(target, element, buildup, player)
		VFX.burst(target.get_parent(), target.global_position + Vector3(0, 1.0, 0), color, 1.1)
		if bool(GameState.settings().get("damage_numbers", true)):
			VFX.damage_number(
				target.get_parent(), target.global_position, dealt,
				color, info.crit
			)

	if total > 0.0:
		GameState.mark_tutorial("melee")
		EventBus.hit_landed.emit(center, _heavy)
		player.add_super(minf(total * 0.06, 6.0))
		player.effects.on_damage_dealt(total)
		var shake := clampf(poise * 0.0018 + 0.04, 0.05, 0.26)
		player.camera_rig.shake(shake if not _heavy else shake * 1.6)
		HitStop.request(impact_seconds(_heavy), 0.18)

	_draw_trail(kind, center, impact_center, forward, right, reach, element, color)

	# Step in after the blade has already been resolved, so range is judged from
	# where the swing started rather than after the lunge.
	var step := float(_move.get("step", 0.0))
	if step > 0.0:
		player.begin_attack_lunge(
			forward, step,
			maxf(float(_move.get("active", 0.1)) * _swing_scale(), 0.05)
		)


func _draw_trail(
	kind: String,
	center: Vector3,
	impact_center: Vector3,
	forward: Vector3,
	right: Vector3,
	reach: float,
	element: int,
	color: Color
) -> void:
	var parent := get_tree().current_scene if get_tree().current_scene != null else player.get_parent()
	if parent == null:
		return
	match kind:
		"slam":
			VFX.shockwave(parent, impact_center, color, reach)
		"thrust":
			VFX.arc(parent, center + forward * 0.35, center + forward * reach, color)
		"spin":
			VFX.arc(
				parent,
				center + right * (reach * 0.55) + forward * 0.2,
				center - right * (reach * 0.55) + forward * 0.2,
				color
			)
		_:
			var midpoint := center + forward * (reach * 0.55)
			VFX.arc(
				parent,
				midpoint + right * (reach * 0.5),
				midpoint - right * (reach * 0.5),
				Elements.color_of(element)
			)


func _animate_swing() -> void:
	if player == null or player.weapon_pivot == null or _move.is_empty():
		return
	var pivot := player.weapon_pivot
	var windup := maxf(float(_move.get("windup", 0.0)) * _swing_scale(), 0.03)
	var active := maxf(float(_move.get("active", 0.1)) * _swing_scale(), 0.04)
	var recovery := maxf(float(_move.get("recovery", 0.15)) * _swing_scale(), 0.04)
	var from := _vec(_move.get("from", [-1.0, 0.5, -0.2]))
	var to := _vec(_move.get("to", [0.8, -0.2, 0.5]))
	var body: Array = _move.get("body", [0.0, 0.0])
	var twist := float(body[0]) if body.size() > 0 else 0.0
	var lean := float(body[1]) if body.size() > 1 else 0.0

	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	_swing_tween = pivot.create_tween()
	_swing_tween.tween_property(pivot, "rotation", from, windup * 0.7)
	_swing_tween.tween_property(pivot, "rotation", to, active)
	_swing_tween.tween_property(pivot, "rotation", _rest_rotation, recovery)

	if player.model != null:
		if _body_tween != null and _body_tween.is_valid():
			_body_tween.kill()
		_body_tween = player.model.create_tween()
		_body_tween.tween_property(
			player.model, "rotation", Vector3(lean, twist, 0.0), windup * 0.7
		)
		_body_tween.tween_property(
			player.model, "rotation", Vector3(lean * 0.35, twist * 0.55, 0.0), active
		)
		_body_tween.tween_property(player.model, "rotation", Vector3.ZERO, recovery)

	if player.fp_pivot != null:
		if _fp_tween != null and _fp_tween.is_valid():
			_fp_tween.kill()
		var strike_offset := Vector3(0.05, 0.0, -0.04)
		if str(_move.get("kind", "")) == "thrust":
			strike_offset = Vector3(0.0, 0.02, -0.12)
		_fp_tween = player.fp_pivot.create_tween()
		_fp_tween.tween_property(
			player.fp_pivot, "position", _fp_rest_position + Vector3(0.0, 0.03, 0.02), windup * 0.7
		)
		_fp_tween.tween_property(
			player.fp_pivot, "position", _fp_rest_position + strike_offset, active
		)
		_fp_tween.tween_property(player.fp_pivot, "position", _fp_rest_position, recovery)


func _reset_pose() -> void:
	if player == null:
		return
	if player.weapon_pivot != null:
		player.weapon_pivot.rotation = _rest_rotation
		player.weapon_pivot.position = _rest_position
	if player.fp_pivot != null:
		player.fp_pivot.rotation = _fp_rest_rotation
		player.fp_pivot.position = _fp_rest_position
	if player.model != null:
		player.model.rotation = Vector3.ZERO


func _vec(value) -> Vector3:
	if value is Vector3:
		return value
	return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _buildup_key(element: int) -> String:
	match element:
		Elements.FIRE:
			return "scorch_buildup"
		Elements.LIGHTNING:
			return "jolt_buildup"
		Elements.ICE:
			return "freeze_buildup"
		_:
			return "buildup"


func _is_behind(target: Node3D) -> bool:
	var to_player := player.global_position - target.global_position
	return target.global_transform.basis.z.dot(to_player.normalized()) > 0.35
