# Abuse for Playdate

**v0.6 · Three-sector prototype · Lua** · [Build and play](docs/guide.md) · [Roadmap](docs/roadmap.md)

Run and jump with the D-pad and B while aiming independently with the crank.
This project adapts part of Crack dot Com’s *Abuse* for the Playdate’s 400 × 240
monochrome screen. The full campaign is still outside the scope of this build.

| Sector | Objective |
| --- | --- |
| 01 · Service lift | Explore two floors of the original first level, restore power and open the security gate. |
| 02 · Relay Hall | Cross three raised decks while fighting ground enemies and diving flyers. |
| 03 · The Vault | Dodge the Warden’s shots and attack when its shield drops. |

## Weapons in v0.6

Tap **Up** with the crank undocked away from a lift landing, or choose
**Swap weapon** in the system menu. Hold **A** to fire. The line below
the weapon name shrinks until the next shot is ready.

| Weapon | Best use |
| --- | --- |
| AUTO | Keep firing as you move through corridors. |
| RAIL | Line up several enemies and pierce them with one shot. |
| SCATTER | Catch a diving flyer or hit a nearby target with several of five pellets. |

All three weapons have distinct aiming poses. Dynamic lights follow the player,
projectiles and explosions. Enable Reduce Flashing before entering a sector
to soften these effects.

## Quick start

With the [Playdate SDK](https://play.date/dev/) installed and `pdc` on your
PATH, run these commands from the repository root.

```sh
pdc source Abuse.pdx
```

Open `Abuse.pdx` in Playdate Simulator. The converted graphics and maps are
included, so the build only needs the SDK. Use **Left/Right** to move, **A**
to fire, **B** to jump and the **crank** to aim. Leave the crank docked to
fire in the direction you face. At the first locked gate, stand on **LIFT**
and press **Down**.

## How we adapted the game

1. **Extract the original data.** The [Python converter](tools/convert.py)
   reads the repository’s SPEC archives to recover the palette, tiles, character
   poses and a section of [level01](original/data/levels/level01.spe).
2. **Prepare the artwork offline.** The converter dithers scenery, outlines
   sprites for contrast and exports monochrome images and collision grids.
   Relay Hall and the Vault use new layouts built from the original tiles.
3. **Rebuild gameplay in Lua.** The [Playdate runtime](source/main.lua)
   handles movement, crank aiming, combat, lifts, switches, checkpoints and
   synthesized sound. The original C++ engine and Lisp scripts remain in the
   desktop project. The Playdate build runs independently of SDL.
4. **Test the route.** [Gameplay tests](tests/test.py) exercise the three
   sectors with scripted inputs. The v0.6 route also passed in Playdate
   Simulator with SDK 3.1.2. Physical hardware performance is still unverified.

See the [Playdate guide](docs/guide.md) for controls, packaging, asset
regeneration, tests and known limitations. Hardware feedback is particularly
useful for crank comfort, visibility during scrolling and slowdowns in combat.
Please include the build version, sector and steps to reproduce any issue.

Original game and data credits are in [CREDITS](CREDITS.md) and [COPYING](COPYING).
The Playdate prototype uses synthesized effects and omits the original soundtrack.
