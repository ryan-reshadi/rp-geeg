class_name MeleeController
extends Node

## Anticipation -> active -> recovery melee state machine with a three-hit light combo,
## a heavy, per-swing hit tracking, poise, backstabs, crits, hit-stop and element buildup.

const COMBO_WINDOW := 0.65
const COMBO_MULTIPLIERS := [1.0, 1.05, 1.3]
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


func setup(player_node: Player) -> void:
	player = player_node
	refresh_weapon()


func refresh_weapon() -> void:
	item = player.profile.inventory.equipped_in("primary") if player.profile != null else null
	weapon = item.definition() as WeaponDef if item != null else null


## How long this weapon takes per swing, before the player's attack-speed mods.
func swing_duration(heavy: bool = false) -> float:
	if weapon == null:
		return 0.0
	var base := 0.3 if heavy else 0.15
	return base * _swing_scale()


## Poise is how much a weapon rattles the world: heavier impact means longer hit-stop.
func impact_seconds(heavy: bool = false) -> float:
	if weapon == null:
		return 0.0
	var impact := minf(0.03 + weapon.poise * 0.0012, 0.16)
	return impact * (1.6 if heavy else 1.0)


func _swing_scale() -> float:
	var tempo := 1.0
	if player != null and player.stats != null:
		tempo = maxf(player.stats.attack_speed_mult(), 0.25)
	return REFERENCE_APS / maxf(weapon.attacks_per_second, 0.2) / tempo


func try_attack(heavy: bool) -> bool:
	if player == null or weapon == null or player.is_dead:
		return false
	if phase == "windup":
		return false
	var chained := _combo_window > 0.0
	combo_index = (combo_index + 1) % COMBO_MULTIPLIERS.size() if chained else 0
	phase = "windup"
	_heavy = heavy
	_phase_time = swing_duration(heavy)
	_combo_window = 0.0
	attack_count += 1
	_swing_animation(heavy, maxf(player.stats.attack_speed_mult(), 0.25))
	return true


func cancel() -> void:
	phase = ""
	_phase_time = 0.0
	_combo_window = 0.0
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if _combo_window > 0.0:
		_combo_window = maxf(_combo_window - delta, 0.0)
	if phase == "":
		return
	_phase_time -= delta
	if phase == "windup" and _phase_time <= 0.0:
		_strike()
		phase = "recovery"
		_phase_time = (0.24 if _heavy else 0.13) * _swing_scale()
	elif phase == "recovery" and _phase_time <= 0.0:
		phase = ""
		_combo_window = COMBO_WINDOW


func _strike() -> void:
	if weapon == null or player == null:
		return
	var stats := player.stats
	var base := weapon.damage * (item.power_scale() if item != null else 1.0) * stats.weapon_damage_mult()
	if _heavy:
		base *= 1.65 * player.effects.heavy_multiplier()
	base *= float(COMBO_MULTIPLIERS[combo_index])
	var element := weapon.element
	if element == Elements.NONE and player.subclass != null:
		element = player.subclass.element
	player.last_hit_heavy = _heavy
	var center := player.global_position + Vector3(0, 1.0, 0)
	var forward := -player.global_transform.basis.z
	var targets := Combat.enemies_in_cone(get_tree(), center, forward, weapon.reach + 0.35, weapon.arc)
	last_strike = {
		"reach": weapon.reach,
		"arc": weapon.arc,
		"poise": weapon.poise,
		"damage": base,
		"targets": targets.size(),
		"heavy": _heavy,
		"swing": swing_duration(_heavy),
		"impact": impact_seconds(_heavy),
	}
	var total := 0.0
	for target in targets:
		var info := DamageInfo.make(base, element, player, "")
		info.heavy = _heavy
		info.poise = weapon.poise * (2.0 if _heavy else 1.0)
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
		VFX.burst(target.get_parent(), target.global_position + Vector3(0, 1.0, 0), Elements.color_of(element), 1.1)
		if bool(GameState.settings().get("damage_numbers", true)):
			VFX.damage_number(
				target.get_parent(), target.global_position, dealt,
				Elements.color_of(element), info.crit
			)
	if total > 0.0:
		GameState.mark_tutorial("melee")
		EventBus.hit_landed.emit(center, _heavy)
		player.add_super(minf(total * 0.06, 6.0))
		player.effects.on_damage_dealt(total)
		var shake := clampf(weapon.poise * 0.0018 + 0.04, 0.05, 0.22)
		player.camera_rig.shake(shake if not _heavy else shake * 1.6)
		HitStop.request(impact_seconds(_heavy), 0.18)
	VFX.arc(
		get_tree().current_scene if get_tree().current_scene != null else player.get_parent(),
		player.global_position + Vector3(0, 1.0, 0),
		player.global_position + Vector3(0, 1.0, 0) - player.global_transform.basis.z * weapon.reach,
		Elements.color_of(element)
	)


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


func _swing_animation(heavy: bool, speed: float) -> void:
	if player.weapon_pivot == null:
		return
	var pivot := player.weapon_pivot
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	pivot.rotation = Vector3(-1.1, 0.0, -0.25)
	_swing_tween = pivot.create_tween()
	var duration := (0.34 if heavy else 0.2) * REFERENCE_APS / maxf(weapon.attacks_per_second, 0.2) / speed
	_swing_tween.tween_property(pivot, "rotation", Vector3(0.9, 0.2, 0.5), duration)
	_swing_tween.tween_property(pivot, "rotation", Vector3(0.0, 0.0, -0.25), 0.12)
