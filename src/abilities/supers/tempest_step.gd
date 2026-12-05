extends SuperBase

## Rogue / Lightning. Roaming: mark up to three targets, then dash through them one at a
## time with the dash input. Each mark detonates for heavy damage.

var _marks: Array[Node3D] = []
var _mark_rings: Array[MeshInstance3D] = []


func super_id() -> String:
	return "tempest_step"


func _on_activate() -> void:
	tick_interval = 0.5
	_marks.clear()
	EventBus.notify.emit("Tempest Step")


func _on_tick(_interval: float) -> void:
	var targets := Combat.enemies_in_radius(get_tree(), origin(), 16.0)
	for enemy in targets:
		if _marks.size() >= 3:
			break
		if enemy in _marks:
			continue
		_marks.append(enemy)
		VFX.arc(get_parent(), origin() + Vector3(0, 1.0, 0), enemy.global_position, Elements.color_of(Elements.LIGHTNING))
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.55
		ring_mesh.outer_radius = 0.72
		ring_mesh.rings = 16
		ring_mesh.ring_segments = 6
		ring.mesh = ring_mesh
		ring.material_override = Palette.emissive(Elements.color_of(Elements.LIGHTNING), 2.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		enemy.add_child(ring)
		ring.position = Vector3(0, 0.06, 0)
		_mark_rings.append(ring)


func _tick(_delta: float) -> void:
	if player == null or not Input.is_action_just_pressed("dash"):
		return
	while not _marks.is_empty():
		var mark: Node3D = _marks.pop_back()
		if mark == null or not is_instance_valid(mark):
			continue
		var health := mark.get_node_or_null("Health") as Health
		if health != null and health.dead:
			continue
		dash_to(mark.global_position + Vector3(0, 1.2, 0) - mark.global_position.normalized() * 1.6)
		player.set("i_frames", 0.35)
		Combat.deal_damage(mark, DamageInfo.make(110.0, Elements.LIGHTNING, player, "super"))
		Combat.apply_buildup(mark, Elements.LIGHTNING, 40.0)
		VFX.burst(get_parent(), mark.global_position, Elements.color_of(Elements.LIGHTNING), 2.4)
		VFX.arc(get_parent(), origin(), mark.global_position, Elements.color_of(Elements.LIGHTNING))
		return


func _on_end() -> void:
	_marks.clear()
	for ring in _mark_rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_mark_rings.clear()
