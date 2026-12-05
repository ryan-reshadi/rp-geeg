class_name DamageInfo
extends RefCounted

## Everything a hit needs to be resolved, reported and reacted to.
## `keyword` marks status-driven damage so it cannot re-trigger itself in a loop.

var amount := 0.0
var element := Elements.NONE
var poise := 0.0
var crit := false
var heavy := false
var backstab := false
var source: Node = null
var keyword := ""


static func make(
	amount_in: float,
	element_in: int = Elements.NONE,
	source_in: Node = null,
	keyword_in: String = ""
) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = amount_in
	info.element = element_in
	info.source = source_in
	info.keyword = keyword_in
	return info


func duplicate_info() -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = amount
	info.element = element
	info.poise = poise
	info.crit = crit
	info.heavy = heavy
	info.backstab = backstab
	info.source = source
	info.keyword = keyword
	return info
