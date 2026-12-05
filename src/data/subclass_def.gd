class_name SubclassDef
extends Resource

## A subclass is one class + one element. It revamps the super, charged melee, grenade,
## aspects and fragments; the class ability is inherited untouched from the class.

@export var id := ""
@export var class_id := ""
@export var element := Elements.NONE
@export var display_name := ""
@export var title := ""
@export var description := ""
@export var super_id := ""
@export var super_name := ""
@export var super_desc := ""
@export var super_duration := 6.0
@export var super_style := "roaming"
@export var melee_name := ""
@export var melee_desc := ""
@export var melee_damage := 60.0
@export var melee_cooldown := 12.0
@export var melee_buildup := 60.0
@export var grenade_name := ""
@export var grenade_desc := ""
@export var grenade_damage := 70.0
@export var grenade_cooldown := 22.0
@export var grenade_radius := 3.4
@export var aspects: Array[AspectDef] = []
@export var stat_bonus := {}


func aspect_by_id(aspect_id: String) -> AspectDef:
	for aspect in aspects:
		if aspect.id == aspect_id:
			return aspect
	return null


func color() -> Color:
	return Elements.color_of(element)
