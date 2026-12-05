class_name Health
extends Node

## Health + elemental shield pool. Shields absorb by element: countering them eats them
## at 2x, matching element barely scratches, and overflow is scaled proportionally.

signal damaged(amount: float, info: DamageInfo)
signal healed(amount: float)
signal died
signal shield_broken(element: int)
signal health_changed(current: float, maximum: float)

var max_health := 100.0
var current := 100.0
var shield_max := 0.0
var shield := 0.0
var shield_element := Elements.NONE
var invulnerable := false
var dead := false
var last_damage_ms := -100000

var _regen_rate := 0.0


func _ready() -> void:
	current = max_health


func setup(health_value: float, shield_value: float = 0.0, element: int = Elements.NONE) -> void:
	max_health = maxf(health_value, 1.0)
	current = max_health
	shield_max = maxf(shield_value, 0.0)
	shield = shield_max
	shield_element = element
	dead = false
	health_changed.emit(current, max_health)


func apply(info: DamageInfo) -> float:
	if dead or invulnerable:
		return 0.0
	var incoming := maxf(info.amount, 0.0)
	if incoming <= 0.0:
		return 0.0
	last_damage_ms = Time.get_ticks_msec()
	var spent_on_shield := 0.0
	if shield > 0.0 and shield_element != Elements.NONE:
		var scale := Elements.multiplier(info.element, shield_element)
		var effective := incoming * scale
		if effective >= shield:
			spent_on_shield = shield
			var leftover := (effective - shield) / maxf(scale, 0.01)
			shield = 0.0
			incoming = leftover
			shield_broken.emit(shield_element)
		else:
			spent_on_shield = effective
			shield -= effective
			incoming = 0.0
	if incoming > 0.0:
		current = maxf(current - incoming, 0.0)
	var dealt := incoming + spent_on_shield
	damaged.emit(dealt, info)
	health_changed.emit(current, max_health)
	if current <= 0.0 and not dead:
		dead = true
		died.emit()
	return dealt


func heal(amount: float) -> float:
	if dead or amount <= 0.0:
		return 0.0
	var before := current
	current = minf(current + amount, max_health)
	var healed_amount := current - before
	if healed_amount > 0.0:
		healed.emit(healed_amount)
		health_changed.emit(current, max_health)
	return healed_amount


func set_regen(rate: float) -> void:
	_regen_rate = maxf(rate, 0.0)


func add_shield(amount: float, element: int) -> void:
	if amount <= 0.0:
		return
	shield_max = maxf(shield_max, amount)
	shield_element = element
	shield = minf(shield + amount, shield_max)


func fraction() -> float:
	return clampf(current / maxf(max_health, 0.001), 0.0, 1.0)


func total_fraction() -> float:
	return clampf((current + shield) / maxf(max_health + shield_max, 0.001), 0.0, 1.0)


func seconds_since_damage() -> float:
	return (Time.get_ticks_msec() - last_damage_ms) / 1000.0
