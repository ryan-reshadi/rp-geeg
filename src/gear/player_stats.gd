class_name PlayerStats
extends RefCounted

## Derived stats: armor stats + class/subclass/aspect/fragment/perk modifiers.
## Tiers of 10 mirror Destiny's stat wheels: each tier is a visible step. A class's
## favoured stat gains one tier, and the equipped weapons contribute weight and guard.

const STAT_KEYS := ["health", "armor", "mobility", "recovery", "discipline", "strength", "intellect"]
const STAT_LABELS := {
	"health": "Health",
	"armor": "Armor",
	"mobility": "Mobility",
	"recovery": "Recovery",
	"discipline": "Discipline",
	"strength": "Strength",
	"intellect": "Intellect",
}

var values := {
	"health": 20,
	"armor": 20,
	"mobility": 20,
	"recovery": 20,
	"discipline": 20,
	"strength": 20,
	"intellect": 20,
}

var modifiers := {}
var class_def: ClassDef = null


static func build(profile: PlayerProfile) -> PlayerStats:
	var stats := PlayerStats.new()
	stats.class_def = ContentDB.get_class_def(profile.class_id)
	for key in STAT_KEYS:
		stats.values[key] = 10

	# Gear stats and gear perks. Armor contributes the seven stats; both armor and
	# weapons contribute perks, which is how exotic weapons change the build.
	for item in profile.inventory.equipped_items():
		if item.kind == "armor":
			var armor := item.definition() as ArmorDef
			if armor != null:
				var scale := 1.0 + float(item.power - 1) * 0.04
				for key in STAT_KEYS:
					var base := float(armor.stats.get(key, 0))
					if base > 0.0:
						stats.values[key] = int(stats.values[key]) + roundi(base * scale)
		elif item.kind == "weapon":
			var weapon := item.definition() as WeaponDef
			if weapon != null:
				stats.modifiers["equip_weight"] = float(stats.modifiers.get("equip_weight", 0.0)) + weapon.weight
				stats.modifiers["guard_resist"] = float(stats.modifiers.get("guard_resist", 0.0)) + weapon.guard * 0.001
		for perk in item.perks():
			stats.merge_modifiers(perk.modifiers)

	# Subclass baseline plus chosen aspects and fragments.
	var subclass := ContentDB.get_subclass(profile.subclass_id)
	if subclass != null:
		stats.merge_modifiers(subclass.stat_bonus)
		for aspect_id in profile.aspects:
			var aspect := subclass.aspect_by_id(aspect_id)
			if aspect != null:
				stats.merge_modifiers(aspect.modifiers)
		for fragment_id in profile.fragments:
			var fragment := ContentDB.get_fragment(fragment_id)
			if fragment != null:
				stats.merge_modifiers(fragment.modifiers)
	return stats


func merge_modifiers(source: Dictionary) -> void:
	for key in source.keys():
		var key_string := str(key)
		if values.has(key_string):
			values[key_string] = int(values[key_string]) + roundi(float(source[key]))
		else:
			modifiers[key_string] = float(modifiers.get(key_string, 0.0)) + float(source[key])


func favoured(stat: String) -> bool:
	return class_def != null and class_def.favored_stat == stat


## The class's favoured stat counts one tier higher once it has any real investment.
func favoured_bonus(stat: String) -> int:
	if favoured(stat) and float(values.get(stat, 0)) >= 10.0:
		return 1
	return 0


func raw_tier(stat: String) -> int:
	return clampi(int(floor(float(values.get(stat, 0)) / 10.0)), 0, 10)


func tier(stat: String) -> int:
	return clampi(raw_tier(stat) + favoured_bonus(stat), 0, 10)


func mod(key: String, default_value: float = 0.0) -> float:
	return float(modifiers.get(key, default_value))


func max_health() -> float:
	var base := 190.0
	if class_def != null:
		base = class_def.base_health
	var bonus := float(values["health"]) * 1.6
	return roundf(base + bonus + mod("max_health"))


func damage_resist() -> float:
	var resist := float(tier("armor")) * 0.022
	resist += mod("damage_resist") + mod("guard_resist")
	return clampf(resist, 0.0, 0.75)


func equip_weight() -> float:
	return mod("equip_weight")


func guard_value() -> float:
	return mod("guard_resist") * 1000.0


func move_speed_mult() -> float:
	var speed := 1.0 + float(tier("mobility")) * 0.012 + mod("move_speed")
	speed -= equip_weight() * 0.0035
	return clampf(speed, 0.72, 1.75)


func regen_delay() -> float:
	## Seconds without damage before passive regeneration starts.
	var delay := 8.0 - float(tier("recovery")) * 0.45
	delay *= 1.0 + mod("regen_delay")
	return clampf(delay, 2.0, 12.0)


func regen_rate() -> float:
	return 3.0 + float(tier("recovery")) * 1.1 + mod("regen_rate")


func cooldown_mult(kind: String) -> float:
	match kind:
		"grenade":
			return clampf(1.0 - float(tier("discipline")) * 0.055 + mod("grenade_cooldown"), 0.35, 1.60)
		"melee":
			return clampf(1.0 - float(tier("strength")) * 0.055 + mod("melee_cooldown"), 0.35, 1.60)
		"class":
			return clampf(1.0 - float(tier("intellect")) * 0.04 + mod("class_ability_cooldown"), 0.40, 1.60)
		"super":
			return clampf(1.0 - float(tier("intellect")) * 0.035 + mod("super_cooldown"), 0.45, 1.60)
		_:
			return 1.0


## Discipline and Intellect both feed energy refunds; gear perks can add more.
func ability_energy_mult() -> float:
	return 1.0 + float(tier("discipline")) * 0.012 + float(tier("intellect")) * 0.012 + mod("ability_energy")


func weapon_damage_mult() -> float:
	return 1.0 + mod("weapon_damage") + mod("damage")


func super_gain_mult() -> float:
	return 1.0 + mod("super_gain")


func crit_chance() -> float:
	return clampf(0.05 + mod("crit_chance") + float(tier("mobility")) * 0.004, 0.0, 0.75)


func attack_speed_mult() -> float:
	return 1.0 + mod("attack_speed")


func to_dict() -> Dictionary:
	return {"values": values.duplicate(), "modifiers": modifiers.duplicate()}
