class_name ItemInstance
extends RefCounted

## A rolled piece of gear: which definition, what power, what rarity, what perks.

const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary", "Exotic"]
const RARITY_COLORS := [
	Color("#c9c4d6"),
	Color("#5fa8ff"),
	Color("#a879ff"),
	Color("#e0a94a"),
	Color("#ff8a4a"),
]

var def_id := ""
var kind := "weapon"
var power := 1
var rarity := 0
var perk_ids: Array[String] = []
var instance_id := 0


static func roll(
	def_id_in: String,
	kind_in: String,
	power_in: int,
	rarity_in: int,
	rng: RandomNumberGenerator = null
) -> ItemInstance:
	var item := ItemInstance.new()
	item.def_id = def_id_in
	item.kind = kind_in
	item.power = clampi(power_in, 1, 60)
	item.rarity = clampi(rarity_in, 0, 4)
	item.instance_id = rng.randi_range(1, 2147483000) if rng != null else randi_range(1, 2147483000)
	return item


func definition() -> Resource:
	if kind == "weapon":
		return GearDB.get_weapon(def_id)
	return GearDB.get_armor(def_id)


func display_name() -> String:
	var definition := definition()
	if definition == null:
		return "Unknown"
	if definition is WeaponDef:
		return (definition as WeaponDef).display_name
	return (definition as ArmorDef).display_name


func rarity_name() -> String:
	return RARITY_NAMES[clampi(rarity, 0, 4)]


func rarity_color() -> Color:
	return RARITY_COLORS[clampi(rarity, 0, 4)]


func power_scale() -> float:
	return 1.0 + float(power - 1) * 0.06


## Armour stats scale more gently than weapon damage. One formula for every caller.
func stat_scale() -> float:
	return 1.0 + float(power - 1) * 0.04


func slot() -> String:
	var definition := definition()
	if definition is WeaponDef:
		return (definition as WeaponDef).slot
	if definition is ArmorDef:
		return (definition as ArmorDef).slot
	return "primary"


func class_id() -> String:
	var definition := definition()
	if definition is WeaponDef:
		return (definition as WeaponDef).class_id
	if definition is ArmorDef:
		return (definition as ArmorDef).class_id
	return ""


## Rough number used by autoequip and comparison arrows.
func score() -> float:
	var definition := definition()
	if definition is WeaponDef:
		var weapon := definition as WeaponDef
		return weapon.damage * power_scale() * (weapon.attacks_per_second + 0.6) + float(rarity) * 6.0
	if definition is ArmorDef:
		var armor := definition as ArmorDef
		var total := 0.0
		for key in armor.stats.keys():
			total += float(armor.stats[key])
		return total * stat_scale() + float(rarity) * 8.0
	return 0.0


func perks() -> Array[PerkDef]:
	var result: Array[PerkDef] = []
	for perk_id in perk_ids:
		var perk := GearDB.get_perk(perk_id)
		if perk != null:
			result.append(perk)
	return result


func describe() -> String:
	var definition := definition()
	if definition == null:
		return ""
	if definition is WeaponDef:
		var weapon := definition as WeaponDef
		return "%s • %s • %.0f damage • %.1f m reach • %.0f° arc • %.1f/s" % [
			weapon.family.capitalize(),
			weapon.range_band(),
			weapon.damage * power_scale(),
			weapon.reach,
			weapon.arc,
			weapon.attacks_per_second,
		]
	var armor := definition as ArmorDef
	var parts: Array[String] = []
	for key in ["health", "armor", "mobility", "recovery", "discipline", "strength", "intellect"]:
		var value := float(armor.stats.get(key, 0))
		if value > 0.0:
			parts.append("%s +%d" % [key.capitalize(), roundi(value * stat_scale())])
	return armor.slot.capitalize() + " • " + ", ".join(parts)


func to_dict() -> Dictionary:
	return {
		"def": def_id,
		"kind": kind,
		"power": power,
		"rarity": rarity,
		"perks": perk_ids,
		"id": instance_id,
	}


static func from_dict(data: Dictionary) -> ItemInstance:
	var item := ItemInstance.new()
	item.def_id = str(data.get("def", ""))
	item.kind = str(data.get("kind", "weapon"))
	item.power = int(data.get("power", 1))
	item.rarity = int(data.get("rarity", 0))
	item.instance_id = int(data.get("id", randi_range(1, 2147483000)))
	item.perk_ids.clear()
	for perk_id in data.get("perks", []):
		item.perk_ids.append(str(perk_id))
	return item
