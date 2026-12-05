class_name PerkDef
extends Resource

## Perks are either always-on modifiers or trigger effects. `trigger` is one of
## always, on_kill, on_ignite, on_chain, on_freeze, on_shatter, low_health, on_super.

@export var id := ""
@export var display_name := ""
@export var description := ""
@export var trigger := "always"
@export var modifiers := {}
