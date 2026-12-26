"""Makes the sounds and the music of the haunted forest.

    python make_sounds.py
"""
import math
import random
import struct
import wave
from os.path import abspath, dirname, join


def save(name, samples, rate):
    with wave.open(join(dirname(abspath(__file__)), f'{name}.wav'), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes(b''.join(struct.pack('<h', int(s)) for s in samples))


def sound(name, seconds, wobble):
    count = int(22050 * seconds)
    random.seed(1)
    save(name, [9000 * (1 - i / count) * wobble(i / 22050, i / count)
                for i in range(count)], 22050)


def square(angle):
    return 1 if math.sin(angle) > 0 else -1


def music(name, seconds=16, rate=11025):
    """Everything fits a whole number of times, so the end joins the start."""
    random.seed(13)
    count = seconds * rate
    turn = 2 * math.pi / seconds
    out = [0] * count

    # Two low notes that slowly swell, and wind made of many soft tones
    tones = [(110, .3, 2), (110.25, .3, 3), (164.8125, .16, 1), (220, .08, 5)]
    tones += [(random.randint(250, 520), .012, random.randint(1, 4))
              for _ in range(30)]
    for pitch, loud, swells in tones:
        turns, start = round(pitch * seconds), random.uniform(0, 6)
        for i in range(count):
            t = i / rate * turn
            out[i] += (loud * math.sin(turns * t + start)
                       * (.6 + .4 * math.sin(swells * t + start)))

    # A music box, one lonely note at a time: when, and which
    for when, pitch in ((0, 440), (2, 523.25), (4, 659.25), (6, 622.25),
                        (9, 523.25), (11, 493.88), (13, 415.3)):
        for echo, loud in ((0, .22), (.5, .09), (1, .04)):
            first = int((when + echo) * rate)
            for i in range(int(2.5 * rate)):
                t = i / rate
                out[(first + i) % count] += (
                    loud * min(1, t * 100) * math.exp(-2.2 * t)
                    * (math.sin(2 * math.pi * pitch * t)
                       + .3 * math.sin(4 * math.pi * pitch * t)))

    loudest = max(abs(s) for s in out)
    save(name, [9000 * s / loudest for s in out], rate)


if __name__ == '__main__':
    sound('jump', .18, lambda t, k: square(2 * math.pi * (300 + 900 * t) * t) * .6)
    sound('hit', .22, lambda t, k: random.uniform(-1, 1) * (1 - k))
    sound('ouch', .35, lambda t, k: square(2 * math.pi * (260 - 300 * t) * t) * .8)
    music('forest')
