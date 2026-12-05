class_name AspectDef
extends Resource

## A passive slot choice. `modifiers` is a flat dictionary of effect keys summed by
## PlayerEffects, so new aspects are data-only.

@export var id := ""
@export var display_name := ""
@export var description := ""
@export var modifiers := {}
