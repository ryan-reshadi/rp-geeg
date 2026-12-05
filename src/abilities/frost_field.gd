extends Area3D

## Slowing frost floor left by Ice supers and grenades. Damages and chills anything
## that stands in it, then removes itself.

var duration := 6.0
var radius := 4.0
var damage_per_second := 8.0
var owner_player: Node = null
var _tick := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	body_entered.connect(_on_body_entered)
	monitoring = true


func _process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		for body in get_overlapping_bodies():
			if body.is_in_group("enemies"):
				var info := DamageInfo.make(damage_per_second * 0.5, Elements.ICE, owner_player, "frost")
				body.call("take_damage", info)
				var status = body.get("status")
				if status is StatusContainer:
					(status as StatusContainer).apply_buildup(Elements.ICE, 12.0)


func _on_body_entered(_body: Node3D) -> void:
	pass
