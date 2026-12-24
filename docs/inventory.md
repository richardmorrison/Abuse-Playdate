# Original campaign inventory

Run `python3 tools/campaign.py` from the repository root to reproduce the
tables below. This reads the same crop definitions as the converter and
the original numbered SPEC files. It excludes Frabs and the two custom rooms.
Map and crop dimensions are in foreground tiles. In crop counts object origins
inside the full artwork rectangle, including scenery outside playable space.
Links are stored directed records. The total Types cell counts distinct names
across all maps. See the [work estimate](roadmap.md#planning-ranges).

| Level | Map tiles | Crop tiles | Objects | In crop | Links | Types |
|---|---:|---:|---:|---:|---:|---:|
| 00 | 100 × 100 | 20 × 16 | 258 | 28 | 81 | 39 |
| 01 | 100 × 120 | 67 × 30 | 317 | 62 | 426 | 44 |
| 02 | 150 × 150 | 19 × 16 | 346 | 3 | 173 | 43 |
| 03 | 100 × 150 | 18 × 16 | 340 | 35 | 226 | 48 |
| 04 | 110 × 160 | 29 × 16 | 398 | 16 | 256 | 52 |
| 05 | 150 × 150 | 20 × 16 | 410 | 9 | 273 | 44 |
| 06 | 150 × 150 | 17 × 16 | 426 | 18 | 303 | 48 |
| 07 | 105 × 100 | 9 × 16 | 320 | 3 | 265 | 47 |
| 08 | 25 × 350 | 14 × 16 | 455 | 37 | 287 | 46 |
| 09 | 120 × 135 | 21 × 16 | 174 | 9 | 96 | 32 |
| 10 | 100 × 100 | 24 × 16 | 464 | 43 | 321 | 48 |
| 11 | 145 × 180 | 29 × 16 | 740 | 107 | 476 | 51 |
| 12 | 140 × 140 | 21 × 16 | 608 | 13 | 461 | 50 |
| 13 | 150 × 150 | 8 × 16 | 378 | 14 | 556 | 53 |
| 14 | 160 × 125 | 21 × 16 | 1012 | 17 | 402 | 50 |
| 15 | 100 × 100 | 12 × 16 | 366 | 7 | 287 | 55 |
| 16 | 120 × 130 | 14 × 16 | 741 | 21 | 626 | 57 |
| 17 | 150 × 120 | 16 × 16 | 356 | 13 | 162 | 39 |
| 18 | 175 × 120 | 42 × 16 | 345 | 28 | 466 | 46 |
| 19 | 160 × 100 | 29 × 16 | 536 | 7 | 358 | 47 |
| 20 | 150 × 150 | 25 × 16 | 450 | 42 | 675 | 34 |
| 21 | 100 × 100 | 10 × 16 | 136 | 0 | 160 | 25 |
| Total | 368,850 | 8,698 | 9,576 | 532 | 7,336 | 91 |

### Object counts by source type

- `ANT_ROOF` × 955
- `HEALTH` × 895
- `HIDDEN_WALL_2x2` × 694
- `SENSOR` × 657
- `HIDDEN_WALL3` × 451
- `HIDDEN_ANT` × 363
- `BIG_BOMB` × 303
- `BOMB` × 244
- `FLYER` × 234
- `GATE_DELAY` × 228
- `LAVA` × 225
- `TRACK_GUN` × 217
- `CONC_AIR` × 205
- `DEATH_SENSOR` × 201
- `SPRAY_GUN` × 185
- `ANT_CRACK` × 156
- `AMBIENT_SOUND` × 155
- `HIDDEN_WALL4` × 154
- `HIDDEN_WALL2` × 153
- `HIDDEN_WALL_3FLR` × 153
- `ROCKET_ICON2` × 150
- `HIDDEN_WALL1` × 143
- `SWITCH_DOOR` × 121
- `MBULLET_ICON20` × 113
- `RESTART_POSITION` × 103
- `SWITCH_MOVER` × 96
- `HIDDEN_WALL_3WAL` × 96
- `OBJ_MOVER` × 94
- `TELE2` × 93
- `SWITCH_ONCE` × 91
- `SMART_PLAT_SMALL` × 73
- `SWITCH_DIMMER` × 72
- `GRENADE_ICON2` × 67
- `TRAP_DOOR3` × 66
- `ROCKET_ICON5` × 66
- `MARKER` × 63
- `INDICATOR` × 63
- `GATE_AND` × 62
- `GRENADE_ICON10` × 58
- `BOLDER` × 57
- `TRAP_DOOR2` × 55
- `HIDDEN_WALL5` × 54
- `SWITCH` × 52
- `JUGGER` × 52
- `TP_DOOR` × 49
- `FORCE_FIELD` × 47
- `GATE_NOT` × 42
- `FBOMB_ICON1` × 42
- `SPRING` × 40
- `MBULLET_ICON5` × 38
- `LADDER` × 35
- `GATE_OR` × 34
- `PLASMA_ICON20` × 32
- `NEXT_LEVEL` × 31
- `TELE_BEAM` × 31
- `NEXT_LEVEL_TOP` × 31
- `LIGHTIN` × 28
- `PLASMA_ICON50` × 24
- `ROB1` × 23
- `START` × 22
- `GATE_XOR` × 17
- `POWER_FLY` × 16
- `DFRIS_ICON10` × 16
- `TRAIN_MSG` × 15
- `SWITCH_BALL` × 15
- `GREEN_FLYER` × 15
- `WHO` × 14
- `POWER_FAST` × 14
- `LSABER_ICON50` × 14
- `OBJ_HOLDER` × 14
- `PUSHER` × 12
- `BLOCK` × 11
- `POWER_HEALTH` × 10
- `CONC` × 9
- `LIGHTHOLD` × 8
- `HIDDEN_WALL_3TOP` × 8
- `DEATH_RESPAWNER` × 5
- `GATE_PULSE` × 4
- `SMART_PLAT_RED` × 4
- `STEP` × 3
- `LSABER_ICON100` × 3
- `DFRIS_ICON4` × 2
- `BOSS_ANT` × 2
- `POINTER` × 1
- `SMART_PLAT_BIG` × 1
- `FBOMB_ICON5` × 1
- `SWITCH_DELAY` × 1
- `POWER_SNEAKY` × 1
- `END_GAME` × 1
- `HIDDEN_RAMP2` × 1
- `HIDDEN_RAMP1` × 1
