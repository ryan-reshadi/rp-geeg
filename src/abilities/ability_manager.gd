class_name AbilityManager
extends Node

## Grenade, charged melee, class ability and super, each with its own cooldown scaled by
## stats and subclass data. Class abilities are the same for every element of a class:
## Mage Rift, Tank Bastion, Rogue Shift.

const SUPER_SCRIPTS := {
	"cinder_crown": "res://src/abilities/supers/cinder_crown.gd",
	"arc_tempest": "res://src/abilities/supers/arc_tempest.gd",
	"frost_chorus": "res://src/abilities/supers/frost_chorus.gd",
	"molten_colossus": "res://src/abilities/supers/molten_colossus.gd",
	"voltaic_bulwark": "res://src/abilities/supers/voltaic_bulwark.gd",
	"glacier_tomb": "res://src/abilities/supers/glacier_tomb.gd",
	"solar_waltz": "res://src/abilities/supers/solar_waltz.gd",
	"tempest_step": "res://src/abilities/supers/tempest_step.gd",
	"shatterpoint": "res://src/abilities/supers/shatterpoint.gd",
}

var player: Player = null
var cooldowns := {"grenade": 0.0, "melee": 0.0, "class": 0.0}
var totals := {"grenade": 1.0, "melee": 1.0, "class": 1.0}
var active_super: SuperBase = null
var _secondary_cooldown := 0.0


func setup(player_node: Player) -> void:
	player = player_node


func _physics_process(delta: float) -> void:
	if player == null:
		return
	for key in cooldowns.keys():
		if float(cooldowns[key]) > 0.0:
			cooldowns[key] = maxf(float(cooldowns[key]) - delta, 0.0)
			EventBus.cooldown_changed.emit(key, float(cooldowns[key]), float(totals[key]))
	_secondary_cooldown = maxf(_secondary_cooldown - delta, 0.0)


func ready_for(key: String) -> bool:
	return float(cooldowns.get(key, 0.0)) <= 0.0


func add_energy(kind: String, fraction: float) -> void:
	if not cooldowns.has(kind) or fraction <= 0.0:
		return
	var energy := fraction
	if player != null and player.stats != null:
		energy *= player.stats.ability_energy_mult()
	var total := maxf(float(totals[kind]), 0.1)
	cooldowns[kind] = maxf(float(cooldowns[kind]) - total * energy, 0.0)
	EventBus.cooldown_changed.emit(kind, float(cooldowns[kind]), total)


# --- grenade -------------------------------------------------------------------

func use_grenade() -> void:
	if player == null or player.subclass == null or not ready_for("grenade"):
		return
	var subclass := player.subclass
	var total := subclass.grenade_cooldown * player.stats.cooldown_mult("grenade")
	cooldowns["grenade"] = total
	totals["grenade"] = total
	EventBus.ability_used.emit("grenade", total)
	GameState.mark_tutorial("ability")

	var grenade := Grenade.new()
	grenade.element = subclass.element
	grenade.damage = subclass.grenade_damage * player.stats.weapon_damage_mult() * (1.0 + player.mod("grenade_damage"))
	grenade.radius = subclass.grenade_radius
	grenade.thrower = player
	grenade.start = player.global_position + Vector3(0, 1.3, 0)
	grenade.target = player.aim_point(18.0)
	grenade.frost_floor = subclass.element == Elements.ICE
	player.get_parent().add_child(grenade)


# --- charged melee -------------------------------------------------------------

func use_charged_melee() -> void:
	if player == null or player.subclass == null or not ready_for("melee"):
		return
	var subclass := player.subclass
	var total := subclass.melee_cooldown * player.stats.cooldown_mult("melee")
	cooldowns["melee"] = total
	totals["melee"] = total
	EventBus.ability_used.emit("melee", total)
	GameState.mark_tutorial("ability")

	var damage := subclass.melee_damage * player.stats.weapon_damage_mult()
	var center := player.global_position + Vector3(0, 1.0, 0)
	var forward := -player.global_transform.basis.z
	var targets: Array[Node3D] = []
	if player.class_def != null and player.class_def.id == "tank":
		targets = Combat.enemies_in_radius(get_tree(), center, 3.4)
		VFX.shockwave(player.get_parent(), center, subclass.color(), 3.6)
	elif player.class_def != null and player.class_def.id == "rogue":
		player.velocity = forward * 16.0
		targets = Combat.enemies_in_cone(get_tree(), center, forward, 3.2, 120.0)
		VFX.trail(player.get_parent(), center, subclass.color())
	else:
		targets = Combat.enemies_in_cone(get_tree(), center, forward, 4.0, 90.0)
		VFX.burst(player.get_parent(), center + forward * 1.6, subclass.color(), 1.6)
	var dealt := Combat.damage_targets(
		targets, damage, subclass.element, player, subclass.melee_buildup, "melee_ability"
	)
	if dealt > 0.0:
		player.add_super(4.0)
		HitStop.request(0.06, 0.2)
		player.camera_rig.shake(0.16)
		EventBus.notify.emit(subclass.melee_name)


# --- class ability -------------------------------------------------------------

func use_class_ability() -> void:
	if player == null or player.class_def == null or not ready_for("class"):
		return
	var class_def := player.class_def
	var total := class_def.class_ability_cooldown * player.stats.cooldown_mult("class")
	cooldowns["class"] = total
	totals["class"] = total
	EventBus.ability_used.emit("class", total)
	GameState.mark_tutorial("ability")
	EventBus.notify.emit(class_def.class_ability_name)

	match class_def.class_ability_id:
		"rift":
			var rift := RiftField.new()
			rift.owner_player = player
			player.get_parent().add_child(rift)
			rift.global_position = player.global_position
		"bastion":
			var barrier := Barrier.new()
			barrier.owner_player = player
			barrier.width = 3.2 * (1.0 + player.stats.mod("barrier_health"))
			player.get_parent().add_child(barrier)
			var forward := -player.global_transform.basis.z
			barrier.global_position = player.global_position + forward * 2.3
			barrier.rotation.y = player.yaw
		"shift":
			player.class_shift()


# --- super ---------------------------------------------------------------------

func use_super() -> void:
	if player == null or player.subclass == null:
		return
	# A finished super frees itself but stays referenced until the next cast.
	if active_super != null and not is_instance_valid(active_super):
		active_super = null
	if active_super != null and active_super.active:
		EventBus.notify.emit("Super already active")
		return
	if not player.spend_super():
		EventBus.notify.emit("Super not ready")
		return
	var path := str(SUPER_SCRIPTS.get(player.subclass.super_id, ""))
	if path == "":
		return
	var script := load(path) as Script
	if script == null:
		EventBus.notify.emit("Super unavailable")
		return
	var super_node := script.new() as SuperBase
	super_node.duration = player.subclass.super_duration
	player.get_parent().add_child(super_node)
	active_super = super_node
	# Each super announces itself in _on_activate; announcing here doubled the toast.
	super_node.activate(player)
	GameState.mark_tutorial("super")


# --- secondary weapon ----------------------------------------------------------

func use_secondary() -> void:
	if player == null or player.profile == null or _secondary_cooldown > 0.0:
		return
	var item := player.profile.inventory.equipped_in("secondary")
	if item == null:
		return
	var definition := item.definition() as WeaponDef
	if definition == null:
		return
	_secondary_cooldown = 1.0 / maxf(definition.attacks_per_second, 0.2)
	var element := definition.element
	if element == Elements.NONE and player.subclass != null:
		element = player.subclass.element
	var aim := player.aim_point(definition.reach + 4.0)
	var origin := player.global_position + Vector3(0, 1.2, 0)
	if definition.reach >= 5.0:
		var projectile := Projectile.new()
		projectile.start_position = origin
		projectile.direction = (aim - origin).normalized()
		projectile.speed = 26.0
		projectile.damage = definition.damage * item.power_scale() * player.stats.weapon_damage_mult()
		projectile.element = element
		projectile.shooter = player
		projectile.hostile = false
		player.get_parent().add_child(projectile)
	else:
		var targets := Combat.enemies_in_cone(
			get_tree(), origin, (aim - origin).normalized(), definition.reach, 40.0
		)
		Combat.damage_targets(targets, definition.damage * item.power_scale(), element, player, 24.0)
		VFX.burst(player.get_parent(), aim, Elements.color_of(element), 1.4)
	EventBus.ability_used.emit("secondary", _secondary_cooldown)
