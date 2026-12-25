# Abuse for Playdate

A free, independent Playdate adaptation of Crack dot Com’s *Abuse*, maintained by Richard Morrison. The v0.84 demo takes you through Level 01 from the original spawn to the exit. Move with the D-pad and aim independently with the crank.

[Demo page on itch.io](https://unfeasible.itch.io/abuse-1996-for-playdate) · [GitHub releases](https://github.com/richardmorrison/Abuse-Playdate/releases) · [Credits and provenance](CREDITS.md)

![Level 01 combat with the city scrolling behind the foreground](docs/itch-media/v0.84/04-crossfire-parallax.gif)

## Playing the demo

To install v0.84 on hardware, sideload `Abuse-v0.84-Synth.pdx.zip` using [Panic’s sideloading guide](https://help.play.date/games/sideloading/). It appears on the launcher as **Abuse**.

Level 01 has three save stations. Press **Down** at a station to save and **A** at the title to resume. The exit leads into **Lockdown**, a short excerpt of Level 02. Six bonus rooms built for Playdate follow. The upper exit in the last room, Overhead Conveyor, returns you to the title.

| Control | Action |
| --- | --- |
| Left / Right | Move |
| Crank | Aim |
| A | Fire |
| B | Jump |
| Up | Cycle loaded weapons or grab a ladder in the traversal rooms |
| Down | Use a save station, switch, lift, portal or exit |
| Menu | View the map or adjust the crank grip |

Press **A** or **B** to skip the opening logo, scrolling story and credits. At the title, **Up** replays the opening, **Right** starts Lockdown and **Down** opens a separate movement test.

## Building from source

Install Python 3 and the Playdate SDK, then put the SDK’s `bin` directory on your `PATH` so the build can run `pdc`. From the repository root, run these commands in a Python virtual environment.

```sh
python3 -m pip install Pillow lupa
python3 tests/hazards.py
python3 tools/level01.py
```

Open `lab-build/Abuse.pdx` in Playdate Simulator. The hardware ZIP is alongside it in `lab-build/`. The [Level 01 guide](docs/guide.md#level-01-lab) includes a walkthrough and inspection controls.

## Art, sound and credits

One-bit steel panels and dithered shadows give the rooms depth. Bright floor edges mark the player’s route against the darker parallax scenery. The Synth build includes a Playdate synth score and five generated weapon effects. [Background art notes](docs/background-art.md) · [Demo gallery](docs/itch-media/v0.84/gallery.md)

Crack dot Com created *Abuse*. This Lua adaptation uses artwork and level data from the [Abuse_1996 source port](https://github.com/antrad/Abuse_1996/tree/00c5284c233b37574ae4c86a418d3bc297b7ae8a). See [credits and provenance](CREDITS.md) for contributors and licensing details.
