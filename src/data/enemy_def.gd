class_name EnemyDef
extends Resource

@export var id := ""
@export var display_name := ""
@export var archetype := "grunt"
@export var health := 100.0
@export var shield := 0.0
@export var shield_element := Elements.NONE
@export var damage := 12.0
@export var element := Elements.NONE
@export var speed := 4.0
@export var attack_range := 2.2
@export var attack_cooldown := 1.6
@export var poise := 20.0
@export var xp := 20
@export var body_color := Color("#7a7288")
@export var accent_color := Color("#ff6a3d")
@export var body_scale := 1.0
@export var is_boss := false
@export var ranged := false
@export var projectile_speed := 14.0
## Adds a two-phase boss summons in phase two.
@export var summon_id := "husk"
