class_name Loot
extends RefCounted

## Drop and reward rolls. Power comes from the player's equipped power level so gear
## stays in a band the player can use without a spreadsheet.


static func roll_enemy_drop(profile: PlayerProfile, enemy_def: EnemyDef, elite: bool = false) -> ItemInstance:
	if profile == null or enemy_def == null:
		return null
	var chance := 0.16
	if enemy_def.archetype == "elite":
		chance = 0.55
	elif elite:
		chance = 0.45
	if enemy_def.is_boss:
		chance = 1.0
	if randf() > chance:
		return null
	var power := clampi(roundi(profile.power_level()) + randi_range(-1, 2), 1, 60)
	if randf() < 0.45:
		return GearDB.random_weapon(profile.class_id, "primary" if randf() < 0.6 else "secondary", power)
	return GearDB.random_armor(profile.class_id, power)


static func roll_mission_reward(profile: PlayerProfile, mission: MissionDef) -> Array[ItemInstance]:
	var result: Array[ItemInstance] = []
	if mission == null:
		return result
	var power := clampi(roundi(profile.power_level()) + 2, 2, 60)
	var primary := GearDB.random_weapon(profile.class_id, "primary", power)
	if primary != null:
		primary.rarity = maxi(primary.rarity, 2)
		result.append(primary)
	result.append(GearDB.random_armor(profile.class_id, power))
	if randf() < 0.35:
		var exotic := GearDB.exotic_for(profile.class_id)
		if exotic != null:
			result.append(exotic)
	return result


static func roll_chest(profile: PlayerProfile, power: int) -> ItemInstance:
	var target := clampi(power + randi_range(0, 3), 1, 60)
	if randf() < 0.5:
		return GearDB.random_weapon(profile.class_id, "primary", target)
	return GearDB.random_armor(profile.class_id, target)
