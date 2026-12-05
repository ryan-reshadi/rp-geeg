class_name PlayerEffects
extends Node

## Applies the modifiers the stats layer computed plus the trigger-based perk effects
## (kills, keywords, low health) that need moment-to-moment state.

var stats: PlayerStats = null
var player: Node3D = null
var _buff_damage := 0.0
var _buff_timer := 0.0
var _buff_resist := 0.0
var _buff_resist_timer := 0.0


func setup(player_node: Node3D, player_stats: PlayerStats) -> void:
	player = player_node
	stats = player_stats


func mod(key: String, default_value: float = 0.0) -> float:
	return stats.mod(key, default_value) if stats != null else default_value


func damage_multiplier(keyword: String) -> float:
	var multiplier := 1.0
	match keyword:
		"ignite":
			multiplier += mod("ignite_damage")
		"shatter":
			multiplier += mod("shatter_damage")
		"chain":
			multiplier += mod("chain_damage")
	multiplier += _buff_damage
	return multiplier


func resistance_multiplier() -> float:
	var multiplier := 1.0
	if mod("low_health_resist") > 0.0 and player != null:
		var health := player.get_node_or_null("Health") as Health
		if health != null and health.fraction() < 0.35:
			multiplier += mod("low_health_resist")
	multiplier += _buff_resist
	return multiplier


func heavy_multiplier() -> float:
	return 1.0 + mod("heavy_damage")


func buoyancy() -> int:
	return 0


## Called by the player whenever a swing or ability connects.
func on_damage_dealt(amount: float) -> void:
	if mod("super_on_hit") > 0.0 and player != null and player.has_method("add_super"):
		player.call("add_super", mod("super_on_hit") * 100.0 * (amount / 40.0))


func on_enemy_killed() -> void:
	if player == null:
		return
	var health := player.get_node_or_null("Health") as Health
	var healed := mod("heal_on_kill")
	if healed > 0.0 and health != null:
		health.heal(healed)
	var grenade_energy := mod("grenade_energy_on_kill")
	if grenade_energy > 0.0 and player.has_method("add_energy"):
		player.call("add_energy", "grenade", grenade_energy)
	var super_on_kill := mod("super_on_kill")
	if super_on_kill > 0.0 and player.has_method("add_super"):
		player.call("add_super", super_on_kill * 100.0)
	if mod("heavy_kill_refund") > 0.0 and bool(player.get("last_hit_heavy")):
		if player.has_method("add_energy"):
			player.call("add_energy", "melee", 0.5)
		player.set("last_hit_heavy", false)


func on_keyword(keyword: String) -> void:
	match keyword:
		"ignite":
			_grant_damage_buff(mod("ignite_empower"), 5.0)
			var barrier := mod("barrier_on_ignite")
			if barrier > 0.0 and player != null:
				var health := player.get_node_or_null("Health") as Health
				if health != null:
					health.add_shield(barrier, Elements.FIRE)
		"freeze":
			_grant_resist_buff(mod("freeze_resist"), 4.0)


func grant_damage_buff(amount: float, duration: float) -> void:
	_grant_damage_buff(amount, duration)


func grant_resist_buff(amount: float, duration: float) -> void:
	_grant_resist_buff(amount, duration)


func _grant_damage_buff(amount: float, duration: float) -> void:
	if amount <= 0.0:
		return
	_buff_damage = maxf(_buff_damage, amount)
	_buff_timer = maxf(_buff_timer, duration)


func _grant_resist_buff(amount: float, duration: float) -> void:
	if amount <= 0.0:
		return
	_buff_resist = maxf(_buff_resist, amount)
	_buff_resist_timer = maxf(_buff_resist_timer, duration)


func _process(delta: float) -> void:
	if _buff_timer > 0.0:
		_buff_timer -= delta
		if _buff_timer <= 0.0:
			_buff_damage = 0.0
	if _buff_resist_timer > 0.0:
		_buff_resist_timer -= delta
		if _buff_resist_timer <= 0.0:
			_buff_resist = 0.0
