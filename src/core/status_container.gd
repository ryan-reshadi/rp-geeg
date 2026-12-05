class_name StatusContainer
extends Node

## Elemental verbs. Buildup accumulates to a threshold, then fires the keyword:
## Fire -> Ignite burst, Lightning -> Chain arc, Ice -> Freeze then Shatter on the next hit.
## Aspects, fragments and exotic perks listen to `keyword_triggered` for their triggers.

signal keyword_triggered(keyword: String, element: int)
signal stacks_changed(element: int, stacks: float)
signal frozen_changed(frozen: bool)

const LIMIT := 100.0
const DECAY_PER_SECOND := 7.0
const DECAY_DELAY := 3.5
const CHAIN_RADIUS := 9.0
const CHAIN_TARGETS := 2

var buildup := {
	Elements.FIRE: 0.0,
	Elements.LIGHTNING: 0.0,
	Elements.ICE: 0.0,
}

var frozen := false
var freeze_time_left := 0.0
var freeze_immune := false
var freeze_multiplier := 1.0
var slowdown := 0.0

var _decay_timer := 0.0
var _health: Health
var _host: Node3D
var _ignore_status := false


func _ready() -> void:
	_health = get_parent().get_node_or_null("Health") as Health
	_host = get_parent() as Node3D


func apply_buildup(element: int, amount: float) -> void:
	if element == Elements.NONE or amount <= 0.0:
		return
	if _ignore_status:
		return
	_decay_timer = DECAY_DELAY
	buildup[element] = float(buildup[element]) + amount
	stacks_changed.emit(element, float(buildup[element]))
	if float(buildup[element]) >= LIMIT:
		buildup[element] = 0.0
		_trigger(element)


func _trigger(element: int) -> void:
	match element:
		Elements.FIRE:
			_ignite()
		Elements.LIGHTNING:
			_chain()
		Elements.ICE:
			_freeze()


func _ignite() -> void:
	var damage := 46.0
	if _host != null and _host.has_method("scale_keyword_damage"):
		damage *= float(_host.call("scale_keyword_damage", "ignite"))
	_deal_keyword_damage(damage, Elements.FIRE, "ignite")
	keyword_triggered.emit("ignite", Elements.FIRE)
	if _host != null:
		EventBus.keyword_triggered.emit(_host, "ignite", _host.global_position)
		VFX.burst(_host.get_parent(), _host.global_position, Elements.color_of(Elements.FIRE), 2.2)


func _chain() -> void:
	var parent := _host.get_parent() if _host != null else null
	if _host != null and parent != null:
		var hits := 0
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if candidate == _host or not is_instance_valid(candidate):
				continue
			var enemy := candidate as Node3D
			if enemy == null:
				continue
			if enemy.global_position.distance_to(_host.global_position) > CHAIN_RADIUS:
				continue
			var health := enemy.get_node_or_null("Health") as Health
			if health == null or health.dead:
				continue
			health.apply(DamageInfo.make(30.0, Elements.LIGHTNING, _host, "chain"))
			VFX.arc(parent, _host.global_position, enemy.global_position, Elements.color_of(Elements.LIGHTNING))
			hits += 1
			if hits >= CHAIN_TARGETS:
				break
	if _host != null:
		keyword_triggered.emit("chain", Elements.LIGHTNING)
		EventBus.keyword_triggered.emit(_host, "chain", _host.global_position)


func _freeze() -> void:
	if freeze_immune:
		_deal_keyword_damage(40.0, Elements.ICE, "shatter")
		return
	frozen = true
	freeze_time_left = 2.6 * maxf(freeze_multiplier, 0.2)
	slowdown = 1.0
	frozen_changed.emit(true)
	keyword_triggered.emit("freeze", Elements.ICE)
	if _host != null:
		EventBus.keyword_triggered.emit(_host, "freeze", _host.global_position)
		VFX.burst(_host.get_parent(), _host.global_position, Elements.color_of(Elements.ICE), 1.8)


func _deal_keyword_damage(amount: float, element: int, keyword: String) -> void:
	if _health == null:
		return
	_ignore_status = true
	_health.apply(DamageInfo.make(amount, element, _host, keyword))
	_ignore_status = false


## Called by anything that lands a real hit, so a frozen target shatters.
func on_hit(info: DamageInfo) -> void:
	if not frozen or info.keyword == "shatter":
		return
	frozen = false
	freeze_time_left = 0.0
	slowdown = 0.0
	frozen_changed.emit(false)
	var damage := maxf(info.amount * 0.85, 24.0)
	_deal_keyword_damage(damage, Elements.ICE, "shatter")
	keyword_triggered.emit("shatter", Elements.ICE)
	if _host != null:
		EventBus.keyword_triggered.emit(_host, "shatter", _host.global_position)
		VFX.shockwave(_host.get_parent(), _host.global_position, Elements.color_of(Elements.ICE), 6.0)


func _physics_process(delta: float) -> void:
	if frozen:
		freeze_time_left -= delta
		if freeze_time_left <= 0.0:
			frozen = false
			slowdown = 0.0
			frozen_changed.emit(false)
			# Frozen targets that thaw without breaking leave a lingering chill.
			buildup[Elements.ICE] = 35.0
	if _decay_timer > 0.0:
		_decay_timer -= delta
		return
	for element in buildup.keys():
		if float(buildup[element]) <= 0.0:
			continue
		buildup[element] = maxf(float(buildup[element]) - DECAY_PER_SECOND * delta, 0.0)
		stacks_changed.emit(element, float(buildup[element]))


## Movement scale from chill and freeze.
func speed_multiplier() -> float:
	if frozen:
		return 0.0
	if float(buildup[Elements.ICE]) >= 50.0:
		return 0.62
	return 1.0
