"""Render a locally supplied General MIDI folder into a private Playdate build."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile
import wave

ROOT = Path(__file__).resolve().parents[1]


def import_music(folder, output, ffmpeg=None):
    tracks = {}
    for path in sorted(folder.rglob('*')):
        if not path.is_file() or path.suffix.lower() not in ('.mid', '.midi'):
            continue
        name = path.stem.lower()
        if not re.fullmatch(r'intro|victory|abuse(?:[01][0-9]|2[01])', name):
            print('Unknown cue, skipped', path)
            continue
        with path.open('rb') as source:
            if source.read(4) != b'MThd':
                raise ValueError(f'{path} is not Standard MIDI')
        if name in tracks:
            raise ValueError(f'Duplicate cue {name}. Select one version of the album.')
        tracks[name] = path
    if not tracks:
        raise ValueError('No recognized MIDI tracks found')
    output.mkdir(parents=True, exist_ok=True)
    for name in tracks:
        dest = output / (name+'.wav')
        if dest.exists():
            raise FileExistsError(dest)
    with tempfile.TemporaryDirectory(dir=output.parent) as temp:
        staging = Path(temp)
        renderer = staging/'render'
        subprocess.run(['swiftc', str(ROOT/'tools/render_midi.swift'), '-o', str(renderer)], check=True)
        for name, path in tracks.items():
            wav = staging/(name+'.wav')
            subprocess.run([str(renderer), str(path), str(wav)], check=True)
            with wave.open(str(wav)) as sound:
                assert (sound.getnchannels(), sound.getsampwidth(), sound.getframerate()) == (1, 2, 22050)
                assert sound.getnframes() > 0
            if ffmpeg:
                # Keep WAV as the container. pdc compiles IMA ADPCM to a streaming PDA.
                packed = staging/'packed.wav'
                subprocess.run([ffmpeg, '-nostdin', '-loglevel', 'error', '-i', str(wav),
                                '-c:a', 'adpcm_ima_wav', str(packed)], check=True)
                packed.replace(wav)
        for wav in staging.glob('*.wav'):
            wav.rename(output/wav.name)
    print('Imported', ', '.join(sorted(tracks)))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--output', type=Path, default=ROOT/'source/music')
    parser.add_argument('--ffmpeg', help='FFmpeg executable for optional IMA ADPCM compression')
    args = parser.parse_args()
    import_music(args.folder, args.output, args.ffmpeg)
