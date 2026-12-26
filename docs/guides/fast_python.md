---
title: Fast Python
description: Eight rules that keep Python fast in a KivEnt game, with measured times.
---

# Fast Python

Python is friendly, but not the fastest. Cython systems in KivEnt can move thousands of things, while
Python does some hundred. So the plan is always the same:

!!! tip "The plan"
    Let KivEnt do the work for **everything**. Let Python only **decide**.

    KivEnt moves, draws, bumps and animates. Python says: "run to the left", "you found a gem".

## How much time do I have?

For 60 frames each second, you have 16.7 milliseconds for each one. Everything must fit in there:
your code, KivEnt and Kivy. A phone is a few times slower than your computer.

## What costs how much?

This was measured on a Mac, with Python 3.14. The numbers are nanoseconds: there are a billion of them
in a second. **Yours will be different. But what is slow here is slow everywhere.**

| Where is it? | Time |
|---|---:|
| `gameworld.entities[number].position.x` | 934 |
| `entity.position.x` | 487 |
| `place.x`, when you kept `place = entity.position` | 54 |
| `self.x`, a plain Python number | 34 |

| Is it close? | Time |
|---|---:|
| `(Vector(a) - Vector(b)).length()` | 747 |
| `Vector(a).distance(b)` | 199 |
| `dx * dx + dy * dy < 45 * 45` | 170 |

| Is there a rock? | Time |
|---|---:|
| ask 546 rocks, one by one | 31,414 |
| ask a `set` of squares | 40 |

The last one is the big one: **780 times faster**.

## Eight rules

**1. Ask one time, and remember.** `entity.position` makes KivEnt look for the component. Do it when you
make the thing, and keep the answer:

```python
self.place = self.gameworld.entities[self.entity_id].position
```

But forget it when the entity is removed. [Here is why.](init_entity.md#six-traps)

**2. Do nothing when nothing changed.** A hero who stands still can't bump into anything. In a real game, 32
monsters looked at 546 rocks in every frame, even when nobody moved: 17,472 questions! Now only those who
walk ask. One frame took 5.1 milliseconds before, and 2.0 after.

**3. Don't ask everybody.** Who is on this square? A `set` or a dictionary knows right away, and it doesn't
get slower when the world gets bigger:

```python
full = {(3, 4), (3, 5), (9, 2)}       # squares with a rock
if (x // 48, y // 48) in full:
    ...
```

**4. Don't think in every frame.** A monster that looks for you 3 times each second is as scary as one that
does it 60 times. Let each one start at another moment, so they don't all think in the same frame.

**5. Let them sleep.** Is it far away? Then don't move it at all.

**6. Only write what is new.** Change the animation only if it's another one. Change a label only if the text is
different.

**7. Load one time.** Pictures, models and sounds are loaded when the game starts. Never in `__init__` of a
monster!

**8. One loop.** Don't give every monster its own `Clock.schedule_interval`. One system calls them all. Then
you can also pause them all.

The [gem forest](../tutorial/objects/index.md) uses all eight of them. And with
[its speed test](../tutorial/objects/fast.md), you can measure them on your own computer.

## Find out what is slow

Don't guess! Measure. Python can tell you where the time goes:

```bash
python -m cProfile -s tottime main.py
```

Play for a while, and close the window. The jobs at the top are the slow ones.

## When that isn't enough

1. Can a system of KivEnt do it? `query_bb` of [Cymunk](cymunk.md#look-for-things) finds what is close, and
   [steering](cymunk.md#grab-steer-and-follow) makes things follow you.
2. Write **one** system in [Cython](../tutorial/cython.md): the one that is slow. Everything else can stay in
   Python.
