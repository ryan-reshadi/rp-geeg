class_name ArmorDef
extends Resource

## One armor piece. Stats use the same seven keys as PlayerStats.

@export var id := ""
@export var display_name := ""
@export var slot := "chest"
@export var class_id := ""
@export var set_id := ""
@export var flavor := ""
@export var stats := {}
@export var perk_id := ""
@export var exotic := false
@export var accent := Color("#8c93a8")


func stat(name: String) -> float:
	return float(stats.get(name, 0))
