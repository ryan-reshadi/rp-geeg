# Elemental Melee RPG — design

Date: 2026-12-05
Engine: Godot 4.7.2 (Forward+, Jolt Physics, D3D12)
Working title: **RPGeeg**

## Intent

A fast, melee-first action RPG where the *class* fixes your combat identity and the *element* fixes how
that identity fights. Built on Destiny 2's class/subclass skeleton — one class ability that never
changes, and subclasses that revamp the super, charged melee, passives and build modifiers — but with
swords, dashes and boss fights instead of guns.

## Goals

- Three classes with genuinely different movement and one fixed class ability each.
- Three elements (Fire / Lightning / Ice) per class, 9 subclasses, each with its own super, charged
  melee, 2-of-3 aspects, 2-of-3 fragments and a shared elemental keyword.
- Melee combat with reach, arcs, combos, poise, i-frame dodges, hit-stop and impact feedback.
- First- and third-person cameras over the same character.
- Persistent progression: levels, power level, gear rolls, infusion, exotics that key off class and
  subclass status effects.
- One playable mission with three encounters and a two-phase boss, plus a hub.
- Every system data-driven enough that new subclasses, weapons, enemies and missions are table edits.

## Non-goals

Multiplayer or networking, monetisation, console certification, localisation, cinematic story,
exported/packaged builds (no export templates installed), Blender-authored meshes.

## Approaches considered

1. **Destiny-2-shaped data model (chosen).** Class owns a fixed class ability; subclass owns super,
   charged melee, aspects and fragments as data resources over a shared keyword layer
   (Scorch→Ignite, Jolt→Chain, Freeze→Shatter). Adding a subclass is a table entry plus one super
   script.
2. **One class tree with element modifiers.** Cheaper, but subclasses become reskins and "revamp most
   of the kit" leaks into branching code everywhere.
3. **Bespoke scripts per subclass.** Maximum freedom, but 9 supers × aspects × fragments means dozens
   of unrelated scripts with no shared cooldown or keyword rules, and no way to tune without editing
   code.

Chosen: 1, with the 9 supers hand-scripted behind a single `SuperBase` contract so roaming and
immediate supers share lifecycle, cooldowns and HUD wiring.

## Systems

### Classes (fixed, element-independent)

| Class | Ability | Effect | Movement identity |
|---|---|---|---|
| Mage | **Rift** | Ground field that heals and empowers damage inside it | Blink dash, hover glide, 2 jumps |
| Tank | **Bastion** | Placed barrier that blocks bodies and projectiles | Shoulder charge, 1 jump, high fall tolerance |
| Rogue | **Shift** | Dash with i-frames and a brief true-stealth window | 3 jumps, wall-kick, fastest base speed |

### Elements and keywords

- **Fire — Scorch.** Buildup to 100 → *Ignite*: 4 m burst damage, scales with the applier's damage.
- **Lightning — Jolt.** Buildup to 100 → *Chain*: arcs to 2 nearby targets. Kills while jolted drop
  Ionic Traces that refund ability energy.
- **Ice — Freeze.** Buildup slows at 50, freezes at 100. Frozen targets take *Shatter* on the next
  hit: burst damage + slowing frost field. Ice also spawns physical cover (Glacier Tomb).
- **Counter matrix:** Ice → Fire → Lightning → Ice. Countering an elemental shield deals 2×,
  matching deals 0.35×, neutral 0.8×. Shields must be broken with the counter element.

### Subclasses

Each subclass sets: element, super, charged melee (damage, cooldown, keyword payload), grenade
variant, three aspects (pick 2) and three fragments (pick 2). Class ability is fixed and never
replaced, exactly as in Destiny 2.

### Supers

| Class | Fire | Lightning | Ice |
|---|---|---|---|
| Mage | **Cinder Crown** (roaming) hover + sweeping flame beam, heavy Scorch | **Arc Tempest** (roaming) storm aura, chained arcs, teleport dashes | **Frost Chorus** (immediate) mass freeze then shatter, frost floor |
| Tank | **Molten Colossus** (roaming) lava armour, 60% DR, slam fire waves | **Voltaic Bulwark** (roaming) lightning-conducting shield, slam arcs | **Glacier Tomb** (immediate) arena encasement, ice walls, shatterwave |
| Rogue | **Solar Waltz** (roaming) dash-blade dance, ignition afterimages | **Tempest Step** (roaming) arc-dash chain execution | **Shatterpoint** (immediate) mark, detonate all frozen, triple pulse |

### Gear

- Slots: primary, secondary, helmet, chest, arms, legs.
- Weapon stats: damage, reach (= range), arc degrees, attacks/sec, poise, crit multiplier,
  elemental affinity, weight, guard value.
- Armor stats: Health, Armor, Mobility, Recovery, Discipline, Strength, Intellect. Tiers of 10 drive
  max health, damage resist, move speed, regen delay, grenade/melee/super recharge.
- Rarity: Common, Rare, Epic, Legendary, Exotic. Power 1–60, infusion costs Ember Shards.
- 8 exotics with conditional perks keyed to class, subclass, keyword and health state.
- Loot: context rolls on enemy death, chests and mission completion, weighted by power level.

### Combat and movement

Sprint, dash with i-frames, slide, air control, double/triple jump, wall-kick, ledge mantle.
Melee is an anticipation → active → recovery state machine with a 3-hit light combo, a heavy,
dodge-cancel windows, per-swing hit tracking, poise/stagger, hit-stop, camera shake, damage numbers
and soft lock-on. Camera rig toggles 1P/3P with collision-aware spring arm, FOV kick and no head bob
in first person.

### Missions

Hub **Emberfall Bastion** (vendor, mission board, loadout access) and mission **Cinder Vault**:
three encounter arenas with waves and objectives, then a two-phase boss — *Vault Warden* — with
telegraphed attacks, an elemental shield, a stagger window and adds in phase two.

### Meta systems

XP and levels 1–50, power level from equipped gear, Ember Shards currency, hub vendor, consumables,
damage formula with crit/backstab/poise, elemental shields, five enemy archetypes with a spawn
director, save/load with schema versioning and migration, accessibility settings (FOV, shake,
damage numbers, sensitivity, invert Y, default camera).

## Implementation notes

- Data lives in typed `Resource` classes (`WeaponDef`, `ArmorDef`, `PerkDef`, `ClassDef`,
  `SubclassDef`, `AspectDef`, `FragmentDef`, `EnemyDef`, `MissionDef`) built by the `ContentDB` and
  `GearDB` autoloads from declaration tables. Tables are committed data, not scenes, so balance
  changes never touch code and cannot break `.tres` references.
- Scenes are built in code (`level_builder.gd`, `player.gd`, `enemy.gd`, UI builders). This keeps the
  vertical slice free of hand-authored `.tscn` reference churn while the design is still moving; the
  entry scene is a two-line `main.tscn`.
- Physics layers: 1 world, 2 player, 3 enemy, 4 projectile, 5 interactable.
- Input is registered programmatically in `GameInput` (keyboard, mouse and gamepad bindings), so the
  action list lives in one readable file.
- Everything is static-typed GDScript with signals routed through `EventBus`.

## Controls

| Action | Input |
|---|---|
| Move / look | WASD / mouse |
| Sprint / dash / slide | Shift / Ctrl / C |
| Light / heavy attack | LMB / RMB |
| Grenade / charged melee | G / Q |
| Class ability / super | F / R |
| Lock-on / toggle view | Tab or MMB / V |
| Interact | E |
| Inventory / subclass / mission board / pause | I / K / M / Esc |

## Verification

`tools/verify.sh` runs, per change: an editor parse/import sweep, a headless smoke run of the main
scene, and the headless `SceneTree` test suite that exits non-zero on failure. Godot binary:
`Godot_v4.7.2-stable_win64_console.exe` (portable, in Downloads; not on PATH).

## Assets

Procedural low-poly meshes (primitives + one shared toon shader), generated UI/key art, GPUParticles
and shader VFX. CC0 pack downloads were attempted first; hosts refused automated requests, so the
fallback in the plan (`procedural meshes + generated textures`) is what ships. Provenance and licences
are recorded in `docs/assets/ASSET_PROVENANCE.md`.

## Skills used

`brainstorming` for the design conversation, then `godot-gdscript`, `godot-nodes-scenes`,
`godot-3d-essentials`, `godot-physics`, `godot-animation`, `godot-resources`, `godot-signals-groups`,
`godot-ui-control`, `godot-shaders`, `godot-autoload-architecture`, `godot-scene-management`,
`godot-save-load-systems`, `godot-project-foundations`, `godot-verify`,
`godot-gdscript-headless-testing`, `godot-performance-optimization`, `game-feel` and
`create-game-assets`.

`find-skills` results (2026-12-05): the installed Godot set already comes from
`gamedev-skills/awesome-gamedev-agent-skills` (20K+ installs each), which is what the plan asked for.
Two additional reputable skills were identified — `wshobson/agents@godot-gdscript-patterns` (19.5K)
and `roble3/cc-blender-skill@blender-modeling` (5.8K) — but this CLI refuses global installation
("PromptScript does not support global skill installation"), so nothing was added rather than
polluting the repository with vendored skill folders. Blender skills are moot until Blender is
installed anyway.

## Open questions for later

- Second and third missions (mission data and arena scenes only, no new systems needed).
- Crafting and mod slots.
- Difficulty tiers and a New Game+ cycle.
