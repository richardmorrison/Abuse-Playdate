# Abuse for Playdate

**Free Playdate demo · v0.84 · Richard Morrison**

Play the first level of Crack dot Com’s *Abuse* with the D-pad to move, the crank to aim, A to fire, and B to jump. Save at stations and use the Playdate menu to open the map. The Level 01 exit leads to Lockdown, a short Level 02 excerpt, followed by six traversal rooms.

**Installing on Playdate.** Use the `Abuse-v0.84-Synth.pdx.zip` release asset with [Panic’s sideloading guide](https://help.play.date/games/sideloading/). The ZIP installs as **Abuse** and uses the same bundle ID as previous demo builds. [Demo on itch.io](https://unfeasible.itch.io/abuse-1996-for-playdate) · [GitHub releases](https://github.com/richardmorrison/Abuse-Playdate/releases) · [Build from source](docs/guide.md#level-01-lab) · [Credits and provenance](CREDITS.md)

![Level 01 gameplay with scrolling foreground and distant scenery](docs/itch-media/v0.84/04-crossfire-parallax.gif)

## About the demo

Level 01 uses reusable one-bit steel bays, shaft uprights and recessed corridor panels. The remaining machinery and distant scenery use dithered shadows and raised metal edges. Local highlights pick out switches, stations, portals and the exit. A thin light edge follows solid floor, slope and wall contours, with a dark border against the steelwork. The original tile map places the materials and the city layer supplies distant parallax. See the [approved Playdate background style](docs/background-art.md).

Lockdown, the six bonus rooms and the movement test share the steel bays and outlined floors and platforms. Ladder rungs, spring teeth, conveyor arrows and hazard stripes mark the traversal mechanics.

The Playdate card credits Richard Morrison for the adaptation. The launcher card, animated icon, wrapping paper, studio plaque and title artwork share the level’s shaded-steel palette. The Crack dot Com logo opens the demo, followed by the scrolling story and credits. Press A or B to skip to the title, or Up at the title to replay the opening.

Press Right at the title to try those rooms directly, or Down for the movement test. The planned itch.io release is free with payments disabled. Player feedback will guide whether development continues beyond the demo.

[Demo controls and build guide](docs/guide.md) · [itch.io page draft](docs/itch-demo.md) · [screenshots and credits](docs/itch-media/v0.84/gallery.md)

## Earlier campaign prototype

**v0.43 · 24-sector prototype · Lua** · [Build and play](docs/guide.md) · [Roadmap](docs/roadmap.md)

Run and jump with the D-pad and B while aiming independently with the crank.
This project adapts parts of Crack dot Com’s *Abuse* for the Playdate’s 400 × 240
monochrome screen. The 24 sectors include short playable sections from all 22 numbered
maps (including the trainer), plus two custom rooms. These are selected
areas with new encounters. Full original layouts, scripted events and
the separate 27 Frabs maps are outside this build.

| Sector | Objective |
| --- | --- |
| 01 · Service lift | Explore two floors of the original first level, restore power and open the security gate. |
| 02 · Relay Hall | Cross three raised decks while fighting ground enemies and rocket-firing flyers. |
| 03 · Security Grid | Shoot three overhead power nodes to deactivate the barriers and clear six guards. |
| 04–23 · Intake to Antechamber | Fight through 20 new rooms, disable gates and jump over live spikes. |
| 24 · The Vault | Dodge the Warden’s shots and attack when its shield drops. |

## Hardware movement test

Press **Right** on the title screen to start the playable Lockdown excerpt directly, using your current Level 01 checkpoint loadout when available. Press **Down** to enter the movement-test room.
You can also walk left from the Lockdown entrance and press **Down** at the prompt.
Moving right takes you past a ladder and landing, a spring pad, a belt that pushes
right, and a striped damage zone. Use Up to grab the ladder, B to jump off, and
Left to walk against the belt. Walk into the stripe to test damage or jump across.
Beyond the stripe, run right across the second spring to reach the upper walkway. Jump between its two platforms or drop to the lower passage. A ladder at the far edge of the second platform leads back down. Stop at the rails and press Down. Both paths meet at the exit. The route test also walks off the first platform and reaches the exit underneath the second platform. The pause map shows the platforms, ladders, springs, belt direction and striped damage zone.
The exit returns to the title. **Restart sector** resets the test room.

## Level 01 Lab · playable from spawn to exit

The [Level 01 build](docs/guide.md#level-01-lab) starts at the original
spawn on the complete 3,000 × 1,800 foreground. Shoot through the right
wall for grenades, then head left to Station 1. **Down** saves at a console,
operates switches, rides lifts and activates the exit. The Lab uses its
own save. Station saves remember the height of triggered supply drops. Pressing Down writes the checkpoint immediately. Station saves verify every stored field before confirming success. Sideloading this test build updates **Abuse** and replaces the
24-sector campaign executable. Campaign progress uses a separate save key.
The sideload includes the shaded-steel launcher card, icons, animations and wrapping paper.
Electric pads fade the player during transfer. Destroyed boulders release
five fragments that explode on landing.

Automated startup tests reopen each of the three station saves in a fresh Lua runtime.

The scripted route reaches the exit both continuously and after reloading
at each of the three stations. It checks both lifts, the collapsing floor,
the delayed shaft hatch, the teleporters and the timed doors. The build
includes ant encounters, 16 spray guns, five boulders, health pickups and
all four Level 01 weapon types. Choose **Mode → Inspect** from the system
menu to explore with the free cursor.

Level 01 inherits the campaign crank grip until you choose a Level 01 grip.

The Lab now scrolls the original background at one eighth of the camera
speed and plays the campaign synth score. Open the system menu for the map
and **Aim right** grip setting. The [build guide](docs/guide.md#level-01-lab)
explains how to install `Abuse-v0.84-Synth.pdx.zip`.

Ants deal melee damage during dives. Solid cover blocks boulder contact damage. Boulder and fragment hits can push the player sideways until blocked.

The sideload includes a quick-start guide and upstream author and license notices in the bundle’s docs folder.

The Level 01 and Lockdown pause maps use the same outlined crosshair for your position. Lockdown also shows the remaining gate count.

The exit shows **Level 01 complete**. Press B to revisit your latest checkpoint. After one second, the existing Lockdown sector opens as a Level 02 preview with the player’s weapons and ammunition. Up cycles AUTO and loaded launchers in the preview, including with the crank docked. Restart sector restores the entry loadout. Clear the gate and remaining hostiles to enter Pump Gallery, then Transfer Hall, Return Belt, Signal Loft, Breaker Room and Overhead Conveyor. These six original Playdate traversal rooms carry health and gear forward. The Overhead Conveyor upper exit plays the victory cue. The demo returns automatically to its start screen, where A resumes your checkpoint. The synth score switches from the Level 01 loop to the victory cue at the exit. Revisiting a checkpoint resumes the Level 01 music. A playable destination selects its own numbered cue on entry.

This is a traversal build. Enemy movement, collision and checkpoint state
are approximations. Full Level 02 coverage and soundscape tuning remain open. A hardware playthrough reached the exit and confirmed that B returns to the last checkpoint.

## Level 01 switch doors in v0.43

The Service Lift POWER panel uses four original switch frames. Press Down
at the panel and watch the indicator move. Reduce Flashing holds a steady
image for each state.

The five original switch doors sit above this playable section. Isolated
tests cover the [two-switch door](original/data/lisp/switch.lsp) that opens
when exactly one switch is on, plus four doors that open in sequence.
Their [pulse and delay gates](original/data/lisp/gates.lsp) start opening
the doors on ticks 32, 63, 94 and 125 in the continuous sensor test.
The six door frames and their blocking states are ready for the upper rooms.

## Level 01 trapdoors in v0.42

Ride the Service Lift in either direction to see the shaft hatch open and
close using the seven original frames. The lift still carries the player
and supports walkers. Its controls and travel time are unchanged.

The [level reader](tools/level_objects.py) now follows all four trapdoors
back to the [one-use switch](original/data/lisp/switch.lsp#L29).
That switch sits 570 pixels above the playable section. An isolated test
presses it, checks the three nearby doors and follows the two delay gates
to the shaft. It also checks when the original frames stop blocking passage.
Connecting that switch to the playable shaft awaits the upper rooms.

## Ant attacks in v0.41

Walking into an ant or brushing past a flyer no longer costs health.
Watch for the ant’s dive pose, including during a running leap. Its
forward attack deals 3 HP on Medium without pushing you. A nearby ant
can still pounce when a wall is behind you.

The [converter](tools/contact.py) reads the dive’s base damage of 4 and
its attack outline from `ant.spe`, plus 21 player outlines from `cop.spe`.
The game checks the edges against the current player pose using the
[original collision approach](original/src/level.cpp#L423). Closed gates
still block the hit. On hardware, try jumping over a dive in both directions.

## Health and combat in v0.40

You start each sector with 100 HP. The five bars each hold 20 HP, and the
number beside them gives the exact total. A [heart](original/data/lisp/powerup.lsp#L12)
restores up to 15 HP under the original [Medium rules](original/data/lisp/people.lsp#L53).
At full health you can leave it for the return trip.

A [standard ant shot](original/src/cop.cpp#L941) costs 3 HP and pushes
according to its angle. Flyer rockets cost up to 11 HP at the blast centre.
Both use the [original damage multiplier](original/data/lisp/people.lsp#L329).
The port still gives 32 frames of protection after a hit. Floor
strips and custom Vault bolts use a provisional 15 HP per hit.

## Flyer rocket knockback in v0.39

In Relay Hall, a rocket exploding near your feet can lift you off the
deck. A hit during a jump can slow your climb. The port calculates the
[push on each axis](original/src/level.cpp#L3018) and applies the
[player’s half-strength response](original/data/lisp/people.lsp#L355).
The Playdate version still uses five health segments and its own movement
timing. Try taking a hit near a ledge and steering back onto the deck.

## Weapons and sector saves in v0.38

Relay Hall now [equips a new weapon on pickup](original/data/lisp/weapons.lsp#L161).
If you were holding A, release and press again to fire it. Refills keep
your selection. When you run dry, the [original priority order](original/src/view.cpp#L71)
favours rockets, then grenades, then AUTO. FIRE stays available for manual selection.

Clear a sector to carry your weapon and ammunition forward. Retry or
relaunch to restore the supplies you had on entry. Replaying a sector
updates the next sector’s inventory and preserves later unlocks.
Old saves keep their starting kits until you replay the preceding sector.

For a hardware check, carry FIRE into Security Grid, spend it, then restart
the sector. You should have one firebomb again. In the custom Vault fight,
time explosives for an open shield. Each firebomb can hit the Warden once.

## Rocket interception and firebomb movement in v0.37

Player rockets now have [four health points](original/data/lisp/weapons.lsp#L414).
A direct ant shot or flyer rocket detonates one. Nearby flyer blasts can
also damage it. Your own explosion spares you, but an incoming rocket can
still hurt you if it explodes close by. Solid cover blocks blast damage.

FIRE now follows an arc and slows after landing. The Playdate version
splits the [original gravity](original/src/objects.cpp#L920) and
[ground braking](original/src/ability.cpp#L47) over two display frames.
The trail stops at a wall, when horizontal motion runs out after the
initial three ticks, or after 20 ticks. Try aiming slightly upward across
a flat stretch of Relay Hall.

## Player rockets and firebombs in v0.36

In **Relay Hall**, walk along the floor after the first raised deck for two
rockets and after the second for one firebomb. Empty slots are skipped when cycling weapons.

RKT picks the [nearest target in range](original/src/cop.cpp#L385) at launch
and flies straight without a clear lock. The [original guidance](original/data/lisp/weapons.lsp#L356)
limits turning to 23 degrees per 15 Hz tick. FIRE leaves a damaging trail
for up to 20 ticks or until it meets a wall. Both use the original gun
poses and pickup art. Player rockets have their own 32 directional frames.

These test pickups are confined to the custom room. The prototype uses
existing weapon sounds unless [local samples](docs/audio.md) are installed.

## Grenade launcher in v0.35

In Relay Hall, walk over the pack before the first raised deck. It gives
ten grenades and equips **GREN** on first pickup. Aim above a group and press A. A grenade bursts on impact
and leaves its owner unharmed. Keep a few rounds for later sectors.

The [launch speed and inherited movement](original/data/lisp/guns.lsp#L70),
[six-tick reload](original/src/cop.cpp#L307), [eight spin frames and blast](original/data/lisp/weapons.lsp#L28)
come from the source. The Playdate version checks the flight path in small
steps and blocks blast damage through solid cover. GREN uses the original
launcher poses already used for SCATTER. Two existing effect samples stand
in for the [optional throw and explosion recordings](docs/audio.md).

The pack is a temporary placement in the custom room. Level 01 contains
eleven grenade packs, all outside the current Service Lift crop.

## Long March ambush in v0.34

In Sector 20, look back at the second gate. Five green flyers deploy from
the ceiling behind you. They are protected while hanging and unfolding.
Once airborne they turn, pursue and fire rockets in pairs.

The converter reads the five Level 18 spawn records, their link to sensor 87
and their saved attack settings. The [original animation sequences](original/data/lisp/flyer.lsp#L155)
include 12 deployment frames, seven flight frames, seven turns and a hit
pose. The separate sprite table loads only for Long March.

The flyers keep their original horizontal positions. Their hanging frames
align with the cropped ceiling. The camera shows more space behind the
player near the trigger. Nine prototype ants remain in their existing slots.

## Bulkhead and rocket blasts in v0.33

Sector 18 now uses the four Level 16 flyers linked to sensor 392. The
entrance is inside its detection area. The flyers become vulnerable after
seven wake-up frames. Their saved settings specify single rockets with a
60-tick delay. The prototype gate moved 16 pixels left so it fits between
the original spawn positions. The flyers descend 14 pixels during activation
to clear the cropped ceiling.

A rocket that hits a player or an active ant now bursts. Nearby ants take
damage using the [original distance falloff](original/src/level.cpp#L3018)
and [25-pixel blast radius](original/data/lisp/ant.lsp#L63). Flyers are
immune to other flyers' rockets. Wall impacts produce sparks. The Playdate
build also checks for solid cover.

## Flyer combat in v0.32

Flyers now accelerate toward you and try to hover 50–70 pixels overhead.
They lead your movement and fire two straight rockets. Change direction
after launch or jump across their path. A closed gate blocks their aim
and stops rockets already in flight.

The [original flyer logic](original/data/lisp/flyer.lsp) supplies the flight
limits, turn and damage poses, burst delays and 20 HP (four AUTO hits).
The converter extracts all 12 flight frames, six turns, five smoke frames,
one flinch and [32 rocket angles](original/data/lisp/ant.lsp#L88).
Destroyed flyers explode in midair. Reduce Flashing limits this to one
dimmed blast.

Outside Bulkhead and Long March the slices use hand-placed airborne starts. Movement
remains predictable without random drift. Rockets use the original medium
speed.

## Entrance force fields in v0.31

Walk right from the Service Lift start and turn back just before the first
ambush. Three short fields switch on behind you. They push you back without
taking health. Shots pass through. The pause map shows active fields.

The converter follows the original Level 01 links from three FORCE_FIELD
objects through two GATE_DELAY objects to sensor 177. It reads the six-tick
delays from the saved Lisp variables. The game runs this circuit at 15 Hz
using the [sensor](original/src/sensor.cpp), [gate](original/data/lisp/gates.lsp)
and [pushback](original/data/lisp/doors.lsp#L79) rules. Reduce Flashing
keeps the field pattern still.

## Combat and interactions in v0.30

- Hits push the player up to ten pixels over four frames. Walls and gates
  stop the push. Fatal hits use twelve original frames from `art/cop.spe`
  for the [normal death sequence](original/data/lisp/people.lsp#L27).
  B retries immediately, even while the animation is playing.
- Ground ants take four AUTO hits, using the [20 health](original/data/lisp/ant.lsp#L474)
  to [5 damage](original/src/cop.cpp#L941) ratio. RAIL and SCATTER now fire
  from their visible barrels and check for obstacles on the way there.
- A ground ant with a clear landing area can leap toward you from a distance.
  Nearby ants, low obstacles and closed barriers can prevent the jump.
- In Service Lift, walk right from the lower landing. The [linked sensor](original/src/sensor.cpp#L28)
  releases four AUTO packs that [fall to the floor](original/data/lisp/weapons.lsp#L174).
  Stand beside POWER and press Down. Spike hits push you away from the strip.

The Playdate build retains a fixed recovery window and
two custom weapons. Knockback, death trajectories and leap timing are tuned
for this build. See [remaining gameplay work](docs/roadmap.md#current-work).

## Hit reactions and cover in v0.29

The player now uses the two full-body [flinch poses](original/data/lisp/people.lsp#L632)
from `art/cop.spe`. Each lasts eight Playdate frames during play. The poses
alternate for repeatable tests. The original chooses randomly. Movement,
aim and fire remain active. Reduce Flashing keeps the player visible during
recovery. Protection lasts 32 frames.

Close attacks and player shots now check solid terrain between attacker or
impact and target. This covers both sides of a security barrier, even when
an enemy's hit area extends through it.

## Corridor pickups and campaign planning in v0.28

Switchyard has two original hearts, Conduit has six and Choke Point has two.
Jump for the higher hearts. Full health preserves unused pickups. The pause
map tracks the remaining stacks. These corridors contain no original AUTO
packs, so the firing rate stays unchanged.

The [remaining work estimate](docs/roadmap.md#planning-ranges) separates
prototype testing from full campaign conversion. The [map inventory](docs/inventory.md)
lists object and link counts for each numbered map.

## Service Lift ammunition in v0.27

The lower passage contains four 20-round AUTO packs. Their positions
come from `level01.spe` and their sprite from `art/chars/ammo.spe`. The
HUD shows rounds remaining. Small squares on the pause map mark unused packs.

AUTO starts empty and can always fire. At 30 fps it fires three shots per
second empty and five with ammunition, following [laser_ufun](original/src/cop.cpp#L263).
This applies to Service Lift only. Later sectors keep the loaded rate until
their supply placements are restored.

## Weapon sound options in v0.26

Press **Down** on the title screen, then **A** to preview AUTO or **B** to
return. Enhanced sounds are the default. With the [optional original
sample](docs/audio.md) installed, Left or Right switches AUTO and ant fire
between Enhanced and Original. The choice is saved alongside crank grip.

## Service Lift health in v0.25

Four hearts upstairs and two below replace the temporary kit. The converter
reads the six HEALTH positions from the playable section of `level01.spe`
and the heart sprite from `art/ball.spe`. The original base heal of 20 becomes 15 on Medium. Full health leaves the
heart in place. The pause map shows a plus for each remaining heart.

## Ceiling pursuit in v0.24

In rooms such as Cold Storage and Conduit, an ant that survives a distant
hit can jump to a low ceiling, crawl toward you and fire downwards. Move
underneath it to force a drop. With the crank docked, you can also fire
diagonally or wait for it to land.

The converter reads the foreground tiles along the top of each short
corridor. Ants attach only where solid tiles exist. The original jump,
walk and firing poses follow [the desktop behaviour](original/src/ant.cpp#L361).
The three-second limit and predictable drop are Playdate adjustments.

## Service Lift ceiling ambush in v0.23

The four hanging ants in the opening corridor come from the original
`level01.spe` object list. The [converter](tools/level_objects.py) follows
their links to the sensor and reads the activation area. Walk underneath
them and watch behind you. A well-timed RAIL shot can clear the group
as they land. The group replaces two prototype guards. Seven other
enemies in this sector still use prototype placements.

## Weapon sounds in v0.22

AUTO has a short crack and bolt click. RAIL sweeps down in pitch after
the initial impact. SCATTER has a layered blast and a two-part pump sound.
A rising sweep distinguishes incoming ant shots. Changing weapons makes
a mechanical click. The music and combat timing are unchanged.

These are [new synthesized effects](tools/weapon_audio.py) generated offline
and loaded as short samples. The original game recordings remain optional.

## Ant fire and dodging in v0.21

At medium range, ground ants can stop, raise their weapon and fire. Watch
for the outlined shot, then jump or move behind cover. They aim ahead of
movement at launch. Once fired, the shot travels straight. Closed gates and
security barriers stop enemy fire.

The [original AI](original/src/ant.cpp#L106) and
[weapon poses](original/data/lisp/ant.lsp#L498) guide this behaviour.
For Playdate, the seven poses give just under half a second of warning.
The firing schedule is staggered, and a surviving ant can make one short
forward dodge after a hit if it has space. Other ceiling heights and the original
random attack selection remain outstanding.

## Ant pounce in v0.20

Watch for the ant crouching on a clear stretch of floor. It commits to a
direction before it dives, so you can jump over it or shoot during the
wind-up. The crouch and dive use the [original poses](original/data/lisp/ant.lsp#L492).

The [desktop attack](original/src/ant.cpp#L323) uses a random trigger.
Here, ants check at staggered intervals. The ten-frame warning and short
recovery after landing are Playdate timing choices. The standard hardware
build uses the four-voice synth score.

## Original Playdate score in v0.19

The [new score](source/score.lua) uses four Playdate synth voices for bass,
melody, sustained harmony and percussion. Fifteen newly written cues cover
the opening, gameplay and victory. Longer stages share cues. The score uses
no MIDI transcription or sampled music. Timing follows the 30 fps update loop.


The standard build has synthesized effects for weapons, movement, damage,
enemy deaths, machinery, pickups and explosions. Separate voices now let
weapon fire overlap other cues.

The [local audio guide](docs/audio.md) covers optional General MIDI conversion
on macOS and original WAV effects. Imported music follows the numbered source map,
including the [C++ fallback to an earlier track](original/src/level.cpp#L1476).
Both builds need hardware checks for volume balance and performance.

## Original studio opening in v0.17

![Crack dot Com studio artwork](source/studio.png)

The launcher opens on the original Crack dot Com artwork. The two-second
sequence follows the [original fade timing](original/src/game.cpp#L1228).
Reduce Flashing keeps the logo still. Press **A or B** during the logo or
the crawl to go straight to sector selection. Replaying the story with
**Up** starts at the first paragraph.

## Opening story and title screen in v0.16

![Abuse title artwork](source/title.png)

Launch the game to watch the original [English opening story](original/data/lisp/english.lsp#L374)
scroll over the prison artwork and animated smoke. The crawl lasts about
50 seconds at 30 fps. **A or B** skips to the title. **Up** on the title
screen replays the story and keeps your sector selection.

The new title combines the higher-resolution figure with the original
block lettering, using the full screen width. The intro uses the original
bitmap font at twice its native size. Reduce Flashing holds the smoke still.
The new score accompanies the intro. The [original data package](original/data/README.md)
omits the music and sound effects.

## Playdate launcher in v0.15

![Abuse launcher card](source/launcher/card.png) ![Ant icon](source/launcher/icon.png)

The launcher now shows **Abuse**. Select the card to see a glint travel
across the armour, or switch to list view for the running ant. Press A to
open the card and reveal the opening scene. The game keeps its
existing bundle ID, sector progress and control preferences.

![Wrapping paper before the system adds its ribbon](source/launcher/wrapping-pattern.png)

The wrapping pattern appears on newly wrapped downloads. To preview it
without removing an existing installation, open the build in Playdate
Simulator and choose **Playdate → Wrap Current Game**.

## Enemy movement in v0.14

Ground ants can jump onto low steps in Service Lift and the raised decks
in Relay Hall. They use the [original dive pose](original/data/lisp/ant.lsp#L496)
and check for a landing surface and headroom before jumping. The jump height
is tuned to the 15 and 30 pixel ledges in these sections. Closed gates still
block pursuit. To try it, climb onto the first raised deck and wait near its edge.

## AUTO in v0.13

AUTO now uses the [original loaded firing interval](original/src/cop.cpp#L265)
of five rounds per second at the target frame rate. Tracers start at the gun,
accelerate over [six physics ticks](original/src/cop.cpp#L904) and travel
173 pixels beyond the muzzle. Shots check for walls and close targets between
the player and the barrel. See v0.27 for the empty firing rate in Service Lift.

In Sector 1, hold fire and let the guards approach before jumping. Try this
again when you return to the upper lift landing.

## Crank grip in v0.12

The original grip remains the default. Point the crank away from you to aim
right. If you prefer to hold it toward you, press **B on the title screen**
to flip horizontal aim. Press B again to switch back. The title screen shows
which direction aims right. The game saves the choice separately from sector
unlocks. Vertical aim, docked controls and the jump button stay the same.

**Rear grip tip.** With the crank pointing behind the console, rest the handle
between your right ring finger and little finger. Steer with those fingers
while your right thumb works A and B. Your left hand stays on the D-pad.

## Movement and muzzle flashes in v0.11

The player and ground enemies now start their own strides when they move.
A blocked player returns to idle and stationary ants use the [original stopped pose](original/data/lisp/ant.lsp#L490).
Flashes follow each torso pose using the [24 original aiming offsets](original/src/cop.cpp#L38).
AUTO and SCATTER use the small weapon table. RAIL uses the large table to
fit its sprite. These adjustments leave projectile paths and combat timing unchanged.

## Player animation in v0.10

The player now uses the [original idle, falling and landing poses](original/data/lisp/people.lsp#L602).
Standing still cycles through six frames. Landing in place plays three frames,
while a running landing goes straight into the stride. The torso follows the
height of each pose using the [original alignment rule](original/src/cop.cpp#L761).
The animations use the Playdate walk cycle cadence. Jump physics and controls are unchanged.

## Original backgrounds in v0.9

The [original renderer](original/src/game.cpp#L775) scrolls a map of 60 × 30
background images behind 30 × 15 foreground tiles. The converter reads both
maps and the original horizontal and vertical scroll ratios. Nine sections
have visible background artwork. Lua draws those layers separately, preserving
the original map offset even when a section starts halfway through a level.
The remaining sections need no separate background image.

The current build prepares cropped images offline. A shared tile set looks
promising for full levels. See the [size comparison and roadmap](docs/roadmap.md).

## Fidelity and Playdate controls

The art and numbered map sections come from Abuse. Monochrome conversion,
crank aiming, docked controls and the pause map adapt them for Playdate.
Movement, enemy behaviour and weapon timing are Lua approximations.
The sector progression, encounters, Relay Hall and Vault are custom.
Restoring original behaviour takes priority over adding features.

## Sector selection and map

Press **A** on the title screen to start at the furthest unlocked sector.
Use **Left / Right** to replay an earlier sector. The game saves each unlock
locally when you clear a sector. Replaying a room keeps your unlocks.
Choose **Sector select** in the system menu to return to the title screen.

Press **Menu** during play for a map of the current sector. The triangle
marks your position, the flag marks the exit or boss, and the line below
the map shows your current objective.

See the [sector guide](docs/guide.md#sector-guide) for source maps and objectives.

## Weapons

Tap **Up** with the crank undocked away from a lift landing, or choose
**Swap weapon** in the system menu. Hold **A** to fire. The line below
the weapon name shrinks until the next shot is ready.

| Weapon | Best use |
| --- | --- |
| AUTO | Keep firing as you move through corridors. |
| RAIL | Line up several enemies and pierce them with one shot. |
| SCATTER | Catch a turning flyer or hit a nearby target with several of five pellets. |
| GREN | In Relay Hall, lob a grenade into a group or over a low step. |
| RKT | Fire near a visible target to guide a rocket toward it. |
| FIRE | Aim along an open lane to hit several enemies. |

Dynamic lights follow the player,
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
   poses and sections of the [numbered levels](original/data/levels).
2. **Prepare the artwork offline.** The converter dithers scenery, outlines
   sprites for contrast and exports monochrome images and collision grids.
   Relay Hall and the Vault use new layouts built from the original tiles.
3. **Rebuild gameplay in Lua.** The [Playdate runtime](source/main.lua)
   handles movement, crank aiming, combat, lifts, switches, checkpoints and
   synthesized sound. The original C++ engine and Lisp scripts remain in the
   desktop project. The Playdate build runs independently of SDL.
4. **Test the route.** [Gameplay tests](tests/test.py) exercise all 24
   sectors with scripted inputs. The v0.8 route also passed in Playdate
   Simulator with SDK 3.1.2. The v0.10 build played well in an initial
   hardware test. The v0.43 route passed scripted tests with both crank grips.
   v0.21 hardware feedback was positive on gameplay and music. Check the
   new weapon mix on the console speaker and headphones.

See the [Playdate guide](docs/guide.md) for controls, packaging, asset
regeneration, tests and known limitations. Hardware feedback is particularly
useful for crank comfort, visibility during scrolling and slowdowns in combat.
Please include the build version, sector and steps to reproduce any issue.

Original game and data credits are in [CREDITS](CREDITS.md) and [COPYING](COPYING).
The Playdate prototype uses new synth music and effects. The original soundtrack is excluded from Git.
