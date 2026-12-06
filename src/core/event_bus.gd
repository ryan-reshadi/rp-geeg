extends Node

## Single global signal hub. Owners emit, UI and audio listen. Keeps player, enemies,
## abilities and interface from holding references to each other.

signal damage_number(world_position: Vector3, amount: float, element: int, crit: bool)
signal hit_landed(world_position: Vector3, heavy: bool)
signal hit_stop_requested(duration: float, scale: float)
signal camera_shake(strength: float)

signal player_health_changed(current: float, maximum: float, shield: float, shield_element: int)
signal player_stats_changed
signal player_died
signal player_respawned
signal player_leveled(level: int)
signal xp_gained(amount: int)

signal ability_used(ability_id: String, cooldown: float)
signal cooldown_changed(ability_id: String, remaining: float, total: float)
signal super_gained(amount: float)
signal super_activated(super_id: String, duration: float)
signal super_ended(super_id: String)

signal enemy_died(enemy: Node, xp: int)
signal status_changed(target: Node, element: int, stacks: float)
signal keyword_triggered(target: Node, keyword: String, world_position: Vector3)

signal boss_spawned(boss: Node, display_name: String)
signal boss_health_changed(current: float, maximum: float, phase: int)
signal boss_defeated

signal objective_changed(text: String)
signal mission_started(mission_id: String)
signal mission_completed(mission_id: String)
signal mission_failed(mission_id: String)
signal loot_dropped(item)
signal notify(text: String)

signal screen_requested(screen: String)
signal dialogue_requested(conversation_id: String)
signal ui_state_changed(open: bool)

signal tutorial_changed(step: String)
signal player_damage_dealt(amount: float)
