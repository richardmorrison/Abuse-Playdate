# Playdate development

The priority is to preserve the original game. Change controls and presentation
where the handheld needs it. Keep new features at the end unless they are
essential to play, correctness or hardware performance.

## First public demo

Freeze content at the full first level and existing bonus rooms. Check the release candidate on hardware from a fresh start through the final exit, gather first-time player feedback, capture screenshots and review the packaged credits and notices. Publish the approved ZIP for free with payments disabled. Revisit the full campaign after players have had a chance to try the demo.

The v0.84 candidate extends the Level 01 steel art to Lockdown, six bonus rooms and the movement test. Scripted checks cover the Level 01 exit, the bonus route, the return to title and checkpoint resume. The [release media](itch-media/v0.84/gallery.md) includes new simulator stills and GIFs. The candidate still needs an end-to-end hardware check and final itch.io draft review.

## Remaining work estimate · baseline v0.28

The 24-sector prototype can be played through. **1 of 22 original layouts**
has a scripted spawn-to-exit route in the separate Lab. **0 of 22** have
passed full hardware and fidelity review. The target is a faithful
single-player campaign on hardware, including the trainer.

The [map inventory](inventory.md) counts 9,576 objects across 91 source types
and 7,336 links. Our crops contain 532 object origins and 8,698 of 368,850
foreground cells (2.4%). Some cells are empty or inaccessible. Some objects
are decorative or share behaviour. Neither ratio measures completion.
Movement, aiming, combat, scrolling, sound, the launcher and scripted route
tests are already in place.

### Planning ranges

These are rough engineering estimates for one developer in focused working
days, assuming the Lua runtime remains viable. They include testing and fixes
within each stage. They exclude time waiting for hardware feedback or rights
clearance. No historical effort log is available to calibrate them.

| Stage | Days left | How we know it works |
| --- | ---: | --- |
| 1. Stabilise the current slices | 5–10 | Check both grips, docked aiming, gate collision, ammo and sound on hardware. Record frame time and memory under sustained combat against the 30 fps target. Keep both scripted routes passing. |
| 2. Restore combat behaviour | 10–20 | Compare player movement, damage, original weapons and ammo, ant attacks, flyers and deaths with C++ and Lisp. Test against small encounters before expanding terrain. |
| 3. Support full levels | 20–40 | Benchmark tile rendering, load visible terrain and nearby actors, preserve world state and resolve object links. Test sensors, doors, lifts, platforms, teleports, hazards, checkpoints and saving across reloads. |
| 4. Finish Level 01 | 10–20 | Play the original route from spawn to exit on hardware, including backtracking, death and reload. Account for its 317 objects and 426 links. Compare triggers and progression with the source. |
| 5. Convert and verify the other 21 maps | 21–63 | Budget 1–3 days per map once shared systems work. Restore the trainer, remaining enemy and boss encounters, scripted events, exits and ending. Verify original order independently of the two custom rooms. |
| 6. Release checks | 10–20 | Finish a hardware playthrough, test long sessions and save upgrades, audit asset permissions and verify a clean install from the release ZIP. |
| **Full campaign total** | **76–173** | **About 15–35 five-day weeks of effort, including stage 1.** |

**Next decision.** Measure a busy Service Lift fight and a crowded explosion
on device before committing to full layouts. If sustained frame times exceed
33 ms, profile actor updates, drawing and allocation before choosing a fix.
A major engine rewrite would require a new estimate.

**Re-estimate after Level 01.** Log effort separately for reusable mechanics
and level-specific fixes. Use Level 08 (350 tiles tall), Level 14 (1,012
objects) and Level 20 (675 links) as stress cases. Revisit the 1–3 days per
map assumption if those tests reveal new systems or memory limits.
Track each full map as imported, playable, then hardware-verified. Count it
as complete only after the last check.

## Current work

**Order agreed for the next builds.** Finish the gameplay systems in the
existing slices. Then expand Level 01 first and verify its original route
before expanding the other maps.

### Level 01 Lab v0.72

The [route test](../tests/hazards.py) moves from the original start through
all three save stations to the original exit, both continuously and with
three reloads. It also checks the optional grenade cache, damage, retries,
pickup handling and the ten inspection stops. The foreground streams from
20 sections. The camera references at most four section images at once.

The Lab imports the original tile boundaries, destructible panels, two
platforms, linked doors, teleporters, ant placements and cracks, spray
guns, boulders and supplies. Combat and movement use simplified collisions
and deterministic timing. A closing door waits for the player to clear it.

The Lab now shares campaign dive hit detection and handles short ledges.
It restores lift and circuit state at checkpoints and includes parallax,
a pause map, saved crank preferences and campaign synth cues.
The original launcher assets and bundle ID are shared. Both electric pad
directions, boulder motion recovery and fragment impacts have scripted tests.

Checkpoints now retain the position of triggered supply drops and verify each stored field.

Lift riders now check clearance throughout each move. Damage below one HP
leaves the player vulnerable. Both route tests revisit Station 3 after the exit.

Automated startup tests reopen each of the three station saves in a fresh Lua runtime.

Station activation writes and verifies the snapshot on the button press.
The console animation continues after the write.

Climbing and dive contact now have independent damage checks. Boulder and
fragment hits apply horizontal knockback with a six-pixel cap. Splash cover
is checked at pixel intervals. Boulder contact uses the same cover check. Hardware tuning remains open.

Hardware testing confirms station checkpoints work on Playdate, alongside playable controls and readable door animation.
The pause map now uses a larger outlined player marker.

The spawn-to-exit playable milestone passed on Playdate. The player reached the exit and could revisit the last checkpoint. The completion screen offers B to revisit the latest checkpoint.

The exit shows Level 01 complete. After one second the game enters Lockdown, the existing playable Level 02 excerpt. The full campaign remains the long-term goal. Level 02 is the next full-level milestone. An automated run clears Lockdown and all six preview rooms after the Level 01 handoff, then resumes Station 3 from the title. The six rooms after Lockdown are original Playdate additions. Verify that sequence on hardware.

1. Check lift edges and frame pacing in dense ambushes during integration testing.
2. Compare ant pathfinding, trigger timing, splash damage, player knockback,
   moving platform edges and boulder push and fragmentation with the source.
3. Check pad timing on hardware and finish transient object recovery and remaining
   sound effects. Check map readability, grip settings and synth playback
   on hardware. Consolidate the
   Lab and campaign movement and weapon code.
4. Verify alternate paths, then connect the exit to the next level.

### Level 02 coverage

The original Level 02 data contains 346 objects, 43 object types and 173
links. Thirty types also appear in Level 01. A shared type name alone
does not establish that every configuration works in the Playdate runtime.

Thirteen types occur in Level 02 and are absent from Level 01. Start the
runtime review with traversal (21 ladders, six springs and two pushers).
The runtime accepts ladder bounds and the preview test exercises climbing,
holding, descending and jumping with a synthetic ladder. Player movement also accepts spring surfaces with a per-surface launch speed.
An isolated input test covers launch, ceiling clearance, repeat landings and stepping off.
Horizontal pusher zones now move the player in either direction and stop against solid geometry. A synthetic room test checks release at the zone edge and collision against a closed gate. A playable movement test bay contains all four mechanics. Down on the title screen opens it directly. Check entry, release and collision at the end of movement in isolated
test rooms. Rectangular contact hazards now have a visible surface and use the player damage cooldown. A test room covers entry, sustained contact and escape. Level 02 placements remain pending. Then review hazards and actors (lava, tracking guns, ROB1
and JUGGER). The remaining types to assess are BLOCK, GATE_OR, INDICATOR,
MARKER, POWER_FAST and STEP.

Lockdown remains the playable excerpt used to verify the transition, music,
inventory and checkpoint return. The counts above describe the full source
file and do not measure the excerpt's coverage.

### Campaign gameplay status at v0.43

The original Level 01 object table contains eleven 20-round AUTO packs,
one five-round AUTO pack, eight two-grenade packs, three ten-grenade packs,
three two-rocket packs and four single firebombs. The playable crop contains
only four of those AUTO packs. Test GREN, RKT and FIRE in custom Relay Hall while the
original map sections retain their pickup locations. Check the throw arc
with both grips, deck impacts, blast visibility and empty weapon selection.
All four Level 01 weapon types now have playable implementations. Check
rocket tracking against moving flyers and the firebomb trail on hardware.
Player rockets now take direct hits and nearby flyer blast damage. Firebombs
arc and lose speed on the ground. Compare their reach and visibility on
hardware. The current collision checks approximate the original shapes.
First pickups, refills, dry weapon selection and sector entry saves now
work across the prototype. Verify held A on pickup and inventory after
a power cycle on hardware. Check explosive damage against the custom
Warden. The current balance uses one fifth of blast power, rounded up,
once per projectile while the shield is open. Original save stations
and full Level 01 placement still need separate verification.

Long March now uses the five original green flyers linked to sensor 87.
On hardware, check that the hanging shapes stand out from the ceiling
and the camera leaves enough space to read the second gate and the
ambush behind you. The five hidden ants linked to the same sensor are
above the playable corridor. Revisit them with the full Level 18 terrain.

Bulkhead now reads four flyer records, their first activation links and the
saved weapon delays. Test single shots and closed-gate cover in sector 18.
The Line retains its prototype encounter because its switch is outside the crop.

Relay Hall now exercises the original flyer movement and burst delays.
Test rocket visibility against the moving background and difficulty while
jumping between decks. Check both display settings.

The entrance force fields now use the Level 01 delay chain. Check their
contrast and pushback on hardware. The shaft trapdoor (object 49) depends
on delay gates 154 and 161 and a one-use switch (object 6) 570 pixels above
the crop. The four doors, their frame boundaries and both delays now pass an isolated
switch test. The lift drives the shaft animation in the crop. Once the
upper rooms are accessible, connect switch 6 to the live doors, replace
the temporary platform collision and verify descent and backtracking.

| System | Implemented in the slices | Remaining before full Level 01 |
| --- | --- | --- |
| Damage and death | 100 HP, Medium healing and damage, two flinches, angled ant shots, directional flyer rocket impulses, pose-specific ant dive damage, normal death frames, immediate retry | Check close pounces and jump clearance on device. Floor strips are prototype placements with provisional damage. Verify source hazards, other difficulty settings and death variants. Test survivability with the retained 32-frame protection window. Compare rocket displacement on the 30 Hz port with the original 15 Hz motion. Check recovery and ledge collisions on hardware. |
| Weapons and supplies | Four AUTO hits per ground ant, loaded and empty timing, linked supply drop, barrel collision, grenades, player rockets and firebombs | Verify projectile behaviour on device. Check the original ammo economy. Keep RAIL and SCATTER labelled as adaptations. |
| Enemy movement and attacks | Clear-lane approach leaps, pounces, dodges, ledge pursuit, roof movement, linked flyers, paired and single rockets, blast falloff | Check enemy types and damage values against Level 01 encounters. |
| Objects and hazards | Linked entrance fields, drop sensor, grounded power switch, lift, gates and spike reactions | Integrate tested gun and boulder triggers with player damage. Integrate the five tested switch doors with the upper rooms and verify closing-door pushback. Verify reset and backtracking. |

On hardware, try a hit next to a closed gate, a retry during the death
animation and a walk from the lower lift landing to POWER. Confirm the four
packs drop and can supply 80 rounds without jumping or firing AUTO.
The estimate above has not been recalibrated yet.

- v0.28 adds ten original hearts across three corridors. Check stacked
  pickups and map visibility on the device.

- v0.27 restores Service Lift AUTO ammunition. Check the opening fight with an empty counter.

- v0.26 adds weapon sound selection. Check the AUTO preview volume against the title music.

- v0.25 restores six original Service Lift hearts. Check their visibility on
  both decks and confirm that collected hearts disappear from the pause map.

- v0.21 hardware feedback confirmed the synth score and identified the weapon
  tones as too similar to beeps. Check v0.22 on the built-in speaker for
  clarity during sustained fire, including the incoming shot cue.

- Initial v0.10 hardware feedback was positive, including the rear crank grip.
  Compare the optional front grip with the original on device. Check diagonal
  aim and comfort while holding A, jumping and changing direction.
- Measure frame timing and memory on hardware, especially during explosions.
- Compare movement, aiming, weapons and enemy behaviour with the original
  C++ and Lisp. Restore original timing, attacks and placement where possible.
- Compare the new synth score and [optional local streams](audio.md).
  Check tempo, instrument balance, transitions and loops on device. The [supplied data](../original/data/README.md) omits
  `music/intro.hmi`, `sfx/logo09.wav` and `sfx/ambcave1.wav`.
- Verify the restored Service Lift sensor ambush on hardware. Check ceiling
  pursuit in Cold Storage with both docked and crank controls.
- Check the scripted route after each change. Retain the current map sections
  until the core gameplay runs well.

## Full original maps

- Benchmark a shared background tile set against cropped images on device.
  The nine current backgrounds compile to 43,537 bytes. A trial with 109
  separately dithered 60 × 30 tiles compiled to 14,579 bytes plus 761 bytes
  of raw one-byte indices, before metadata and renderer code. Check seams,
  memory and scrolling speed before switching.
- Load full foreground and background maps with original scroll rates.
  Restore linked objects, doors, platforms, triggers, encounters and exits.
  Verify every route from spawn to exit in the original order.
- Separate custom rooms and encounters from the original campaign.

## Before public release

- Review asset provenance, redistribution permissions and licenses.
- Test on hardware and prepare a sideloadable ZIP and release notes.

## Optional extras last

- Consider difficulty modes, new rush attacks and additional HUD indicators.
- Consider a separate bonus mode for Relay Hall, the Vault and custom fights.
- Consider the 27 Frabs maps after the original campaign.

The hardware movement room has a controller-input regression for lingering on the striped floor until defeat, pressing B to retry with full health, and clearing the strip with one running jump.

The movement-test room passed a player hardware check. Automated routes now verify both upper landings in Pump Gallery and Transfer Hall without health loss.
