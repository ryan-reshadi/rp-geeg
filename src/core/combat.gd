class_name Combat
extends RefCounted

## Duck-typed combat helpers. Supers, melee, grenades and abilities all share these so
## no system needs a hard reference to the Enemy class.


static func player(tree: SceneTree) -> Node3D:
	var nodes := tree.get_nodes_in_group("player")
	if nodes.is_empty():
		return null
	return nodes[0] as Node3D


static func living_enemies(tree: SceneTree) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node in tree.get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null:
			continue
		var health := enemy.get_node_or_null("Health") as Health
		if health != null and health.dead:
			continue
		result.append(enemy)
	return result


static func enemies_in_radius(tree: SceneTree, center: Vector3, radius: float) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for enemy in living_enemies(tree):
		if enemy.global_position.distance_to(center) <= radius:
			result.append(enemy)
	return result


static func enemies_in_cone(
	tree: SceneTree, center: Vector3, forward: Vector3, reach: float, arc_degrees: float
) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var half_arc := deg_to_rad(arc_degrees * 0.5)
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	for enemy in living_enemies(tree):
		var offset := enemy.global_position - center
		var flat := Vector3(offset.x, 0.0, offset.z)
		if flat.length() > reach:
			continue
		if flat.length() < 0.05:
			result.append(enemy)
			continue
		var angle := flat_forward.angle_to(flat.normalized())
		if angle <= half_arc:
			result.append(enemy)
	return result


static func nearest_enemy(tree: SceneTree, origin: Vector3, radius: float) -> Node3D:
	var best: Node3D = null
	var best_distance := radius
	for enemy in living_enemies(tree):
		var distance := enemy.global_position.distance_to(origin)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


static func deal_damage(target: Node, info: DamageInfo) -> float:
	if target == null or not target.has_method("take_damage"):
		return 0.0
	return float(target.call("take_damage", info))


static func apply_buildup(target: Node, element: int, amount: float, source: Node = null) -> void:
	if target == null or amount <= 0.0:
		return
	var status = target.get("status")
	if status is StatusContainer:
		var container := status as StatusContainer
		if element == Elements.ICE and source != null and source.has_method("mod"):
			container.freeze_multiplier = 1.0 + float(source.call("mod", "freeze_duration", 0.0))
		container.apply_buildup(element, amount)


## Damage a set of targets, applying status buildup and returning the total dealt.
static func damage_targets(
	targets: Array[Node3D],
	amount: float,
	element: int,
	source: Node,
	buildup: float = 0.0,
	keyword: String = ""
) -> float:
	var total := 0.0
	for target in targets:
		if target == null or not is_instance_valid(target):
			continue
		var info := DamageInfo.make(amount, element, source, keyword)
		total += deal_damage(target, info)
		if buildup > 0.0:
			apply_buildup(target, element, buildup, source)
	return total
