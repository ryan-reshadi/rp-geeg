class_name Elements
extends RefCounted

## Elements are plain ints so they serialize trivially in saves and item rolls.

const NONE := 0
const FIRE := 1
const LIGHTNING := 2
const ICE := 3

const NAMES := {
	NONE: "Neutral",
	FIRE: "Fire",
	LIGHTNING: "Lightning",
	ICE: "Ice",
}

const COLORS := {
	NONE: Color("#c9c4d6"),
	FIRE: Color("#ff6a3d"),
	LIGHTNING: Color("#7fd0ff"),
	ICE: Color("#a8e9ff"),
}

const DEEP_COLORS := {
	NONE: Color("#3a3548"),
	FIRE: Color("#5c1d0b"),
	LIGHTNING: Color("#1d3f5c"),
	ICE: Color("#1b4a5c"),
}

const ICON := {
	NONE: "·",
	FIRE: "F",
	LIGHTNING: "L",
	ICE: "I",
}

## Ice beats Fire, Fire beats Lightning, Lightning beats Ice.
const BEATS := {
	ICE: FIRE,
	FIRE: LIGHTNING,
	LIGHTNING: ICE,
}


static func name_of(element: int) -> String:
	return NAMES.get(element, "Neutral")


static func color_of(element: int) -> Color:
	return COLORS.get(element, Color.WHITE)


static func deep_color_of(element: int) -> Color:
	return DEEP_COLORS.get(element, Color("#2a2733"))


static func all() -> Array[int]:
	return [FIRE, LIGHTNING, ICE]


static func from_string(value: String) -> int:
	match value.to_lower():
		"fire":
			return FIRE
		"lightning", "arc":
			return LIGHTNING
		"ice", "frost":
			return ICE
		_:
			return NONE


static func to_string_key(element: int) -> String:
	return name_of(element).to_lower()


## Damage scaling when `attack` hits a shield of `shield_element`.
static func multiplier(attack: int, shield_element: int) -> float:
	if shield_element == NONE or attack == NONE:
		return 1.0
	if attack == shield_element:
		return 0.35
	if int(BEATS.get(attack, NONE)) == shield_element:
		return 2.0
	return 0.8


static func counter_for(element: int) -> int:
	## The element that breaks a shield of `element`.
	for candidate in BEATS.keys():
		if int(BEATS[candidate]) == element:
			return int(candidate)
	return NONE
