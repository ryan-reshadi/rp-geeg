class_name DialogueDB

## Hub conversations as data: speaker, presentation, lines and one optional action.
## Actions are interpreted by DialogueScreen so adding an NPC is a table edit.

const CONVERSATIONS := {
	"mage_trainer": {
		"speaker": "Sable",
		"role": "Riftwarden · Mage trainer",
		"accent": "#c9a0ff",
		"lines": [
			"Rift is yours before you choose an element, and it stays yours after. Everything else is the element's argument.",
			"Fire leaves a debt that comes due. Lightning closes circuits. Ice decides who is allowed to move.",
			"Stand in the hall and cast a super. You will learn more in six seconds than in six lectures.",
		],
		"action_kind": "class",
		"action_value": "mage",
		"action_label": "Train as a Mage",
		"barks": ["Rift first. Questions later.", "The field heals you. Standing outside it does not."],
	},
	"tank_trainer": {
		"speaker": "Brann",
		"role": "Bulwark · Tank trainer",
		"accent": "#ffd479",
		"lines": [
			"Bastion is a wall you carry. Raise it where the corridor is narrow and let them come to you.",
			"Space is the only currency that matters. Spend it slowly and the fight is already yours.",
			"The training range is east of the hearth. Break a dummy and read the tally.",
		],
		"action_kind": "class",
		"action_value": "tank",
		"action_label": "Train as a Tank",
		"barks": ["Hold the line. Then hold it again.", "A barrier in the open is a suggestion. In a doorway it is law."],
	},
	"rogue_trainer": {
		"speaker": "Vess",
		"role": "Duelist · Rogue trainer",
		"accent": "#8fe3ff",
		"lines": [
			"Shift is a question asked with your feet. The answer is usually behind them.",
			"Three jumps, a wall-kick, and the fastest walk in the Bastion. Use all of it or none of it.",
			"If you are still standing where you started, you did it wrong.",
		],
		"action_kind": "class",
		"action_value": "rogue",
		"action_label": "Train as a Rogue",
		"barks": ["Blink. Then blink again.", "Stealth is not hiding. It is choosing when to be seen."],
	},
	"vault_keeper": {
		"speaker": "Orin",
		"role": "Keeper of the Vault",
		"accent": "#9fe0c0",
		"lines": [
			"Everything you have carried in is catalogued here. The vault remembers what you have held, even after you sell it.",
			"Own a weapon once and its look is yours forever. Wear it over any weapon of the same hand.",
			"Collections are not a score. They are a wardrobe with a very aggressive acquisitions policy.",
		],
		"action_kind": "screen",
		"action_value": "vault",
		"action_label": "Open the Vault",
		"barks": ["The vault is open. Mind the shelves.", "A weapon is a memory you can swing."],
	},
	"quest_giver": {
		"speaker": "Mara",
		"role": "Keeper of the First Light",
		"accent": "#ffb070",
		"lines": [
			"You are new, so the board will not open for you yet. That is not a punishment; it is a checklist.",
			"Walk, strike, use an ability, cast a super, then deploy. Do that and the Bastion knows you can be sent outside.",
			"Come back when the checklist is done. There is a purse of Ember Shards in it for you.",
		],
		"action_kind": "quest",
		"action_label": "Claim First Light",
		"barks": ["The board opens when you are ready, not before.", "Five small things. Then the Vault."],
	},
	"tidewarden": {
		"speaker": "Yara",
		"role": "Tidewarden of Glassfall",
		"accent": "#6fd6c6",
		"lines": [
			"The Bastion sends its regards and its problems. Glassfall takes both, but it charges for the second.",
			"The Stormbound are not a nation. They are weather with opinions, and the tide brings them back every time.",
			"Earn standing with us and the broker opens the good shelf. Marks first, trust second, trident last.",
		],
		"action_kind": "screen",
		"action_value": "tide_vendor",
		"action_label": "Open the Tide Broker",
		"barks": ["The tide always comes back.", "Marks buy steel. Standing buys the shelf behind it."],
	},
	"wayfinder": {
		"speaker": "Iona",
		"role": "Wayfinder",
		"accent": "#7fd0ff",
		"lines": [
			"The Bastion sits on one road and the Cinder Vault at the end of it. The map is mostly a formality.",
			"Formalities keep people from walking into the dark by accident. Open it when you want the shape of the place.",
			"When the board opens, the map will send you straight to the Vault gate.",
		],
		"action_kind": "screen",
		"action_value": "map",
		"action_label": "Open the Bastion Map",
		"barks": ["One road out. One road back.", "The map is honest. The Vault is not."],
	},
}


static func get_conversation(conversation_id: String) -> Dictionary:
	return CONVERSATIONS.get(conversation_id, {})


static func has_conversation(conversation_id: String) -> bool:
	return CONVERSATIONS.has(conversation_id)


static func bark(conversation_id: String, index: int) -> String:
	var conversation := get_conversation(conversation_id)
	var barks: Array = conversation.get("barks", [])
	if barks.is_empty():
		return ""
	return str(barks[index % barks.size()])
