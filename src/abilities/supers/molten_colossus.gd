extends SuperBase

## Tank / Fire. Roaming: lava armour with heavy damage reduction; every slam sends a
## fire wave forward and ignites everything caught in the arc.


func super_id() -> String:
	return "molten_colossus"


func _on_activate() -> void:
	tick_interval = 0.85
	if player != null:
		player.effects.grant_resist_buff(0.6 + mod("super_resist"), duration)
		make_aura(Elements.color_of(Elements.FIRE), 0.85, 0.8)
		VFX.burst(get_parent(), origin() + Vector3(0, 1.0, 0), Elements.color_of(Elements.FIRE), 3.0)
	EventBus.notify.emit("Molten Colossus")


func _on_tick(_interval: float) -> void:
	var dealt := damage_cone(6.5, 130.0, 58.0, Elements.FIRE, 55.0, "ignite")
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.FIRE), 6.5)
	if dealt > 0.0 and player != null:
		player.add_super(1.5)


func _on_end() -> void:
	if player != null:
		VFX.burst(get_parent(), origin() + Vector3(0, 1.0, 0), Elements.color_of(Elements.FIRE), 2.0)
