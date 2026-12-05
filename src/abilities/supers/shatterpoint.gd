extends SuperBase

## Rogue / Ice. Immediate: mark the area, detonate every frozen target, then pulse the
## mark three times. The single highest burst in the game if the room is already frozen.

const PULSE_DAMAGE := 62.0
const MARK_RADIUS := 10.0

var _pulses := 0
var _pulse_timer := 0.0


func super_id() -> String:
	return "shatterpoint"


func _on_activate() -> void:
	tick_interval = 10.0
	for enemy in Combat.enemies_in_radius(get_tree(), origin(), MARK_RADIUS):
		var status = enemy.get("status")
		if status is StatusContainer and (status as StatusContainer).frozen:
			Combat.deal_damage(enemy, DamageInfo.make(220.0, Elements.ICE, player, "shatter"))
			VFX.burst(get_parent(), enemy.global_position, Elements.color_of(Elements.ICE), 3.0)
		else:
			Combat.apply_buildup(enemy, Elements.ICE, 60.0)
	damage_area(origin(), MARK_RADIUS, PULSE_DAMAGE, Elements.ICE, 0.0, "shatter")
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.ICE), MARK_RADIUS)
	_pulse_timer = 0.35
	EventBus.notify.emit("Shatterpoint")


func _tick(delta: float) -> void:
	if _pulses >= 2:
		return
	_pulse_timer -= delta
	if _pulse_timer > 0.0:
		return
	_pulses += 1
	_pulse_timer = 0.35
	damage_area(origin(), MARK_RADIUS, PULSE_DAMAGE, Elements.ICE, 0.0, "shatter")
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.ICE), MARK_RADIUS)
	if player != null:
		player.add_super(2.0)
