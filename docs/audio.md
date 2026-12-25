# Local Playdate audio

The supplied [data notes](../original/data/README.md) explain why the base
game audio is absent. Files in `source/music/` and `source/sfx/` stay out
of Git but **are included in any PDX built from that source directory**.
Keep audio builds private unless you have permission to redistribute the files.

## Weapon effects

Enhanced is the default even when `source/sfx/zap2.wav` is present.
After building with that recording, press Down on the title screen and
use Left or Right to switch. A previews AUTO. B returns. The setting only
affects AUTO and ant fire. Builds without the sample use Enhanced automatically.

Run `python3 tools/weapon_audio.py` to regenerate the five mono, 22,050 Hz
PCM files in `source/weapons`. The full converter also runs this step.
All five sounds come from seeded filtered noise, short frequency sweeps and
envelopes. No recordings are needed. Each has its own sample player.
The files total about 63 KiB of PCM. Test the balance of a held AUTO burst
against the synth score, and listen for the upward enemy shot during combat.

## Built-in synth score

The default game plays [15 original cues](../source/score.lua) using two triangle
voices, a sine voice and a noise voice. The melody, harmony and rhythms are
authored independently of the MIDI files. At the target refresh rate the
sixteenth notes span four, five or six frames. The two-pass arrangements loop
after sixteen bars, except for the eight-bar victory ending. A frame-rate drop
can slow the pulse. Check combat, explosions and menu transitions on hardware.

## Optional local music

The [community MIDI pack](https://www.moddb.com/games/abuse/downloads/abuse-midi-music)
is described by its uploader as an HMI conversion. All 14 entries in the supplied pack rendered locally. Their instrument balance and fidelity to the DOS game remain unverified. Use extracted Standard MIDI files you are entitled to use.
Changing a filename extension does not convert HMI data.

On macOS with Swift, Python 3 and the Playdate SDK installed, run from the repo root.

```sh
python3 tools/import_music.py "/path/to/extracted MIDI folder" --ffmpeg ffmpeg
pdc source AbuseLocal.pdx
```

The converter accepts `intro`, `victory` and `abuse00` through `abuse21`
with .mid or .midi extensions, ignoring case. It skips unknown names and
rejects duplicates or existing outputs. Check names against the original
cue list before renaming files. The Mac General MIDI instrument renders mono
22,050 Hz 16-bit PCM WAVs. With FFmpeg installed, the command above encodes
these to IMA ADPCM (about 0.66 MB per minute). Omit the FFmpeg flag for
uncompressed PCM (about 2.65 MB per minute). The sound depends on
the instrument bank. Compare the result with the game before assuming a
match. The converter uses each sequence's declared duration for the loop.

The runtime streams one track at a time. The [intro](../original/src/game.cpp#L1209)
loops through the title screen and [victory](../original/src/endgame.cpp#L505)
plays once. [Level selection](../original/src/level.cpp#L1476) uses the source
map number and searches lower numbers for the nearest available track.
For example, sector 3 uses level04 and tries abuse04 first. The older Lisp
table is disabled in this source port. Relay Hall and the Vault have no
original map cue, so they use the new synth score. Missing or unplayable streams also fall back to the synth score.

## Optional samples

Put original WAVs with these lowercase filenames directly in `source/sfx/`
before compiling. See the [original sound definitions](../original/data/lisp/sfx.lsp).

| File | Event |
| --- | --- |
| logo09.wav | Developer logo |
| ambcave1.wav | Story ambience, stops on skip or completion |
| zap2.wav | AUTO and ranged ant shots |
| plpain01.wav | Player hit |
| pldeth02.wav | Fatal hit, otherwise uses the player hit cue |
| ammo01.wav | Ammo pickup, silent if absent |
| rocket02.wav | Player rocket launch, otherwise uses RAIL |
| firebmb1.wav | Firebomb launch, otherwise uses SCATTER |
| throw01.wav | Grenade launch, otherwise uses the weapon swap click |
| grenad01.wav | Grenade or player rocket explosion, otherwise uses the SCATTER sample |
| health01.wav | Heart pickup |
| switch01.wav | Power switch |
| aslash01.wav | Ground ant pounce |
| adie05.wav | Ground ant death |

Missing samples keep the synthesized gameplay cues. The logo and crawl use the score without the optional studio and ambience samples. The WAVs in the add-on directories are
separate mod assets and are not automatically imported.
