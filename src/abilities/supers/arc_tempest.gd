extends SuperBase

## Mage / Lightning. Roaming: a storm aura that chains arcs on a timer, and turns the
## dash into a short teleport that detonates where it lands.

const ARC_COUNT := 4


func super_id() -> String:
	return "arc_tempest"


func _on_activate() -> void:
	tick_interval = 0.55
	make_aura(Elements.color_of(Elements.LIGHTNING), 0.9, 0.9)
	EventBus.notify.emit("Arc Tempest")


func _on_tick(_interval: float) -> void:
	var targets := Combat.enemies_in_radius(get_tree(), origin(), 12.0)
	var hits := 0
	for enemy in targets:
		if hits >= ARC_COUNT:
			break
		Combat.deal_damage(enemy, DamageInfo.make(38.0, Elements.LIGHTNING, player, "super"))
		Combat.apply_buildup(enemy, Elements.LIGHTNING, 26.0)
		VFX.arc(get_parent(), origin() + Vector3(0, 1.0, 0), enemy.global_position, Elements.color_of(Elements.LIGHTNING))
		hits += 1


func _tick(_delta: float) -> void:
	if player == null or not Input.is_action_just_pressed("dash"):
		return
	var destination := origin() + forward() * 8.0
	dash_to(destination)
	player.set("i_frames", 0.4)
	damage_area(destination, 3.2, 40.0, Elements.LIGHTNING, 30.0, "super")
	VFX.burst(get_parent(), destination, Elements.color_of(Elements.LIGHTNING), 2.4)
