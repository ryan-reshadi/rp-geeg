class_name Loot
extends RefCounted

## Drop and reward rolls. Power comes from the player's equipped power level so gear
## stays in a band the player can use without a spreadsheet. Every roll accepts an
## optional RNG so a reward table can be reproduced from a seed.

const DROP_CHANCE := 0.16
const ELITE_CHANCE := 0.55


static func _randf(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()


static func _randi(rng: RandomNumberGenerator, from: int, to: int) -> int:
	return rng.randi_range(from, to) if rng != null else randi_range(from, to)


static func roll_enemy_drop(
	profile: PlayerProfile, enemy_def: EnemyDef, elite: bool = false, rng: RandomNumberGenerator = null
) -> ItemInstance:
	if profile == null or enemy_def == null:
		return null
	var chance := DROP_CHANCE
	if enemy_def.archetype == "elite":
		chance = ELITE_CHANCE
	elif elite:
		chance = 0.45
	if enemy_def.is_boss:
		chance = 1.0
	if _randf(rng) > chance:
		return null
	var power := clampi(roundi(profile.power_level()) + _randi(rng, -1, 2), 1, 60)
	if _randf(rng) < 0.45:
		var slot := "primary" if _randf(rng) < 0.6 else "secondary"
		return GearDB.random_weapon(profile.class_id, slot, power, rng)
	return GearDB.random_armor(profile.class_id, power, rng)


static func roll_mission_reward(
	profile: PlayerProfile, mission: MissionDef, rng: RandomNumberGenerator = null
) -> Array[ItemInstance]:
	var result: Array[ItemInstance] = []
	if mission == null:
		return result
	var power := clampi(roundi(profile.power_level()) + 2, 2, 60)
	var primary := GearDB.random_weapon(profile.class_id, "primary", power, rng)
	if primary != null:
		primary.rarity = maxi(primary.rarity, 2)
		GearDB.ensure_perks(primary)
		result.append(primary)
	var armor := GearDB.random_armor(profile.class_id, power, rng)
	if armor != null:
		result.append(armor)
	if _randf(rng) < 0.35:
		var exotic := GearDB.exotic_for(profile.class_id, rng)
		if exotic != null:
			result.append(exotic)
	return result


static func roll_chest(profile: PlayerProfile, power: int, rng: RandomNumberGenerator = null) -> ItemInstance:
	var target := clampi(power + _randi(rng, 0, 3), 1, 60)
	if _randf(rng) < 0.5:
		return GearDB.random_weapon(profile.class_id, "primary", target, rng)
	return GearDB.random_armor(profile.class_id, target, rng)
