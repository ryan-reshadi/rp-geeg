extends SuperBase

## Mage / Fire. Roaming: hover above the fight and sweep a long flame beam that stacks
## Scorch. Damage scales with the Cinder Reach aspect.


func super_id() -> String:
	return "cinder_crown"


func _on_activate() -> void:
	tick_interval = 0.4
	if player != null:
		player.set("hover", true)
		player.set("velocity", Vector3(0, 6.0, 0))
	EventBus.notify.emit("Cinder Crown")


func _on_tick(_interval: float) -> void:
	var reach := 14.0 * (1.0 + mod("super_beam"))
	var dealt := damage_cone(reach, 34.0, 30.0 + mod("super_damage") * 40.0, Elements.FIRE, 42.0, "super")
	var end_point := origin() + forward() * reach
	VFX.arc(get_parent(), origin() + Vector3(0, -0.4, 0), end_point, Elements.color_of(Elements.FIRE))
	VFX.burst(get_parent(), end_point, Elements.color_of(Elements.FIRE), 1.4)
	if dealt > 0.0 and player != null:
		player.add_super(1.5)


func _on_end() -> void:
	if player != null:
		player.set("hover", false)
