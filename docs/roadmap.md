# Playdate development

The priority is to preserve the original game. Change controls and presentation
where the handheld needs it. Keep new features at the end unless they are
essential to play, correctness or hardware performance.

## Current work

- v0.27 restores Service Lift AUTO ammunition. Check the opening fight with an empty counter and the visibility of packs above the lower deck.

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
