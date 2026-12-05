# Asset provenance

Every shipped asset, where it came from, and what licence applies. No third-party mesh
or texture is used in the vertical slice.

## Meshes

| Asset | Source | Licence | Notes |
|---|---|---|---|
| Player body, head, limbs, shoulders | `src/player/player.gd` (procedural primitives) | Original work, project-owned | Shared `Palette.toon` material |
| All weapons (staff, scepter, chakram, focus, glaive, greatsword, maul, mace, shield, axe, daggers, katana, spear, knives, bow) | `src/player/weapon_mesh.gd` (procedural primitives) | Original work, project-owned | One shape function per family |
| Enemies (grunt, stalker, brute, caster, elite, boss) | `src/enemies/enemy.gd` (procedural primitives) | Original work, project-owned | Body scaled and tinted per `EnemyDef` |
| Hub, arena, walls, pillars, braziers, crates | `src/world/level_builder.gd` (procedural primitives) | Original work, project-owned | One palette, one light rig |
| Class abilities (Rift field, Bastion barrier), ice walls, frost floors | `src/abilities/**` (procedural primitives) | Original work, project-owned | |

## Shaders and materials

| Asset | Source | Licence |
|---|---|---|
| `assets/materials/toon.gdshader` | Original work, project-owned | Project licence |
| Emissive/unlit VFX materials | `src/core/palette.gd` | Project licence |

## VFX and audio

- VFX: `src/core/vfx.gd`, tween-driven primitives and `ImmediateMesh` arcs. Original work.
- Audio: none shipped. SFX would come from a CC0 pack (Kenney or OpenGameArt) recorded
  here with its licence before use; the game currently runs silent rather than shipping
  unlicensed sound.

## CC0 pack attempt

The plan called for CC0 low-poly packs (Quaternius, Kenney, Poly Pizza) restyled onto one
palette. Automated requests to the pack hosts were refused during this build, so the
documented fallback shipped instead: procedural meshes plus one shared toon palette and
shader. Packs can be dropped into `assets/models/` later and swapped in
`WeaponMesh.build` / `Enemy._build_body` / `LevelBuilder` without touching game logic.

## Generated art

All four images were generated with the Freebuff image tool on 2026-12-05, then
downloaded into `assets/ui/`. No third-party rights are involved.

| File | Prompt summary |
|---|---|
| `assets/ui/key_art.jpg` | Dark fantasy vault interior, embers, indigo shadows, low-poly painterly, no text. Used as the shared screen backdrop. |
| `assets/ui/sigil_mage.jpg` | Violet arcane staff sigil on near-black, flat vector glow, no text. Class emblem. |
| `assets/ui/sigil_tank.jpg` | Molten gold angular shield sigil, ember sparks, flat vector glow, no text. Class emblem. |
| `assets/ui/sigil_rogue.jpg` | Cyan crossed-dagger sigil with a lightning arc, flat vector glow, no text. Class emblem. |

Note: image models render text unreliably, so none of the art contains letters or
numbers. All in-game text is engine-rendered.
