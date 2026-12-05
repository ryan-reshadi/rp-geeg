extends SuperBase

## Tank / Ice. Immediate: encase the arena in ice, freeze everything, then shatter it.
## The walls stay behind as permanent cover.

var _stage := 0
var _stage_timer := 1.1


func super_id() -> String:
	return "glacier_tomb"


func _on_activate() -> void:
	tick_interval = 10.0
	freeze_area(origin(), 14.0)
	var forward_direction := forward()
	var right := forward_direction.cross(Vector3.UP).normalized()
	for offset in [Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6)]:
		spawn_wall(origin() + offset + forward_direction * 2.0, forward_direction, 4.0)
	spawn_wall(origin() + forward_direction * 7.0, right, 6.0)
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.ICE), 14.0)
	EventBus.notify.emit("Glacier Tomb")


func _tick(delta: float) -> void:
	if _stage != 0:
		return
	_stage_timer -= delta
	if _stage_timer > 0.0:
		return
	_stage = 1
	damage_area(origin(), 14.0, 160.0, Elements.ICE, 0.0, "shatter")
	VFX.shockwave(get_parent(), origin(), Elements.color_of(Elements.ICE), 16.0)
	time_left = minf(time_left, 0.5)
