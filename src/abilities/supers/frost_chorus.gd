extends SuperBase

## Mage / Ice. Immediate: freeze the room, then shatter it, and leave a frost floor
## that keeps the room slow after the super ends.

var _stage := 0
var _stage_timer := 0.0


func super_id() -> String:
	return "frost_chorus"


func _on_activate() -> void:
	tick_interval = 10.0
	freeze_area(origin(), 12.0)
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.ICE), 12.0)
	_stage_timer = 0.75
	EventBus.notify.emit("Frost Chorus")


func _tick(delta: float) -> void:
	if _stage != 0:
		return
	_stage_timer -= delta
	if _stage_timer > 0.0:
		return
	_stage = 1
	var dealt := damage_area(origin(), 12.0, 140.0, Elements.ICE, 0.0, "shatter")
	if player != null and dealt > 0.0:
		player.add_super(6.0)
	frost_floor(origin(), 8.0)
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.ICE), 14.0)
	time_left = minf(time_left, 0.6)
