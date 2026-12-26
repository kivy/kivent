---
title: "The haunted forest: make the sounds"
description: Make sounds and music for a game with nothing but Python.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/forest/sounds.md instead. -->

# For big kids: make the sounds

**No microphone. No piano. Only numbers!**

The sounds and the spooky music are made by a small program. You don't need this page to play or change the game.

## Play it

```bash
cd examples/18_haunted_forest
python assets/make_sounds.py
```

It makes four files in the folder `assets`: `jump.wav`, `hit.wav`, `ouch.wav` and `forest.wav`.

## The code: `make_sounds.py`

### What is this?

A sound is a long row of numbers. Each number says where the speaker must be: a bit out, or a bit in. When it goes in and out very fast, you hear a tone.

```python title="make_sounds.py" linenums="1"
"""Makes the sounds and the music of the haunted forest.

    python make_sounds.py
"""
```

| Line | What it does |
|---|---|
| 1 | A note for people: what does this file do? |
| 3–4 | This is how you start it. |

### Get the tools

```python title="make_sounds.py" linenums="5"
import math
import random
import struct
import wave
from os.path import abspath, dirname, join
```

| Line | What it does |
|---|---|
| 5 | Tools for sums. We use `sin`: it makes a smooth wave. |
| 6 | Tools for luck. |
| 7 | A tool that packs numbers for a file. |
| 8 | A tool that writes sound files. |
| 9 | Three tools to find files on your computer. |

### Save a sound

```python title="make_sounds.py" linenums="12"
def save(name, samples, rate):
    with wave.open(join(dirname(abspath(__file__)), f'{name}.wav'), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes(b''.join(struct.pack('<h', int(s)) for s in samples))
```

| Line | What it does |
|---|---|
| 12 | It needs a name, the row of numbers (`samples`), and how many numbers there are in each second (`rate`). |
| 13 | Make a new file next to this one, and close it when we're done. |
| 14 | One speaker is enough. |
| 15 | Every number takes 2 bytes. |
| 16 | This many numbers in each second. |
| 17 | Pack all the numbers, and write them in the file. |

### Make a short sound

```python title="make_sounds.py" linenums="20"
def sound(name, seconds, wobble):
    count = int(22050 * seconds)
    random.seed(1)
    save(name, [9000 * (1 - i / count) * wobble(i / 22050, i / count)
                for i in range(count)], 22050)
```

| Line | What it does |
|---|---|
| 20 | It needs a name, how long it is, and a `wobble`: a little sum that makes the wave. |
| 21 | How many numbers do we need? 22050 for each second. |
| 22 | Always throw the same dice. So you get the same sound each time. |
| 23 | Work out every number. `9000` is how loud. `(1 - i / count)` makes it softer and softer until it's gone. |
| 24 | Do that for all the numbers, and save them. |

### A buzz

```python title="make_sounds.py" linenums="27"
def square(angle):
    return 1 if math.sin(angle) > 0 else -1
```

| Line | What it does |
|---|---|
| 27 | A job that makes a wave with corners. It sounds like an old game computer. |
| 28 | Is the smooth wave high? Then 1. If not, then -1. |

### The music starts

The music has two layers: low notes with wind, and a music box.

```python title="make_sounds.py" linenums="31"
def music(name, seconds=16, rate=11025):
    """Everything fits a whole number of times, so the end joins the start."""
    random.seed(13)
    count = seconds * rate
    turn = 2 * math.pi / seconds
    out = [0] * count
```

| Line | What it does |
|---|---|
| 31 | It is 16 seconds long, with 11025 numbers in each second. |
| 32 | A note for people: so you don't hear where it starts again. |
| 33 | Always throw the same dice, so the music is always the same. |
| 34 | How many numbers do we need? |
| 35 | One full turn, stretched out over the whole song. |
| 36 | A long row of zeros. That's silence. We add everything to it. |

### Low notes and wind

```python title="make_sounds.py" linenums="38"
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
```

| Line | What it does |
|---|---|
| 38 | A note for people. Python skips it. |
| 39 | Four low notes. For each: how high, how loud, and how many times it swells. |
| 40 | And the wind: very soft tones. We throw dice for how high they are... |
| 41 | ...and we make 30 of them. Together they sound like *shhhh*. |
| 42 | Do the lines below for every tone. |
| 43 | How many waves fit in the song? And where does the first one start? That's a bit of luck. |
| 44 | Now for every number in the row: |
| 45 | how far in the song are we? |
| 46 | Add the wave of this tone... |
| 47 | ...and let it get a bit louder and softer, very slowly. |

### The music box

```python title="make_sounds.py" linenums="49"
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
```

| Line | What it does |
|---|---|
| 49 | A note for people. Python skips it. |
| 50 | The notes: when (in seconds), and how high. Change these to make your own song! |
| 51 | A few more notes. |
| 52 | Play each note three times: now, half a second later, and one second later. Each time it's softer. That's an echo! |
| 53 | Where in the row does this note start? |
| 54 | A note takes two and a half seconds. |
| 55 | How long ago did the note start? |
| 56 | Add it to the row. `% count` means: at the end, go on at the beginning. |
| 57 | It starts quickly, and then it slowly fades away. |
| 58 | This is the wave of the note... |
| 59 | ...and a softer one that is higher. That's what makes it sound like a bell. |

### Not too loud

```python title="make_sounds.py" linenums="61"
    loudest = max(abs(s) for s in out)
    save(name, [9000 * s / loudest for s in out], rate)
```

| Line | What it does |
|---|---|
| 61 | What is the loudest number in the row? |
| 62 | Make everything fit, so the loudest is 9000. Then save it. |

### Make them all!

```python title="make_sounds.py" linenums="65"
if __name__ == '__main__':
    sound('jump', .18, lambda t, k: square(2 * math.pi * (300 + 900 * t) * t) * .6)
    sound('hit', .22, lambda t, k: random.uniform(-1, 1) * (1 - k))
    sound('ouch', .35, lambda t, k: square(2 * math.pi * (260 - 300 * t) * t) * .8)
    music('forest')
```

| Line | What it does |
|---|---|
| 65 | "Did somebody start this file?" Then do the next lines. |
| 66 | The jump: a buzz that goes *up*. |
| 67 | The hit: only luck, so it goes *pssh*. |
| 68 | Ouch: a buzz that goes *down*. |
| 69 | And the music. |

## Now play with it!

Change some of the notes, run the program again, and start the game. These are good numbers to use:

| Note | C | D | E | F | G | A | B |
|---|---|---|---|---|---|---|---|
| Number | 523.25 | 587.33 | 659.25 | 698.46 | 783.99 | 880 | 987.77 |

!!! success "You made music!"
    Now your forest has its own song.
