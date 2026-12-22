# Local Playdate audio

The supplied [data notes](../original/data/README.md) explain why the base
game audio is absent. Files in `source/music/` and `source/sfx/` stay out
of Git but **are included in any PDX built from that source directory**.
Keep audio builds private unless you have permission to redistribute the files.

## Music

The [community MIDI pack](https://www.moddb.com/games/abuse/downloads/abuse-midi-music)
is described by its uploader as an HMI conversion. Its contents have not been
verified here. Use extracted Standard MIDI files you are entitled to use.
Changing a filename extension does not convert HMI data.

On macOS with Swift, Python 3 and the Playdate SDK installed, run from the repo root.

```sh
python3 tools/import_music.py "/path/to/extracted MIDI folder"
pdc source AbuseLocal.pdx
```

The converter accepts `intro`, `victory` and `abuse00` through `abuse21`
with .mid or .midi extensions, ignoring case. It skips unknown names and
rejects duplicates or existing outputs. Check names against the original
cue list before renaming files. The Mac General MIDI instrument renders mono
22,050 Hz 16-bit PCM WAVs, about 2.65 MB per minute. The sound depends on
the instrument bank. Compare the result with the game before assuming a
match. The converter uses each sequence's declared duration for the loop.

The runtime streams one track at a time. The [intro](../original/src/game.cpp#L1209)
loops through the title screen and [victory](../original/src/endgame.cpp#L505)
plays once. [Level selection](../original/src/level.cpp#L1476) uses the source
map number and searches lower numbers for the nearest available track.
For example, sector 3 uses level04 and tries abuse04 first. The older Lisp
table is disabled in this source port. Relay Hall and the Vault have no
original map cue, so their gameplay stays silent apart from effects.

## Optional samples

Put original WAVs with these lowercase filenames directly in `source/sfx/`
before compiling. See the [original sound definitions](../original/data/lisp/sfx.lsp).

| File | Event |
| --- | --- |
| logo09.wav | Developer logo |
| ambcave1.wav | Story ambience, stops on skip or completion |
| zap2.wav | AUTO shot |
| plpain01.wav | Player hit |
| health01.wav | Health kit |
| switch01.wav | Power switch |
| adie05.wav | Ground ant death |

Missing samples keep the synthesized gameplay cues. The logo and crawl
have no synthesized replacement. The WAVs in the add-on directories are
separate mod assets and are not automatically imported.
