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

## Use things again

Bullets come and go all the time. Making an entity takes much longer than showing one that is already
there. These are nanoseconds again:

| What? | Time for one bullet |
|---|---:|
| `init_entity`, and later `remove_entity` | 3,300 |
| show it, and later hide it | 225 |

So don't throw your bullets away. **Hide** them, and use them again:

```python linenums="1"
class Bullet:
    def __init__(self, gameworld):
        number = gameworld.init_entity(
            {'position': (0, 0), 'renderer': {'texture': 'star1'}},
            ['position', 'renderer'])
        entity = gameworld.entities[number]
        self.place = entity.position
        self.look = entity.renderer
        self.hide()

    def show(self, x, y):
        self.place.pos = (x, y)
        self.look.render = True

    def hide(self):
        self.look.render = False


def make_bullets(self):
    self.free = [Bullet(self.gameworld) for _ in range(100)]

def shoot(self, x, y):
    if not self.free:
        return None
    bullet = self.free.pop()
    bullet.show(x, y)
    return bullet

def put_back(self, bullet):
    bullet.hide()
    self.free.append(bullet)
```

| Line | What it does |
|---|---|
| 1 | One bullet. It keeps its entity as long as the game runs. |
| 2 | This happens one time for each bullet, when the game starts. |
| 3 | Make an entity... |
| 4 | ...with a place and a picture... |
| 5 | ...in this order. Now we have its number. |
| 6 | Get the entity that belongs to the number. |
| 7 | Remember its place. That's rule 1: ask one time! |
| 8 | Remember its picture, too. |
| 9 | Nobody has fired it yet, so hide it. |
| 11 | Call this when the bullet starts to fly. |
| 12 | Move it to its new place. |
| 13 | Now you can see it. |
| 15 | Call this when it isn't needed any more. |
| 16 | It is still there, but you can't see it. |
| 19 | Your game calls this one time, when it starts. |
| 20 | Make 100 bullets, and put them in the list `free`. You can't see more than 100 at the same time. |
| 22 | Call this when somebody shoots. `x` and `y` say where the bullet starts. |
| 23 | Are all 100 flying? |
| 24 | Then there is no bullet this time. |
| 25 | Take one out of the list. |
| 26 | Show it there. |
| 27 | Give it to whoever asked, so they can move it. |
| 29 | Call this when the bullet hits something or leaves the screen. |
| 30 | Hide it. |
| 31 | Now it can be used again. |

You only need this if you make **many** things, again and again. For ten monsters, `init_entity` is fast
enough.

!!! warning "Hidden is not gone"
    A hidden bullet can't be seen, but all its other systems still work. Does it have a speed? Set it
    to 0. Does it have physics? Then it still bumps into things, so better remove it with
    `remove_entity`.

## Make many at one time

Sometimes you need a lot of things at once: a whole wave of monsters, or 200 stars. Then don't call
`init_entity` 200 times. Call `init_entities` **one** time:

```python linenums="1"
def make_stars(self):
    stars = []
    for number in range(200):
        x = randint(0, 800)
        y = randint(0, 600)
        stars.append({
            'position': (x, y),
            'renderer': {'texture': 'star1'},
        })
    order = ['position', 'renderer']
    self.stars = self.gameworld.init_entities(stars, order)

def remove_stars(self):
    self.gameworld.remove_entities(self.stars)
    self.stars = []
```

| Line | What it does |
|---|---|
| 1 | Call this when you want the stars. |
| 2 | An empty list. All the stars go in here. |
| 3 | Do the next lines 200 times. |
| 4 | Pick a place from left to right... |
| 5 | ...and from bottom to top. `randint` comes from `from random import randint`. |
| 6 | Put one more star in the list. It isn't made yet: we only write down what we want. |
| 7 | Where it is. |
| 8 | What it looks like. |
| 9 | That's one star. It is the same dictionary that `init_entity` wants. |
| 10 | The order of the parts. It is the same for all of them. |
| 11 | Now make all 200! You get a list with their numbers back. Keep it. |
| 13 | Call this when the stars should go away. |
| 14 | Remove all of them in one call. |
| 15 | Their numbers are not valid any more, so forget them. |

These are nanoseconds for one star, when you make and remove 500:

| What? | Time for one star |
|---|---:|
| `init_entity` and `remove_entity` | 3,200 |
| `init_entities` and `remove_entities` | 1,300 |

- It works with **every** system, also with your own. Position, rotate, scale, color and the renderers
  are extra fast.
- Is something wrong with one of them? Then you get an error, and none of them is made.
- For a single thing, use `init_entity`. It is a bit faster for that.

!!! tip "Which one do I need?"
    Do things come and go all the time, like bullets? [Use them again](#use-things-again). Do many
    come at once, like the stars of a new level? Use `init_entities`.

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
