extends SuperBase

## Rogue / Fire. Roaming: faster feet and a burning trail; every step close to an enemy
## scorches it, and the Emberdancer Wraps exotic makes the afterimages ignite.


func super_id() -> String:
	return "solar_waltz"


func _on_activate() -> void:
	tick_interval = 0.35
	if player != null:
		player.set("speed_bonus", 0.18)
	EventBus.notify.emit("Solar Waltz")


func _on_tick(_interval: float) -> void:
	var scorch := 34.0 + mod("waltz_ignite") * 30.0
	damage_area(origin(), 3.0, 22.0, Elements.FIRE, scorch, "super")
	if player != null:
		VFX.trail(get_parent(), origin(), Elements.color_of(Elements.FIRE))
		player.add_super(0.8)


func _on_end() -> void:
	if player != null:
		player.set("speed_bonus", 0.0)
