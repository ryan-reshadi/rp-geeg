class_name WeaponDef
extends Resource

## Melee-first weapon families. `reach` is the displayed range stat; `arc` is how wide
## the swing sweeps. Secondaries are short-range thrown/blast options.

@export var id := ""
@export var display_name := ""
@export var family := ""
@export var class_id := ""
@export var slot := "primary"
@export var flavor := ""
@export var damage := 20.0
@export var reach := 2.5
@export var arc := 90.0
@export var attacks_per_second := 1.5
@export var poise := 20.0
@export var crit_mult := 1.6
@export var guard := 0.0
@export var weight := 3.0
@export var element := Elements.NONE
@export var perk_id := ""
@export var model_kind := "blade"
## Basic weapons are the one tool a fresh character owns; they stay out of loot rolls.
@export var basic := false


func range_band() -> String:
	if reach >= 3.2:
		return "Long"
	if reach >= 2.4:
		return "Mid"
	return "Short"
