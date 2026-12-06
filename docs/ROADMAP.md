# Elemental Melee RPG — long-term content roadmap

Status: increment 1 (shipping spine), the weapons-and-gear progression layer (1b), the
Bastion services and onboarding pass (2) and the Glassfall destination (7) are built.
Everything after them is planning only: no further increment is approved until a detailed
plan for it is written and accepted.

This is the coarse map of what comes after the vertical slice. It exists so that any single
segment can be turned into a detailed, buildable plan later without re-deciding the shape of
the game. One increment = one detailed plan.

## Where the slice stands

- **Destinations:** Emberfall Bastion and the Stormbound outpost of Glassfall, connected by
  the map and a waystone.
- **Activities:** four missions — Cinder Vault, Breakwater Landing, The Sunken Choir and
  Storm's Eye — with two two-phase bosses (Vault Warden, the Hollow Tide) and twelve enemy
  archetypes (six Cinder, six Stormbound). Frozen activities require the previous clear.
- **Classes:** mage / tank / rogue, each with a fixed class ability (Rift / Bastion / Shift)
  and three element subclasses. Nine subclasses total, nine supers, aspects and fragments,
  charged melees, grenades.
- **Gear:** 22 weapons — 19 earned across class families plus one plain starting tool per
  class — whose reach, arc, attack speed, poise, weight and guard drive combat. Every
  family has its own three-hit light chain and heavy finisher with directional hit shapes
  (slash, thrust, overhead, spin, slam), step-in and input buffering. Class armor sets plus
  exotics whose defining perk is always attached; seven stats with a favoured tier per
  class driving cooldowns, movement, resistance and ability energy; rarity, power 1–60,
  seeded rolls, infusion, perks, and a loadout screen with compare/equip/infuse that works
  by keyboard, mouse and gamepad focus.
- **Hubs:** six Bastion NPCs with data-driven dialogue and proximity barks, a First Light
  checklist that gates deployment, a vault with collections and free owned-weapon
  transmog, a map surface, and a three-dummy training range with a live damage tally;
  Glassfall adds a mission board, Tidewarden Yara, a waystone and the Tide Broker.
- **Factions:** Glassfall standing (Stranded, Tidefriend, Stormsworn, Eye of the Storm) and
  Tideglass Marks, earned from Glassfall activities and spent at the destination vendor.
- **Systems:** local save with migration (schema 5), a title screen with name + class
  character creation, a one-basic-weapon start (legacy gear stashes migrate to it), vendors,
  mission boards, HUD, loadout, subclass screen, pause/settings, procedural art, a
  real-renderer capture harness and a headless verification gate.
- **Missing:** a packaged build (export templates are not installed on this machine), a
  third destination, appearance customisation, activity modifiers, 2- and 4-piece set bonuses, crafting/materials,
  targeted farming, questlines, alternate modes, element glyph coding, a VO/subtitle pass
  for barks, and any narrative beyond mission and hub text.

## How to use this document

1. Pick the next increment (usually in the order below).
2. Read its entry, then the files it names.
3. Settle the "a detailed plan must decide" questions — those are the real design work.
4. Write the detailed plan in the same shape as the approved build plan: what exists,
   approaches considered, design tables, verification, commit plan.
5. Build, verify against the gate plus render frames, commit by feature.

Rough sizes are relative, not calendar estimates: **S** ≈ a day or two, **M** ≈ a few days,
**L** ≈ one to two weeks, **XL** ≈ multi-week and should probably be split.

## Design invariants

These are settled and should not be reopened by individual increment plans.

- Melee-first combat, first- and third-person, fast movement.
- A class ability is fixed per class; subclasses rebuild the super, charged melee, grenade,
  aspects and fragments.
- Three classes × three elements. A fourth element, if ever, is a separate product decision.
- Data-driven content (`ContentDB`, `GearDB`) rather than per-item code.
- Solo and offline with a local save, until a co-op decision says otherwise.
- Procedural/low-poly art with one palette and one toon shader until an asset pipeline is
  chosen.
- Every increment keeps `tools/verify.sh` green and is photographed with
  `tests/render_harness.tscn`.

## Where content lives

Useful when planning a segment:

- Missions, classes, subclasses, aspects, fragments, enemies, bosses: `src/data/content_db.gd`
- Weapons, armor, exotics, perks, starter kits: `src/gear/gear_db.gd`
- Hub and arena geometry, lights, props: `src/world/level_builder.gd`
- Encounter flow, waves, deployment, rewards: `src/world/mission_runner.gd`
- Abilities and supers: `src/abilities/`, one file per super
- Screens and HUD: `src/ui/`
- Save schema: `src/save/`
- Gate and capture harness: `tools/verify.sh`, `tests/render_harness.tscn`
- Design intent: `docs/superpowers/specs/2026-12-05-elemental-melee-rpg-design.md`

---

## 1. Shipping spine — build, audio, input

**Intent:** make the game a thing other people can run, hear and control.

**Content/systems:** export presets and a packaged Windows build (templates must be
installed); audio bus layout with music and SFX for hub, mission, boss and UI; a first audio
pass over existing abilities; input rebinding and controller support; accessibility basics
beyond the current shake/FOV toggles (damage-flash intensity, element-coded shapes as well
as colours, subtitle channel for barks).

**Status:** shipped — procedural audio with Music/SFX/UI buses, event-driven SFX and two
tracks; keyboard, mouse and gamepad rebinding saved per profile; right-stick look; reduce
motion, damage-flash intensity and named elemental shields; export preset and
`tools/build_windows.sh` (packaging still needs export templates). Element glyph coding and
the subtitle channel wait for an accessibility pass with voiced barks.

**Depends on:** nothing. **Size:** M.

**A detailed plan must decide:** target store/platform, whether audio is CC0-sourced or
generated, localization scope, minimum spec and frame-rate target.

## 1b. Weapons and gear progression — delivered

**Intent:** make loot and loadout a real progression layer instead of data on paper.

**Status:** shipped — all nine primary families and six secondaries carry damage, reach,
arc, attack speed, poise, crit, element, weight and guard that drive combat (cone reach and
arc, windup/recovery timing, hit-stop/shake, movement load and resist); class locks are
enforced on equip; the seven stats aggregate with a favoured tier per class and feed
cooldowns, movement, resistance and ability energy; rarity Common–Exotic, power 1–60,
seeded power/rarity/perk rolls, infusion through a single `GameState.infuse` path, boss and
mission drops, compare/equip/infuse in the loadout screen, and keyboard/gamepad focus
navigation for the loadout, pause, subclass and vendor screens. Verified headless (324
checks) and in render frames.

Reviewed after delivery: one armour power-scale formula, one random-affix path, class
checks only in the profile, and the unused normal-armour set-perk data dropped (per-piece
wiring would have stacked one perk four times).

**Remaining:** set bonuses (which bring their own data), crafting/materials and targeted
farming (increment 5), and exotic weapon acquisition sources.

**Depends on:** 1. **Size:** M (delivered before 2 at the user's direction).

## 2. Bastion as a place — delivered

**Intent:** turn the hub from a room with two interactables into a home base and teach the
game without a wall of text.

**Status:** shipped — six NPCs (three class trainers, Mara the quest giver, Orin the vault
keeper, Iona the wayfinder) with conversation data in `DialogueDB`, proximity barks and a
focus-navigable dialogue screen; a First Light checklist (walk, melee, ability, super,
deploy) shown in the HUD that gates the mission board and the map; the vault's collections
and free owned-weapon transmog; a Bastion map; and a three-dummy training range with a
live damage/DPS tally that `E` resets. Verified headless (366 checks) and in render frames.

**Decisions:** dialogue is a static text table plus one optional action (no VO); the
tutorial is mandatory to deploy but direct mission starts (tests, harness) bypass it;
transmog is free and cosmetic only, available for any weapon the profile has owned; the
training range tallies direct player damage through `EventBus.player_damage_dealt`.

**Remaining:** trainer questlines and dialogue variation by progression, vault loadout
presets, and a VO/subtitle pass. The second map destination landed in increment 7.

**Depends on:** 1. **Size:** M (delivered).

## 3. Activity framework — modifiers, tiers, medals

**Intent:** multiply existing content before adding more of it.

**Content/systems:** mission modifiers (elemental surge, grounded, ability drain, shielded
elites), difficulty tiers with reward scaling, end-of-activity score/medals, activity types
(strike, hunt, defense, sabotage), weekly rotation hook.

**Depends on:** 2 for the board UI. **Size:** M.

**A detailed plan must decide:** the modifier list and stacking rules, reward curve, how
tiers gate matchmaking-less solo play, whether modifiers are chosen or random.

## 4. First content drop — the Cinder Vault arc

**Intent:** prove the activity framework with a small arc in the existing arena kit.

**Content/systems:** three to four missions reusing the vault tileset with different
objectives (sabotage the gate, hold the dais, escort the reliquary), two minibosses (a
shielded captain and an elemental construct), one challenge variant of Vault Warden, arc
vendor stock and mission-specific loot.

**Depends on:** 3. **Size:** M.

**A detailed plan must decide:** mission scripts and arena variants, encounter budgets,
which mechanics are reusable per objective type, arc reward identity.

## 5. Loot and progression depth

**Intent:** give the loop a reason to repeat beyond power number going up.

**Content/systems:** upgrade/crafting tiers and materials, targeted farming (focus a slot or
an activity), 2- and 4-piece set bonuses, more exotic armor with build-defining perks,
artifact/mod slot, currency sinks, infusion economy tuning.

**Depends on:** 3–4 for sources. **Size:** M.

**A detailed plan must decide:** economy numbers and drop tables, whether crafting rerolls
perks, how power growth is capped, inventory/UI changes needed.

## 6. Build breadth — aspects, exotics, melee variants

**Intent:** deepen each subclass without adding new ones.

**Content/systems:** five aspects per subclass, alternate charged melees, exotic class items,
more fragment choices, keyword interplay (ignite spreads, chain refunds, shatter fields),
per-subclass identity pass so each plays differently beyond its super.

**Depends on:** 5 for exotic gear plumbing. **Size:** M.

**A detailed plan must decide:** the per-subclass identity matrix, balance targets, how many
choices are simultaneous, what stays fixed (class ability stays fixed).

## 7. Second destination and faction — delivered

**Intent:** a new place to fight and a new set of verbs to fight.

**Content/systems:** new biome arena kit and props, a new enemy faction of four to five
archetypes with its own element emphasis, three missions, one boss with two phases, a new
armor set and weapon family, destination vendor and reputation hook.

**Status:** shipped — Glassfall Outpost on the Stormbound coast, reached through the map or
its waystone; three chained activities (Breakwater Landing, The Sunken Choir, Storm's Eye);
five Stormbound archetypes plus the Hollow Tide boss, whose phase two summons Tidebound
Marauders; a lightning-flavoured coast arena with tide pools and teal braziers; a Tideglass
Mark currency and four-rank Glassfall standing track; a Tide Broker selling one four-piece
coast set per class and the tank trident, gated by standing; schema 4 saves carrying marks,
standing and cleared activities; and a destination-filtered map and mission board. Verified
headless (426 checks) and in render frames.

**Decisions:** the faction emphasises Lightning (Ice already counters it in the element
matrix); reputation is earned, never spent; the first two activities have no boss so the
runner completes on the final wave; direct mission starts still bypass the First Light gate
for tests and harness, while map travel and boards enforce it.

**Remaining:** faction-specific modifiers, a destination bounty rotation and faction
questlines (increment 10).

**Depends on:** art pipeline decision, 3–5. **Size:** L (delivered).

**A detailed plan must decide:** biome identity and palette, faction combat verbs, boss
phase design, how much art is generated vs hand-authored, whether a new element is implied.

## 8. Endgame ritual — the finale

**Intent:** a climactic activity that uses everything the player has built.

**Content/systems:** a solo "ritual" dungeon with mechanics (plates, relics, timed doors,
carry-the-light), one final boss, weekly rotation and modifiers, unlock at the power cap,
unique cosmetics and a title.

**Depends on:** 5–7. **Size:** L.

**A detailed plan must decide:** mechanic list and failure handling, length and checkpoint
policy, reward identity, whether a third mini-destination is needed.

## 9. Modes and replayability

**Intent:** cheap hours after the campaign is done.

**Content/systems:** boss rush, horde/endless with escalating modifiers, time trials, daily
and weekly challenges, local leaderboards per class and subclass.

**Depends on:** 3, 8. **Size:** M.

**A detailed plan must decide:** mode rules and scoring, anti-cheese rules, reward overlap
with the main loop, whether any mode changes the arena.

## 10. Questlines and narrative

**Intent:** reasons to care about the Bastion and the destinations.

**Content/systems:** three class questlines that unlock aspects/exotics, faction reputation,
lore collectibles, boss intros and barks, a small cast of characters with dialogue.

**Depends on:** 2, 7. **Size:** M.

**A detailed plan must decide:** story beats and timeline, dialogue volume, text-only vs VO,
how quests gate content without locking players out.

## 11. Polish, accessibility and ship

**Intent:** make it feel finished rather than prototyped.

**Content/systems:** art replacement pass where primitives hurt most (characters, boss,
key props), VFX/audio polish, UI/UX pass on every screen, full accessibility audit,
localization, performance budgets, store packaging, external playtests and fixes.

**Depends on:** everything. **Size:** L (split into art, UX, and release plans).

**A detailed plan must decide:** which assets get hand-authored first, perf targets per
platform, accessibility conformance level, release checklist and rollback plan.

## 12. Post-launch (optional, not planned yet)

Seasonal modifiers, new exotics and aspects, events, a possible fourth element or extra
subclasses, and an evaluation of co-op (a large architecture decision, not an increment).

---

## Sequencing and milestones

| Milestone | Increments | Outcome |
| --- | --- | --- |
| M0 (now) | — | Vertical slice: one mission, one boss, all nine subclasses, headless + render verified |
| M1 Playable build | 1, part of 11 | Someone else can install, hear and control it |
| M2 Repeatable loop | 1b, 2, 3, 4, 5 | Gear progression, hub services, modifiers, an arc, and loot worth chasing |
| M3 Build depth | 6 | Each subclass has real choices |
| M4 New world | 7, 10 | A second destination, faction and story |
| M5 Ship | 8, 9, 11 | Endgame, modes, polish and release |
| Live | 12 | Only if the product decision is made |

The long pole is art for the second destination; start its pipeline decision during M2.
Systems work (3, 5, 9) buys more playtime per unit of effort than new arenas, so resist the
urge to build destination three before the loop is deep.

## Content targets (indicative, not commitments)

| Thing | Now | Ship target |
| --- | --- | --- |
| Destinations | 2 | 3 |
| Activities/missions | 4 | 8–10 |
| Bosses | 2 | 5 |
| Enemy archetypes | 12 | 14–16 |
| Weapons | 19 | 30–36 |
| Subclasses | 9 | 9 (three elements, fixed) |
| Aspects | 27 | 45 |
| Fragments | 9 | 18 |
| Modes | 1 | 4 |
| Playtime | 1–2 h | 15–25 h |

## Product decisions that block detailed plans

Answer these before the increments that need them, or the plans will guess:

- Co-op or strictly solo? (blocks 3, 8, 12)
- Boxed release or live service? (blocks 10–12)
- Platform and store, and whether Steam is the target? (blocks 1, 11)
- Asset budget: generate, buy CC0 packs, or commission? (blocks 7, 11)
- Monetization, if any? (blocks 11, 12)
- A fourth element, or three forever? (blocks 6, 12)
- Localization languages and text-only scope? (blocks 11)
- Difficulty defaults and accessibility conformance level? (blocks 1, 11)

## Turning one increment into a detailed plan

When prompted for a segment, produce a plan with the same shape as the approved build plan:

1. **What exists** — read the files listed under "Where content lives" for that area.
2. **Approaches considered** — two or three, with a recommendation and why.
3. **Design** — the data tables, mission scripts or mechanics the increment needs.
4. **Verification** — what the gate covers, what the render harness must photograph, what a
   human must judge.
5. **Commit plan** — feature-sized commits, in order.

If an increment turns out to need more than roughly one to two weeks, split it before
writing the plan rather than discovering it mid-build.
