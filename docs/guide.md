# Abuse for Playdate · v0.43

[Project overview](../README.md) · [Controls](#controls) · [Sector guide](#sector-guide) · [Development](#development)

## Level 02 preview route

From the title press Right for Lockdown. Clear the gate and enemies to enter Pump Gallery. Climb its ladder for the upper path or cross the floor hazard. In Transfer Hall, follow the belt to the spring and jump the platform gap. Health and gear carry between rooms. Restart sector restores the current room entry. In Return Belt, walk against the conveyor and use the spring to cross the hazard. In Signal Loft, jump the floor strip, then climb the far ladder to the exit on the upper deck. This leads into Breaker Room. Climb onto the firing deck and shoot the square switch to the right. With the crank docked, face right and hold A. Pass through the open gate to Overhead Conveyor. Climb the first ladder and walk against the belt on the high deck, or walk underneath it. Use the far ladder to reach the upper exit and finish the demo.

## Hardware movement test

Press **Right** on the title screen to start the playable Lockdown excerpt directly, using your current Level 01 checkpoint loadout when available. Press **Down** to enter the movement-test room.
You can also walk left from the Lockdown entrance and press **Down** at the prompt.
Moving right takes you past a ladder and landing, a spring pad, a belt that pushes
right, and a striped damage zone. Use Up to grab the ladder, B to jump off, and
Left to walk against the belt. Walk into the stripe to test damage or jump across.
Beyond the stripe, run right across the second spring to reach the upper walkway. Jump between its two platforms or drop to the lower passage. A ladder at the far edge of the second platform leads back down. Stop at the rails and press Down. Both paths meet at the exit. The route test also walks off the first platform and reaches the exit underneath the second platform. The pause map shows the platforms, ladders, springs, belt direction and striped damage zone.
The exit returns to the title. **Restart sector** resets the test room.

## Build and run

Use the [Playdate SDK](https://play.date/dev/) with `pdc` on your PATH.
We tested with SDK 3.1.2. From the repository root, run the following commands.
Keep the repository root as your working directory.

```sh
pdc source Abuse.pdx
```

Open the resulting `Abuse.pdx` in Playdate Simulator. On macOS you can use
`open -a "Playdate Simulator" Abuse.pdx`.

For a sideloadable archive, zip the entire bundle, keeping the `Abuse.pdx`
directory at the top level. On macOS or Linux with `zip` installed, run
`zip -r Abuse.pdx.zip Abuse.pdx`. The bundle and ZIP are local build outputs
and are excluded from Git.

Press Down at the title for weapon sounds. A previews AUTO and B returns.
Left or Right selects the original AUTO and ant shots if installed.
See the [local audio guide](audio.md) for optional music and sound effects.

## Controls

| Input | Action |
| --- | --- |
| A or B during the opening | Skip the story and return to sector selection. |
| Up on the title screen | Replay the opening story. |
| Left / Right | Run and change facing direction. |
| A | Hold to fire. AUTO fires five times per second, or three with an empty counter. RAIL pierces enemies. SCATTER fires five short-range pellets. |
| B on the title screen | Switch which crank direction aims right. Saved separately in `controls`. |
| B in game | Jump. After a sector, press B to advance. After death, retry the current sector. After victory, return to sector select. |
| Crank | Aim independently of movement. Aim right with the crank away from you (90° default) or toward you (270° optional). Up and down stay fixed. |
| Up / Down with crank docked | Aim diagonally while facing left or right. |
| Up with crank undocked | Swap weapons away from the lift landings. |
| Down at LIFT or POWER | Descend from the upper landing or activate the power switch. |
| Up at the lower landing | Ride back to the upper corridor. |
| System menu | Swap weapon, restart sector or return to sector select. |

**Rear grip tip.** With the crank pointing behind the console, rest the handle
between your right ring finger and little finger. Steer with those fingers
while your right thumb works A and B. Your left hand stays on the D-pad.

Press **A** at the title screen to play the selected sector. Left and Right
wrap through unlocked sectors. The game saves the highest unlocked number
in the Playdate datastore under `campaign` when you clear a sector. Press B
to advance. The title screen defaults to that highest unlock, even after
quitting. Replaying sector 01 starts from the beginning without erasing
progress. Each restart restores health, enemies, switches and pickups.
Each clear saves the selected weapon and ammo for the next sector.
Restarting restores that entry inventory. Replaying updates only the next
sector’s kit. Older saves without a kit start with RAIL outside Service Lift
and retain unlimited AUTO until a counted reserve carries over.
Mid-sector state is not saved. A save failure leaves the unlock available
in memory for the current session.

Weapons cycle from AUTO to RAIL to SCATTER. Relay Hall adds GREN, RKT
and FIRE in that order. Empty slots are skipped. First pickups equip automatically.
Release A and press again if you were firing during pickup. Refills keep
your selection. Empty launchers switch to RKT, then GREN, then AUTO,
depending on supplies. FIRE never takes over on an empty launcher. The five SCATTER
pellets fan out over 32 degrees and travel up to 160 pixels. Each stops
at its first hit. Switching weapons preserves the cooldown shown under
the weapon name and leaves shots already in flight unchanged.

Each sector starts at 100 HP. Read the number beside the five 20 HP bars
for the exact total. Standard ant shots cost 3 HP. A flyer rocket costs
up to 11 HP depending on distance. An ant dive costs 3 HP. Walking ants and
flyers cause no damage by touch. Floor strips and Vault bolts
currently cost 15 HP. The prototype uses Medium scaling.

Flyer rockets can lift you off a ledge or push you down during a jump.
You can still steer while airborne. Keep space behind you when trading shots.
Watch for long jumps from ground ants in open lanes. A crouch still signals
the short pounce. Jump over spike strips before your feet reach them.
After a fatal hit, press B at any point to retry the sector.

## Pause map

Press **Menu** during play. The left panel shows a schematic of the current
sector, updated each time you pause. The triangle is your position and the
flag marks the exit or the Warden. In Service Lift, the shaft connects both
floors, pluses mark remaining hearts and a square marks the power switch.
Vertical bars mark active gates and short raised blocks mark spikes.
The objective line shows remaining threats, power status or boss health.
At the title screen the same panel shows sector selection help.

## Level 01 Lab

Build the separate Level 01 Lab from the repository root using the same
Python environment as the campaign tests and the Playdate SDK on PATH.

```sh
python3 tests/hazards.py
python3 tools/level01.py
```

Open `lab-build/Abuse.pdx` in the simulator or sideload
`lab-build/Abuse-v0.79-Synth.pdx.zip`. Only the version changes in the
download name. The enclosed folder stays `Abuse.pdx`. This build uses the original **Abuse** launcher
art and bundle ID `local.abuse.sector01`. It replaces the playable campaign
with Level 01 at 30 Hz with 15 Hz machinery. It leaves the `campaign`
save alone. The older standalone Lab entry and its checkpoints stay
separate. Expect a fresh start when switching from that entry.

| Control | Action |
| --- | --- |
| Left / Right | Move |
| Crank | Aim. Dock it to fire in the direction you face. |
| A | Hold to fire. Release after collecting a new weapon. |
| B | Jump or retry after death |
| Down | Use a nearby console, switch, platform, portal or exit |
| Up | Cycle loaded weapons. Aim diagonally up with the crank docked and only AUTO available. |
| Menu | View the map, choose Mode (Play, Inspect or Start), retry or set Aim right (Away or Toward). The grip setting persists. |

### Route through Level 01

1. **Station 1.** Optionally fire right from spawn until the wall collapses.
   Collect 20 grenades at the far end and return left. Walk down the slope
   to the console near x=81. Press Down and wait for the save confirmation.
2. **Station 2.** Drop left. Walk right and press Down at the switch near
   x=525. Pass through the door. At x=1,000 drop down and follow the slope
   left. Stand on the platform near x=345 and press Down. Ride to the bottom
   and head right to the console near x=841.
3. **Lower passage.** Continue right to x=1,165 and wait for the floor to
   collapse. Head left to x=500 and drop again. Follow the long lower
   corridor right. Ride the platform near x=2,175 up, then walk left to
   the one-use switch near x=1,905. Press Down. After the fall, head left
   to the shaft near x=1,695 and wait for its delayed hatch.
4. **Station 3.** At the bottom, travel right to x=2,340. Press Down at the
   door. Walk right onto the electric pad near x=1,470 and press Down again.
   Wait one second for the fade, then walk right to the console near x=1,413.
5. **Exit.** Head right past the sensor and follow the timed doors as they
   open. Operate the portal near x=2,160. Cross the boulder room to the right
   and press Down at the exit near x=2,715. After the completion screen, Level 02 opens in the existing Lockdown preview. Use the system menu to revisit the Level 01 checkpoint.

The top right shows map coordinates. A save restores position, full health,
ammo, collected supplies, breakable wall state, paired switches and recorded
enemy damage. Saves also retain door and hatch phases, control timers,
floor triggers, boulder motion and lift progress. Active shots and live enemy positions reset. Starting
over preserves the saved position until you save again. Returning from
inspection resumes the last save.

### Inspection mode

Select **Mode → Inspect** in the system menu. The D-pad moves freely,
A cycles through ten stops, B operates switches and **Retry / reset**
resets triggers. The cursor takes no damage. R1–R3 follow the original
station numbers. Play mode uses the campaign synth score and victory cue.
Inspection silences the score.
The campaign remains at v0.43.

## Sector guide

1. **Service lift.** Three fields activate behind you as you leave the
   entrance. They repel you without damage and let shots through.
   Four ants drop behind you near the start. Turn and fire
   RAIL as they land. At the locked gate, step left to **LIFT** and press Down.
   The hatch opens automatically during the ride and closes after arrival.
   Walk right along the lower passage to trigger four falling AUTO packs,
   each worth 20 rounds. Small squares on the map follow the packs.
   Each of the six hearts restores up to 15 HP
   and remains available at full health. Stand at **POWER** and press Down, return
   to the lift and press Up. Clear all eleven ants across both floors and reach
   the upper exit on the right.
2. **Relay Hall.** Walk over the pack before
   the first raised deck. This equips GREN. With the crank docked,
   hold Up and press A to lob a grenade. On the floor after the first
   deck, collect two guided rockets. After the second, collect a firebomb.
   Incoming shots can destroy a player rocket. Allow room for the enemy
   blast when firing into a volley. Aim FIRE upward to extend its reach
   before the trail slows on the floor. Pickups return on restart.
   Watch for four rocket-firing flyers among ten ground enemies.
   Dodge the first rocket and watch for the second. A damaged flyer rises
   and trails smoke. Aim above the nearby ants to finish it. Clear the
   hall and reach the right exit.
3. **Security Grid.** Target the overhead square immediately left of each
   barrier. One hit disables the gate. With the crank docked, stand on the
   floor chevron, face right and hold Up + A. Release Up to fire straight
   at the approaching ants. Clear all six and head right. Retrying restores
   all three barriers.
4. **Intake through Antechamber.** Clear enemies, shoot overhead nodes,
   jump over spike strips and reach the exit to the right. Each room
   adapts one short stretch of the original map with new enemy and hazard
   placements. Look for stacked hearts in Switchyard, Conduit and Choke Point.
   Jump for the highest ones. Intake uses the trainer as a combat room.
   In Bulkhead, wait for the four flyers to unfold before firing. Their
   single rockets can hit nearby ants. Take cover behind the gate.
   In Long March, pass the hanging flyers and watch behind you at the
   second gate. Turn back and fire once they have finished unfolding.
5. **The Vault (sector 24).** The dotted line shows the Warden’s next shot. Jump as a low
   bolt approaches and stay grounded for high bolts. Fire while the shield is
   down. Bolts speed up at half health.

### Added rooms

Columns and floor rows are zero-based in the source foreground tile map.
Each crop includes 12 rows above the floor and three below it.

| Sector | Room | Map | Columns | Floor | Ants | Flyers | Gates | Spikes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 04 | Intake | level00 | 33–52 | 46 | 3 | 0 | 0 | 1 |
| 05 | Lockdown | level02 | 68–86 | 32 | 4 | 0 | 1 | 0 |
| 06 | Aerie | level03 | 76–93 | 58 | 2 | 2 | 0 | 0 |
| 07 | The Line | level05 | 25–44 | 79 | 4 | 1 | 0 | 2 |
| 08 | Switchyard | level06 | 76–92 | 90 | 4 | 0 | 2 | 0 |
| 09 | Airlock | level07 | 67–75 | 47 | 2 | 0 | 0 | 1 |
| 10 | Drop Zone | level08 | 2–15 | 26 | 1 | 2 | 0 | 1 |
| 11 | Cold Storage | level09 | 10–30 | 29 | 4 | 1 | 1 | 0 |
| 12 | Conduit | level10 | 24–47 | 37 | 4 | 2 | 0 | 2 |
| 13 | Block Eleven | level11 | 7–35 | 35 | 7 | 0 | 2 | 1 |
| 14 | Quarantine | level12 | 81–101 | 61 | 3 | 2 | 1 | 1 |
| 15 | Choke Point | level13 | 2–9 | 20 | 1 | 1 | 0 | 0 |
| 16 | Blackout | level14 | 108–128 | 118 | 6 | 0 | 2 | 0 |
| 17 | The Nest | level15 | 37–48 | 34 | 1 | 2 | 0 | 1 |
| 18 | Bulkhead | level16 | 17–30 | 70 | 0 | 4 | 1 | 0 |
| 19 | Hot Zone | level17 | 86–101 | 37 | 3 | 1 | 0 | 2 |
| 20 | Long March | level18 | 96–137 | 24 | 9 | 5 | 2 | 2 |
| 21 | Containment | level19 | 115–143 | 93 | 4 | 3 | 0 | 3 |
| 22 | Interlock | level20 | 112–136 | 71 | 7 | 0 | 3 | 0 |
| 23 | Antechamber | level21 | 83–92 | 36 | 3 | 0 | 0 | 1 |

## Development

The SDK builds directly from [source](../source). Python is optional. Use
[Pillow](https://pypi.org/project/Pillow/) for conversion and
[Lupa](https://pypi.org/project/lupa/) for headless tests. For example, in
an active Python 3 virtual environment, run the following commands.

```sh
python3 -m pip install Pillow lupa
python3 tests/test.py
```

The [test script](../tests/test.py) runs the Lua game with stand-ins for Playdate APIs.
A successful run prints 23 `SECTOR CLEAR` lines followed by `MISSION CLEAR`.
It checks aiming, the lift and gate, healing, weapon changes, retries, boss
shield timing and a fresh run after victory. It does not validate SDK rendering,
audio or device performance. Rebuild and check those separately in the simulator
and on hardware.

### Run the scripted route in Playdate Simulator

Run `python3 tests/simulator.py` with `pdc` on PATH, then open `RouteTest.pdx`
in the Simulator. This separate build runs [the shared route](../tests/route.lua)
with scripted inputs and real SDK graphics and audio. Check the console for
23 `SECTOR CLEAR` lines, then `MISSION CLEAR` and `24 SECTOR TEST PASSED`.
The test ends on the unlocked title screen. Open `Abuse.pdx` to play
with normal controls. The accelerated test does not measure device performance.

### Regenerate graphics and maps

[convert.py](../tools/convert.py) reads [the original game data](../original/data) using paths
relative to the converter. It **overwrites the generated PNGs and
[source/map.lua](../source/map.lua)**. Make artwork and layout changes in the
converter if they need to survive regeneration.

```sh
python3 tools/convert.py
git diff --stat -- source
python3 tests/test.py
pdc source Abuse.pdx
```

The converter calls [launcher.py](../tools/launcher.py) to generate the
[launcher assets](../source/launcher) from the original title archive and
ant poses. The wrapping paper reserves space for the system ribbon and bow.
In Simulator, use **Playdate → Wrap Current Game**. Check card and list
views, including selection and button-down artwork. The nine-frame card
transition runs at 20 fps and ends on a dim studio logo.
List view uses a static loading screen.

[opening.py](../tools/opening.py) extracts the four paragraphs of `plot_start`
from `english.lsp`, wraps them to 26 characters and renders a masked strip
using `screen11_hires` from `fonts.spe`. The runtime moves it one pixel per
frame over `gray_pict_hires` from `smoke.spe`. Five smoke poses advance every
120 ms at 30 fps. The title uses both versions of the art in `title.spe`.
The opening uses the standard `cdc_logo` from `title.spe`. Its 800 ms
fade-in, 400 ms hold and 800 ms fade-out take 60 frames at 30 fps.
Reduce Flashing replaces the fades with a static logo. Story replay skips
the logo. The original intro music, logo sound and ambience are absent from
the supplied game data.

The first sector uses zero-based columns 14–80 and rows 85–114 from
`level01.spe`. The lift occupies column 56. The shaft, six hearts and lower passage
come from the original map. The lift, gate, switch and seven enemy
placements were added for this adaptation. The other four enemies and their
linked sensor use the original level coordinates. The Warden uses five poses from
`art/boss.spe` with a new attack pattern.

Security Grid uses columns 26–54 and rows 14–29 from `level04.spe`.
Its barriers, firing markers and enemies are new. The converter reduces
the corridor’s background density so the targets stay visible.

### Scope and testing

| Version | Milestone |
| --- | --- |
| 0.1 | First playable corridor with crank aiming, jumping and combat. |
| 0.2 | Relay Hall, flying enemies, railgun and sector checkpoints. |
| 0.3 | Vault arena and Warden boss encounter. |
| 0.4 | Vertical scrolling, lower passage, lift, power gate and health kit. |
| 0.5 | Dynamic lights, animated impacts, ant collapses, falling flyers and Warden explosions. |
| 0.6 | SCATTER, distinct weapon poses, cooldown bar and shared simulator route. |
| 0.7 | Security Grid, destructible power nodes and a four-sector test route. |
| 0.8 | 20 more rooms, spike strips, title screen, persistent unlocks, pause maps and the 24-sector route. |
| 0.9 | Separate scrolling background art in nine sections using original map coordinates and rates. |
| 0.10 | Original idle, falling and landing sequences with per-frame torso alignment. |
| 0.11 | Movement-driven player and ant strides and pose-specific muzzle flashes. |
| 0.12 | Optional horizontal crank reversal on the title screen. The original grip remains the default. |
| 0.13 | AUTO firing interval, accelerating tracers, short-range collision and closed gate protection. |
| 0.14 | Ground ants jump onto low ledges in Service Lift and Relay Hall using the original dive pose. |
| 0.15 | Custom wrapping paper, animated card and icon, pressed states and launch transition. |
| 0.16 | Skippable story crawl, animated smoke and full-width title artwork. |
| 0.17 | Original studio logo, timed fades and a static Reduce Flashing option. |
| 0.18 | Independent sound cues and optional local MIDI rendering, music streaming and WAV effects. |
| 0.19 | Original four-voice synth score and optional compressed music import. |
| 0.20 | Ground ants crouch and pounce on clear stretches of floor. Jump as the ant launches. |
| 0.21 | Aimed ant fire, seven warning poses, projectile collision and a defensive leap. |
| 0.22 | Distinct weapon, enemy fire and swap sounds with the existing synth score. |
| 0.23 | First map-driven ceiling ambush with the original linked sensor and landing poses. |
| 0.24 | Low ceiling pursuit, downward shots and drops at edges and barriers. |
| 0.25 | Six original Service Lift hearts and pause map markers. |
| 0.26 | Saved weapon sound preference and title screen preview. |
| 0.27 | Service Lift ammo pickups and slower empty AUTO fire. |
| 0.28 | Ten corridor hearts, map inventory and campaign estimate. |
| 0.29 | Original player flinches and solid cover for contact and shots. |
| 0.30 | Knockback, normal death, muzzle alignment, approach jumps and linked ammo drops. |
| 0.31 | Linked entrance force fields with original delay timing and release range. |
| 0.32 | Hovering flyers, paired rockets, turns, hit smoke and airborne explosions. |
| 0.33 | Bulkhead linked flyers, original wake frames and rocket splash damage. |
| 0.34 | Long March sensor, green flyer deployment, turns and paired rockets. |
| 0.35 | Relay Hall grenade pack, launcher, impact blasts and ammo counter. |
| 0.36 | Relay Hall player rockets, firebomb trail and ammo-aware weapon cycling. |
| 0.37 | Shootable player rockets, blast damage, firebomb gravity and ground braking. |
| 0.38 | First pickup selection, empty weapon priority and saved sector inventories. |
| 0.39 | Directional flyer rocket knockback and airborne recovery checks. |
| 0.40 | 100 HP, Medium healing and damage, partial bars and angled ant shot impulses. |
| 0.41 | Original dive attack and player outlines, close pounces and harmless passive contact. |
| 0.42 | Animated Service Lift hatch and isolated Level 01 trapdoor circuit tests. |
| 0.43 | Original POWER indicator art and isolated tests for five upper switch doors. |

Collision uses rectangular tiles. The full campaign, original Lisp scripting,
and original audio are not included. See [COPYING](../COPYING)
for the repository’s source and asset notices.

The v0.8 scripted route passed in Playdate Simulator. On a device, check
enemy shot visibility and warning time, docked and undocked aiming, sprite visibility on the moving lift, input
responsiveness in Relay Hall and the Warden’s shot warnings. Include the
version, sector, device or simulator, crank position and reproduction steps
when reporting issues.

## Combat effects

[effects.lua](../source/effects.lua) draws ordered dither patterns behind actors.
Lights follow the player, muzzle, projectiles and explosions. The power switch
lights up when activated. These are local overlays with no shadow casting.
Ants collapse, flyers explode in midair, and the Warden triggers a sequence of
explosions. These effects do not inflict extra damage or delay sector completion.

With Reduce Flashing enabled before starting a sector, muzzle and projectile
glows are suppressed and explosions use dimmer frames without a light pulse.
The player also stays visible after a hit. Hold fire and move through a hit
to check that the short reaction does not interrupt control.
Check visibility with both settings, especially during rapid fire near the gate.
