extends SuperBase

## Tank / Lightning. Roaming: a conducting shield that arcs lightning into everything
## nearby and refunds energy on every arc that lands.

const CHAIN_COUNT := 3


func super_id() -> String:
	return "voltaic_bulwark"


func _on_activate() -> void:
	tick_interval = 0.7
	if player != null:
		player.effects.grant_resist_buff(0.35, duration)
	make_aura(Elements.color_of(Elements.LIGHTNING), 0.95, 1.0)
	EventBus.notify.emit("Voltaic Bulwark")


func _on_tick(_interval: float) -> void:
	var targets := Combat.enemies_in_radius(get_tree(), origin(), 9.0)
	var hits := 0
	for enemy in targets:
		if hits >= CHAIN_COUNT:
			break
		Combat.deal_damage(enemy, DamageInfo.make(42.0, Elements.LIGHTNING, player, "super"))
		Combat.apply_buildup(enemy, Elements.LIGHTNING, 30.0)
		VFX.arc(get_parent(), origin() + Vector3(0, 1.2, 0), enemy.global_position, Elements.color_of(Elements.LIGHTNING))
		hits += 1
	if hits > 0 and player != null:
		player.add_super(2.0)
		player.add_energy("grenade", 0.04 * hits)
