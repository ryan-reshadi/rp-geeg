class_name ClassDef
extends Resource

## A class: fixed identity, fixed class ability, fixed movement profile.

@export var id := ""
@export var display_name := ""
@export var role := ""
@export var tagline := ""
@export var class_ability_id := ""
@export var class_ability_name := ""
@export var class_ability_desc := ""
@export var class_ability_cooldown := 24.0
@export var base_health := 190.0
@export var base_speed := 6.4
@export var jump_count := 2
@export var favored_stat := "recovery"
@export var accent := Color.WHITE
@export var weapon_families: Array[String] = []
@export var super_style := ""
