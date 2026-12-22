"""Build original, deterministic weapon effects without external recordings."""
from math import exp, sin, tanh, tau
from random import Random
import struct
import wave

RATE = 22050


class Sound:
    def __init__(self, seconds, seed):
        self.data = [0.0] * round(seconds * RATE)
        self.noise = Random(seed)

    def burst(self, start, gain, decay, low, high):
        """Difference of two low-pass filters, excited by white noise."""
        slow, fast = 1-exp(-tau*low/RATE), 1-exp(-tau*high/RATE)
        a = b = 0
        offset = round(start*RATE)
        for i in range(offset, min(len(self.data), offset+round(7*decay*RATE))):
            x = self.noise.uniform(-1, 1)
            a += slow*(x-a)
            b += fast*(x-b)
            self.data[i] += gain*(b-a)*exp(-(i-offset)/(decay*RATE))

    def sweep(self, start, gain, decay, initial, final, fall):
        offset = round(start*RATE)
        for i in range(offset, len(self.data)):
            t = (i-offset)/RATE
            phase = final*t + (initial-final)*fall*(1-exp(-t/fall))
            self.data[i] += gain*sin(tau*phase)*exp(-t/decay)

    def bolt(self, start, gain):
        self.burst(start, gain*2, .007, 950, 6900)
        self.sweep(start, gain*.35, .011, 1930, 1460, .002)
        self.burst(start+.018, gain*1.7, .012, 460, 3100)
        self.sweep(start+.018, gain*.6, .009, 770, 375, .004)

    def write(self, path):
        # Roll off sub-bass and soften peaks before a short, click-free fade.
        pcm = bytearray()
        dc = 0
        for i, x in enumerate(self.data):
            dc += .022*(x-dc)
            edge = min(1, i/6, (len(self.data)-1-i)/200)
            pcm.extend(struct.pack('<h', round(29000*edge*tanh(x-dc))))
        with wave.open(str(path), 'wb') as file:
            file.setparams((1, 2, RATE, 0, 'NONE', 'NONE'))
            file.writeframes(pcm)


def build_weapons(out):
    dest = out/'weapons'
    dest.mkdir(exist_ok=True)
    auto = Sound(.178, 11)
    auto.burst(0, 2.2, .012, 1100, 7800)
    auto.burst(.002, 3.4, .033, 230, 2300)
    auto.sweep(0, .85, .025, 1150, 148, .005)
    auto.sweep(.002, .42, .033, 540, 258, .009)
    auto.bolt(.072, .26)
    auto.write(dest/'auto.wav')

    rail = Sound(.420, 12)
    rail.burst(0, 2.5, .016, 650, 7200)
    rail.sweep(0, .96, .049, 690, 117, .008)
    for pitch in (1, 1.028, 1.51):
        rail.sweep(.003, .29, .069, 3800*pitch, 270*pitch, .031)
    rail.burst(.016, 1.3, .083, 360, 2300)
    rail.burst(.093, .55, .067, 1200, 4800)
    rail.write(dest/'rail.wav')

    scatter = Sound(.512, 13)
    for t in (0, .005, .013, .022):
        scatter.burst(t, 1.65, .033, 440, 5700)
        scatter.burst(t, 2.25, .056, 130, 1200)
    scatter.sweep(0, 1.1, .063, 530, 98, .013)
    scatter.sweep(.011, .44, .046, 420, 207, .017)
    scatter.bolt(.235, .60)
    scatter.burst(.26, .44, .033, 490, 4400)
    scatter.bolt(.335, .76)
    scatter.write(dest/'scatter.wav')

    hostile = Sound(.195, 14)
    hostile.burst(0, 1.95, .029, 560, 4200)
    hostile.sweep(0, .6, .047, 490, 1820, .042)
    hostile.sweep(0, .45, .044, 365, 1260, .025)
    hostile.write(dest/'hostile.wav')

    swap = Sound(.158, 15)
    swap.bolt(0, .54)
    swap.bolt(.067, .8)
    swap.write(dest/'swap.wav')


if __name__ == '__main__':
    from pathlib import Path
    build_weapons(Path(__file__).resolve().parents[1]/'source')
