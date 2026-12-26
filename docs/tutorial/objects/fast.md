---
title: "The gem forest, part 5: is it fast?"
description: Measure slow and fast ways to write Python for a KivEnt game.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/objects/fast.md instead. -->

# 5. Is it fast?

**Don't guess. Measure!**

This file starts the real game, and then stops the time of a slow way and a fast way:

```bash
python speed_test.py
```

On a Mac, it said this. The numbers are millionths of a second:

| Question | Slow way | | Fast way | | |
|---|---|---:|---|---:|---|
| Where is she? | `entity.position.x` | 0.49 | `hero.x` | 0.03 | **14 times** faster |
| Is there a tree? | ask 720 squares | 39.84 | ask the `set` | 0.15 | **268 times** faster |
| Is the ghost close? | `Vector` | 1.31 | plain numbers | 0.15 | **9 times** faster |
| What do 13 ghosts do? | all think | 2.34 | wait and sleep | 1.10 | **2 times** faster |

Your numbers will be different, but the fast way will still win.

Is 0.49 much? No! But a game asks thousands of such questions in every frame, 60 times each second. Then the
small numbers get big.

**All the tricks, and why they work:** [Fast Python](../../guides/fast_python.md).

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code

### Get the tools

```python title="speed_test.py" linenums="1"
"""How long does Python need? Slow ways and fast ways, with the real game."""
from time import perf_counter

from kivy.clock import Clock
from kivy.vector import Vector

from main import YourAppNameApp
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | A very good stopwatch. |
| 4 | `Clock` is an alarm clock. It can call us later. |
| 5 | A `Vector` is an arrow. It's handy, but slow. |
| 7 | Get our own game! |

### The stopwatch

```python title="speed_test.py" linenums="10"
def measure(job, times):
    """The time of one job, in millionths of a second. The best of five tries."""
    tries = []
    for _ in range(5):
        start = perf_counter()
        for _ in range(times):
            job()
        tries.append((perf_counter() - start) / times * 1000000)
    return min(tries)
```

| Line | What it does |
|---|---|
| 10 | How long does this job take? We do it many times, because once is too fast to measure. |
| 11 | A note for people. |
| 12 | An empty list for the times. |
| 13 | Try it five times. |
| 14 | Press the stopwatch. |
| 15 | Again and again... |
| 16 | ...do the job. |
| 17 | Stop! How long did one job take? In millionths of a second. |
| 18 | Give back the best time. In the other tries, your computer was busy with something else too. |

### Get everything ready

```python title="speed_test.py" linenums="21"
def test(app):
    game = app.root
    hero, forest, ghost = game.hero, game.forest, game.forest.ghosts[0]
    entity = game.gameworld.entities[hero.entity_id]
    trees = [((x + .5) * 48, (y + .5) * 48) for x, y in forest.full]
```

| Line | What it does |
|---|---|
| 21 | The job that does the test. |
| 22 | The game is the thing that `build` gave back. |
| 23 | Short names for the hero, the forest and the first ghost. |
| 24 | The box of the hero. |
| 25 | A list with the middle of every full square. |

### The slow way and the fast way

```python title="speed_test.py" linenums="27"
    def ask_every_tree():
        for x, y in trees:
            if abs(hero.x - x) < 24 and abs(hero.y - y) < 24:
                return False
        return True

    def everybody_thinks():
        for each in forest.ghosts:
            each.think()

    def only_when_needed():
        for each in forest.ghosts:
            each.update(0)
```

| Line | What it does |
|---|---|
| 27 | The slow way: look at every full square, one by one. |
| 28 | Take the next one. |
| 29 | Is she on it? |
| 30 | Then it's not free. |
| 31 | We looked at all of them, and it's free. |
| 33 | The slow way: every ghost thinks, all the time. |
| 34 | Take the next ghost. |
| 35 | Think! |
| 37 | The fast way: that's what our game does. |
| 38 | Take the next ghost. |
| 39 | Most ghosts wait or sleep. |

### What do we compare?

```python title="speed_test.py" linenums="41"
    rows = (
        ('Where is she?',
         'entity.position.x', lambda: entity.position.x, 'hero.x', lambda: hero.x, 20000),
        (f'Is there a tree? ({len(trees)} squares)',
         'ask every tree', ask_every_tree, 'ask the set', lambda: forest.is_free(hero.x, hero.y), 500),
        ('Is the ghost close?',
         'Vector', lambda: (Vector(ghost.x, ghost.y) - Vector(hero.x, hero.y)).length() < 45,
         'numbers', lambda: ghost.is_near(hero, 45), 20000),
        (f'{len(forest.ghosts)} ghosts, one frame',
         'all of them think', everybody_thinks, 'wait and sleep', only_when_needed, 2000),
    )
```

| Line | What it does |
|---|---|
| 41 | A list. For each question: the slow way, the fast way, and how many times. `lambda` is a tiny job without a name. |
| 42 | Question 1: where is she? |
| 43 | Ask KivEnt, or remember it yourself. |
| 44 | Question 2: is there a tree? |
| 45 | Look at every square, or ask the bag. |
| 46 | Question 3: is the ghost close? |
| 47 | Make three arrows and measure one... |
| 48 | ...or use plain numbers. |
| 49 | Question 4: what do all the ghosts cost? |
| 50–51 | Let them all think, or let them wait and sleep. |

### Show the answers

```python title="speed_test.py" linenums="52"
    print(f"\n{'':34}{'slow way':>28}{'fast way':>26}")
    for question, slow, slow_job, fast, fast_job, times in rows:
        a, b = measure(slow_job, times), measure(fast_job, times)
        print(f'{question:34}{slow:>20} {a:7.2f}{fast:>18} {b:7.2f}   {a / b:4.0f} times faster')
    app.stop()
```

| Line | What it does |
|---|---|
| 52 | Write the top line of the table. The numbers say how wide each part is. |
| 53 | Do the lines below for every question. |
| 54 | Measure both ways. |
| 55 | Write them in the table, and how many times faster it is. |
| 56 | Close the window. |

### Go!

```python title="speed_test.py" linenums="59"
if __name__ == '__main__':
    app = YourAppNameApp()
    Clock.schedule_once(lambda dt: test(app), 4)  # when the game is ready
    app.run()
```

| Line | What it does |
|---|---|
| 59 | "Did somebody start this file?" Then do the next line. |
| 60 | Make the app. |
| 61 | Alarm clock: "do the test in 4 seconds". |
| 62 | Run it. |


## Now play with it!

**Bigger forest, same speed?** In line 15 of `forest.py`, change `trees=60` to `trees=100`, and run the test again. Asking every tree
takes longer now. Asking the `set` doesn't.

!!! success "You finished the gem forest!"
    Now make your own: a new class, a new picture, a new idea. [Here is how everything works inside.](../../guides/index.md)
