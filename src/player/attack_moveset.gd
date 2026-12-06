class_name AttackMoveset
extends RefCounted

## Every weapon family gets its own three-hit light chain and a heavy finisher.
## A move is an authored pose plus a hit shape and timing; weapons inside one family
## share the motion, while their own reach, arc, damage and speed still scale it.
##
## Keys: name, kind, windup/active/recovery (seconds at the reference cadence),
## damage/poise/reach/arc multipliers, step distance, pivot rotation at windup and
## strike ("from"/"to"), and body [twist, lean] in radians.

const KINDS := ["slash", "thrust", "overhead", "spin", "slam"]

const CHAINS := {
	"staff": {
		"light": [
			{"name": "Cinder Sweep", "kind": "slash", "windup": 0.32, "active": 0.10, "recovery": 0.22, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.45, "from": [-1.2, 0.5, -0.2], "to": [0.8, -0.2, 0.6], "body": [0.25, 0.08]},
			{"name": "Reverse Arc", "kind": "slash", "windup": 0.24, "active": 0.09, "recovery": 0.18, "damage": 0.95, "poise": 0.95, "reach": 1.0, "arc": 1.0, "step": 0.40, "from": [0.9, 0.3, 0.5], "to": [-0.9, -0.1, -0.3], "body": [-0.25, 0.06]},
			{"name": "Spiral Fall", "kind": "spin", "windup": 0.36, "active": 0.14, "recovery": 0.30, "damage": 1.30, "poise": 1.30, "reach": 1.05, "arc": 1.0, "step": 0.50, "from": [-1.3, 0.9, -0.4], "to": [1.2, 0.4, 0.7], "body": [0.40, 0.12]},
		],
		"heavy": {"name": "Cinderfall", "kind": "slam", "windup": 0.55, "active": 0.16, "recovery": 0.40, "damage": 1.60, "poise": 1.60, "reach": 1.05, "arc": 0.9, "step": 0.50, "from": [-1.4, 1.3, -0.3], "to": [0.3, -0.4, 0.9], "body": [0.0, 0.20]},
	},
	"scepter": {
		"light": [
			{"name": "Glass Flick", "kind": "slash", "windup": 0.15, "active": 0.07, "recovery": 0.12, "damage": 0.80, "poise": 0.80, "reach": 1.0, "arc": 0.9, "step": 0.15, "from": [-0.8, 0.4, -0.1], "to": [0.7, -0.1, 0.4], "body": [0.15, 0.04]},
			{"name": "Reverse Flick", "kind": "slash", "windup": 0.14, "active": 0.07, "recovery": 0.12, "damage": 0.85, "poise": 0.85, "reach": 1.0, "arc": 0.9, "step": 0.15, "from": [0.7, 0.3, 0.3], "to": [-0.7, -0.1, -0.2], "body": [-0.15, 0.04]},
			{"name": "Needle Thrust", "kind": "thrust", "windup": 0.20, "active": 0.09, "recovery": 0.16, "damage": 1.15, "poise": 0.90, "reach": 1.1, "arc": 1.0, "step": 0.25, "from": [-0.6, 0.6, -0.2], "to": [0.1, 0.1, -0.7], "body": [0.10, 0.10]},
		],
		"heavy": {"name": "Glass Lance", "kind": "thrust", "windup": 0.32, "active": 0.12, "recovery": 0.26, "damage": 1.50, "poise": 1.10, "reach": 1.25, "arc": 1.0, "step": 0.30, "from": [-0.9, 0.8, -0.2], "to": [0.1, 0.0, -0.9], "body": [0.15, 0.12]},
	},
	"chakram": {
		"light": [
			{"name": "Rim Cut", "kind": "slash", "windup": 0.26, "active": 0.09, "recovery": 0.18, "damage": 0.95, "poise": 0.95, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [-1.0, 0.4, -0.2], "to": [0.9, -0.2, 0.5], "body": [0.30, 0.06]},
			{"name": "Return Arc", "kind": "slash", "windup": 0.22, "active": 0.09, "recovery": 0.18, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [0.9, 0.4, 0.4], "to": [-0.9, -0.1, -0.2], "body": [-0.30, 0.06]},
			{"name": "Full Circle", "kind": "spin", "windup": 0.30, "active": 0.14, "recovery": 0.26, "damage": 1.25, "poise": 1.20, "reach": 1.05, "arc": 1.0, "step": 0.40, "from": [-1.1, 0.7, -0.3], "to": [1.1, 0.3, 0.6], "body": [0.50, 0.10]},
		],
		"heavy": {"name": "Horizon", "kind": "spin", "windup": 0.42, "active": 0.18, "recovery": 0.32, "damage": 1.55, "poise": 1.40, "reach": 1.10, "arc": 1.0, "step": 0.45, "from": [-1.2, 0.8, -0.4], "to": [1.2, 0.4, 0.7], "body": [0.60, 0.12]},
	},
	"focus": {
		"light": [
			{"name": "Focus Bash", "kind": "overhead", "windup": 0.30, "active": 0.10, "recovery": 0.20, "damage": 1.0, "poise": 1.10, "reach": 0.95, "arc": 1.0, "step": 0.25, "from": [-1.2, 0.8, -0.1], "to": [0.4, -0.3, 0.6], "body": [0.0, 0.10]},
			{"name": "Focus Sweep", "kind": "slash", "windup": 0.24, "active": 0.09, "recovery": 0.18, "damage": 0.90, "poise": 0.95, "reach": 1.0, "arc": 1.0, "step": 0.30, "from": [-0.9, 0.4, -0.2], "to": [0.9, -0.1, 0.5], "body": [0.25, 0.06]},
			{"name": "Focus Lance", "kind": "thrust", "windup": 0.26, "active": 0.10, "recovery": 0.20, "damage": 1.20, "poise": 0.90, "reach": 1.15, "arc": 1.0, "step": 0.30, "from": [-0.7, 0.6, -0.2], "to": [0.1, 0.1, -0.8], "body": [0.10, 0.10]},
		],
		"heavy": {"name": "Focus Break", "kind": "slam", "windup": 0.45, "active": 0.15, "recovery": 0.34, "damage": 1.50, "poise": 1.50, "reach": 1.0, "arc": 0.9, "step": 0.40, "from": [-1.3, 1.1, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.20]},
	},
	"glaive": {
		"light": [
			{"name": "Long Arc", "kind": "slash", "windup": 0.34, "active": 0.10, "recovery": 0.24, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.40, "from": [-1.1, 0.5, -0.2], "to": [1.0, -0.2, 0.5], "body": [0.30, 0.08]},
			{"name": "Reverse Reach", "kind": "slash", "windup": 0.28, "active": 0.09, "recovery": 0.20, "damage": 0.95, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [1.0, 0.4, 0.4], "to": [-1.0, -0.1, -0.2], "body": [-0.30, 0.06]},
			{"name": "Impaler", "kind": "thrust", "windup": 0.30, "active": 0.10, "recovery": 0.22, "damage": 1.20, "poise": 1.0, "reach": 1.15, "arc": 1.0, "step": 0.35, "from": [-0.8, 0.7, -0.2], "to": [0.1, 0.1, -0.9], "body": [0.15, 0.12]},
		],
		"heavy": {"name": "Crescent Throw", "kind": "spin", "windup": 0.48, "active": 0.16, "recovery": 0.38, "damage": 1.60, "poise": 1.30, "reach": 1.10, "arc": 1.0, "step": 0.40, "from": [-1.2, 0.8, -0.3], "to": [1.2, 0.4, 0.6], "body": [0.50, 0.10]},
	},
	"greatsword": {
		"light": [
			{"name": "Diagonal Cleave", "kind": "slash", "windup": 0.46, "active": 0.12, "recovery": 0.30, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.55, "from": [-1.3, 1.0, -0.2], "to": [1.0, -0.4, 0.7], "body": [0.35, 0.12]},
			{"name": "Rising Steel", "kind": "slash", "windup": 0.36, "active": 0.11, "recovery": 0.24, "damage": 0.95, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.45, "from": [0.9, 0.7, 0.5], "to": [-0.8, -0.5, -0.3], "body": [-0.35, 0.10]},
			{"name": "Gravefall", "kind": "overhead", "windup": 0.55, "active": 0.14, "recovery": 0.36, "damage": 1.35, "poise": 1.40, "reach": 1.0, "arc": 0.9, "step": 0.40, "from": [-1.4, 1.4, -0.2], "to": [0.2, -0.5, 0.8], "body": [0.0, 0.25]},
		],
		"heavy": {"name": "Charged Overhead", "kind": "slam", "windup": 0.72, "active": 0.18, "recovery": 0.45, "damage": 1.75, "poise": 1.70, "reach": 1.05, "arc": 0.85, "step": 0.50, "from": [-1.5, 1.6, -0.2], "to": [0.2, -0.6, 1.0], "body": [0.0, 0.30]},
	},
	"maul": {
		"light": [
			{"name": "High Smash", "kind": "overhead", "windup": 0.50, "active": 0.12, "recovery": 0.30, "damage": 1.05, "poise": 1.20, "reach": 1.0, "arc": 0.95, "step": 0.35, "from": [-1.4, 1.3, -0.2], "to": [0.3, -0.5, 0.9], "body": [0.0, 0.22]},
			{"name": "Rib Breaker", "kind": "slash", "windup": 0.38, "active": 0.11, "recovery": 0.26, "damage": 1.0, "poise": 1.10, "reach": 1.0, "arc": 1.0, "step": 0.45, "from": [-1.1, 0.6, -0.2], "to": [1.0, -0.2, 0.6], "body": [0.35, 0.12]},
			{"name": "Crater", "kind": "slam", "windup": 0.58, "active": 0.15, "recovery": 0.40, "damage": 1.40, "poise": 1.50, "reach": 1.05, "arc": 1.0, "step": 0.45, "from": [-1.4, 1.5, -0.2], "to": [0.2, -0.6, 0.9], "body": [0.0, 0.30]},
		],
		"heavy": {"name": "Earthbreaker", "kind": "slam", "windup": 0.80, "active": 0.20, "recovery": 0.50, "damage": 1.80, "poise": 1.80, "reach": 1.10, "arc": 0.9, "step": 0.55, "from": [-1.6, 1.7, -0.2], "to": [0.2, -0.6, 1.0], "body": [0.0, 0.35]},
	},
	"mace": {
		"light": [
			{"name": "Side Swing", "kind": "slash", "windup": 0.32, "active": 0.10, "recovery": 0.22, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.40, "from": [-1.0, 0.5, -0.2], "to": [0.9, -0.2, 0.5], "body": [0.30, 0.08]},
			{"name": "Backhand Ring", "kind": "slash", "windup": 0.26, "active": 0.09, "recovery": 0.20, "damage": 0.95, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [0.9, 0.4, 0.4], "to": [-0.9, -0.1, -0.2], "body": [-0.30, 0.06]},
			{"name": "Crown Knock", "kind": "overhead", "windup": 0.42, "active": 0.12, "recovery": 0.28, "damage": 1.30, "poise": 1.30, "reach": 0.95, "arc": 0.9, "step": 0.35, "from": [-1.3, 1.2, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.20]},
		],
		"heavy": {"name": "Skull Bell", "kind": "slam", "windup": 0.62, "active": 0.17, "recovery": 0.42, "damage": 1.65, "poise": 1.60, "reach": 1.05, "arc": 0.9, "step": 0.45, "from": [-1.5, 1.5, -0.2], "to": [0.2, -0.5, 0.9], "body": [0.0, 0.28]},
	},
	"trident": {
		"light": [
			{"name": "Tide Thrust", "kind": "thrust", "windup": 0.32, "active": 0.10, "recovery": 0.22, "damage": 1.0, "poise": 1.0, "reach": 1.10, "arc": 1.0, "step": 0.35, "from": [-0.9, 0.7, -0.2], "to": [0.1, 0.1, -0.8], "body": [0.10, 0.10]},
			{"name": "Sea Fang", "kind": "thrust", "windup": 0.28, "active": 0.09, "recovery": 0.20, "damage": 1.0, "poise": 1.0, "reach": 1.15, "arc": 1.0, "step": 0.35, "from": [-0.8, 0.6, -0.2], "to": [0.1, 0.1, -0.9], "body": [0.10, 0.10]},
			{"name": "Undertow Sweep", "kind": "slash", "windup": 0.40, "active": 0.12, "recovery": 0.28, "damage": 1.30, "poise": 1.20, "reach": 1.0, "arc": 1.15, "step": 0.40, "from": [-1.1, 0.6, -0.2], "to": [1.0, -0.2, 0.6], "body": [0.35, 0.10]},
		],
		"heavy": {"name": "Impale", "kind": "thrust", "windup": 0.55, "active": 0.14, "recovery": 0.34, "damage": 1.65, "poise": 1.30, "reach": 1.30, "arc": 1.0, "step": 0.50, "from": [-1.0, 0.9, -0.2], "to": [0.1, 0.0, -1.0], "body": [0.15, 0.15]},
	},
	"shield": {
		"light": [
			{"name": "Shield Bash", "kind": "slam", "windup": 0.36, "active": 0.12, "recovery": 0.26, "damage": 1.0, "poise": 1.20, "reach": 0.85, "arc": 1.0, "step": 0.40, "from": [-1.2, 0.8, -0.2], "to": [0.3, -0.3, 0.7], "body": [0.0, 0.20]},
			{"name": "Rim Hook", "kind": "slash", "windup": 0.30, "active": 0.10, "recovery": 0.22, "damage": 0.95, "poise": 1.10, "reach": 1.0, "arc": 1.0, "step": 0.30, "from": [-0.9, 0.5, -0.2], "to": [0.9, -0.1, 0.5], "body": [0.30, 0.06]},
			{"name": "Door Slam", "kind": "slam", "windup": 0.46, "active": 0.13, "recovery": 0.32, "damage": 1.25, "poise": 1.40, "reach": 0.90, "arc": 1.0, "step": 0.45, "from": [-1.3, 1.1, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.25]},
		],
		"heavy": {"name": "Bulwark Crash", "kind": "slam", "windup": 0.62, "active": 0.17, "recovery": 0.42, "damage": 1.60, "poise": 1.70, "reach": 0.95, "arc": 1.0, "step": 0.50, "from": [-1.4, 1.3, -0.2], "to": [0.3, -0.5, 0.9], "body": [0.0, 0.32]},
	},
	"axe": {
		"light": [
			{"name": "Wood Chop", "kind": "overhead", "windup": 0.40, "active": 0.12, "recovery": 0.26, "damage": 1.10, "poise": 1.10, "reach": 0.95, "arc": 1.0, "step": 0.35, "from": [-1.3, 1.1, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.20]},
			{"name": "Rising Bite", "kind": "slash", "windup": 0.32, "active": 0.10, "recovery": 0.22, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [0.9, 0.5, 0.4], "to": [-0.8, -0.2, -0.2], "body": [-0.30, 0.08]},
			{"name": "Splitter", "kind": "overhead", "windup": 0.48, "active": 0.13, "recovery": 0.32, "damage": 1.30, "poise": 1.30, "reach": 1.0, "arc": 0.9, "step": 0.40, "from": [-1.3, 1.3, -0.2], "to": [0.3, -0.5, 0.9], "body": [0.0, 0.26]},
		],
		"heavy": {"name": "Executioner", "kind": "slam", "windup": 0.66, "active": 0.18, "recovery": 0.44, "damage": 1.70, "poise": 1.60, "reach": 1.05, "arc": 0.9, "step": 0.50, "from": [-1.5, 1.5, -0.2], "to": [0.2, -0.6, 1.0], "body": [0.0, 0.34]},
	},
	"daggers": {
		"light": [
			{"name": "Flicker Cut", "kind": "slash", "windup": 0.12, "active": 0.06, "recovery": 0.09, "damage": 0.85, "poise": 0.70, "reach": 1.0, "arc": 1.0, "step": 0.20, "from": [-0.7, 0.3, -0.1], "to": [0.6, -0.1, 0.3], "body": [0.15, 0.03]},
			{"name": "Backhand Fang", "kind": "slash", "windup": 0.11, "active": 0.06, "recovery": 0.09, "damage": 0.90, "poise": 0.70, "reach": 1.0, "arc": 1.0, "step": 0.20, "from": [0.6, 0.3, 0.3], "to": [-0.6, -0.1, -0.2], "body": [-0.15, 0.03]},
			{"name": "Double Puncture", "kind": "thrust", "windup": 0.16, "active": 0.09, "recovery": 0.12, "damage": 1.20, "poise": 0.90, "reach": 1.05, "arc": 1.0, "step": 0.25, "from": [-0.6, 0.5, -0.2], "to": [0.1, 0.1, -0.7], "body": [0.10, 0.10]},
		],
		"heavy": {"name": "Lunge Puncture", "kind": "thrust", "windup": 0.28, "active": 0.12, "recovery": 0.20, "damage": 1.50, "poise": 1.0, "reach": 1.20, "arc": 1.0, "step": 0.35, "from": [-0.8, 0.7, -0.2], "to": [0.1, 0.1, -0.9], "body": [0.15, 0.12]},
	},
	"katana": {
		"light": [
			{"name": "Draw Cut", "kind": "slash", "windup": 0.28, "active": 0.10, "recovery": 0.18, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [-1.0, 0.4, -0.2], "to": [1.0, -0.2, 0.5], "body": [0.35, 0.08]},
			{"name": "Rising Moon", "kind": "slash", "windup": 0.24, "active": 0.09, "recovery": 0.18, "damage": 0.95, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.30, "from": [0.9, 0.6, 0.4], "to": [-0.8, -0.3, -0.2], "body": [-0.30, 0.08]},
			{"name": "Falling Petal", "kind": "overhead", "windup": 0.38, "active": 0.11, "recovery": 0.26, "damage": 1.25, "poise": 1.20, "reach": 1.0, "arc": 0.9, "step": 0.35, "from": [-1.2, 1.1, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.20]},
		],
		"heavy": {"name": "Sever", "kind": "slash", "windup": 0.50, "active": 0.14, "recovery": 0.34, "damage": 1.60, "poise": 1.40, "reach": 1.05, "arc": 1.0, "step": 0.45, "from": [-1.3, 0.9, -0.3], "to": [1.1, -0.3, 0.7], "body": [0.45, 0.15]},
	},
	"spear": {
		"light": [
			{"name": "Probe", "kind": "thrust", "windup": 0.26, "active": 0.09, "recovery": 0.18, "damage": 1.0, "poise": 1.0, "reach": 1.15, "arc": 1.0, "step": 0.25, "from": [-0.7, 0.6, -0.2], "to": [0.1, 0.1, -0.8], "body": [0.10, 0.08]},
			{"name": "Skewer", "kind": "thrust", "windup": 0.22, "active": 0.09, "recovery": 0.18, "damage": 1.0, "poise": 1.0, "reach": 1.20, "arc": 1.0, "step": 0.30, "from": [-0.7, 0.5, -0.2], "to": [0.1, 0.1, -0.9], "body": [0.10, 0.10]},
			{"name": "Sweeping Point", "kind": "slash", "windup": 0.32, "active": 0.10, "recovery": 0.22, "damage": 1.15, "poise": 1.10, "reach": 1.05, "arc": 1.1, "step": 0.35, "from": [-1.0, 0.5, -0.2], "to": [0.9, -0.2, 0.5], "body": [0.30, 0.08]},
		],
		"heavy": {"name": "Impale", "kind": "thrust", "windup": 0.46, "active": 0.13, "recovery": 0.30, "damage": 1.60, "poise": 1.20, "reach": 1.35, "arc": 1.0, "step": 0.45, "from": [-0.9, 0.8, -0.2], "to": [0.1, 0.1, -1.0], "body": [0.12, 0.12]},
	},
	"knives": {
		"light": [
			{"name": "Quick Cut", "kind": "slash", "windup": 0.16, "active": 0.07, "recovery": 0.11, "damage": 0.80, "poise": 0.70, "reach": 1.0, "arc": 1.0, "step": 0.20, "from": [-0.7, 0.3, -0.1], "to": [0.6, -0.1, 0.3], "body": [0.15, 0.03]},
			{"name": "Backhand Edge", "kind": "slash", "windup": 0.15, "active": 0.07, "recovery": 0.11, "damage": 0.85, "poise": 0.70, "reach": 1.0, "arc": 1.0, "step": 0.20, "from": [0.6, 0.3, 0.3], "to": [-0.6, -0.1, -0.2], "body": [-0.15, 0.03]},
			{"name": "Needle Point", "kind": "thrust", "windup": 0.20, "active": 0.08, "recovery": 0.14, "damage": 1.15, "poise": 0.80, "reach": 1.10, "arc": 1.0, "step": 0.25, "from": [-0.6, 0.5, -0.2], "to": [0.1, 0.1, -0.7], "body": [0.10, 0.08]},
		],
		"heavy": {"name": "Fan Puncture", "kind": "thrust", "windup": 0.34, "active": 0.12, "recovery": 0.24, "damage": 1.50, "poise": 1.0, "reach": 1.20, "arc": 1.0, "step": 0.30, "from": [-0.8, 0.7, -0.2], "to": [0.1, 0.1, -0.8], "body": [0.12, 0.10]},
	},
	"bow": {
		"light": [
			{"name": "Bow Bash", "kind": "overhead", "windup": 0.34, "active": 0.10, "recovery": 0.24, "damage": 1.0, "poise": 1.10, "reach": 0.90, "arc": 1.0, "step": 0.30, "from": [-1.2, 0.9, -0.1], "to": [0.3, -0.3, 0.6], "body": [0.0, 0.15]},
			{"name": "Bow Sweep", "kind": "slash", "windup": 0.28, "active": 0.09, "recovery": 0.20, "damage": 0.90, "poise": 0.95, "reach": 1.0, "arc": 1.0, "step": 0.30, "from": [-0.9, 0.4, -0.2], "to": [0.9, -0.1, 0.5], "body": [0.25, 0.06]},
			{"name": "Puncture", "kind": "thrust", "windup": 0.26, "active": 0.09, "recovery": 0.18, "damage": 1.10, "poise": 0.90, "reach": 1.10, "arc": 1.0, "step": 0.30, "from": [-0.7, 0.6, -0.2], "to": [0.1, 0.1, -0.8], "body": [0.10, 0.10]},
		],
		"heavy": {"name": "Breaker", "kind": "slam", "windup": 0.46, "active": 0.14, "recovery": 0.34, "damage": 1.50, "poise": 1.40, "reach": 1.0, "arc": 0.9, "step": 0.40, "from": [-1.3, 1.2, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.20]},
	},
	"default": {
		"light": [
			{"name": "Cleave", "kind": "slash", "windup": 0.34, "active": 0.10, "recovery": 0.22, "damage": 1.0, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [-1.1, 0.5, -0.2], "to": [0.9, -0.2, 0.5], "body": [0.30, 0.08]},
			{"name": "Reverse", "kind": "slash", "windup": 0.28, "active": 0.09, "recovery": 0.20, "damage": 0.95, "poise": 1.0, "reach": 1.0, "arc": 1.0, "step": 0.35, "from": [0.9, 0.4, 0.4], "to": [-0.9, -0.1, -0.2], "body": [-0.30, 0.06]},
			{"name": "Overhead", "kind": "overhead", "windup": 0.42, "active": 0.12, "recovery": 0.28, "damage": 1.25, "poise": 1.20, "reach": 0.95, "arc": 0.9, "step": 0.35, "from": [-1.3, 1.2, -0.2], "to": [0.3, -0.4, 0.8], "body": [0.0, 0.20]},
		],
		"heavy": {"name": "Slam", "kind": "slam", "windup": 0.60, "active": 0.16, "recovery": 0.40, "damage": 1.60, "poise": 1.50, "reach": 1.0, "arc": 0.9, "step": 0.45, "from": [-1.4, 1.4, -0.2], "to": [0.2, -0.5, 0.9], "body": [0.0, 0.30]},
	},
}


static func chain_for(family: String) -> Dictionary:
	return CHAINS.get(family, CHAINS["default"])


static func light_chain(family: String) -> Array:
	return chain_for(family)["light"]


static func heavy_for(family: String) -> Dictionary:
	return chain_for(family)["heavy"]


static func has_family(family: String) -> bool:
	return CHAINS.has(family)
