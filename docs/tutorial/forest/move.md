---
title: "The haunted forest, step 2: make it move"
description: Let the forest slide by, with near things fast and far things slow.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/forest/move.md instead. -->

# 2. Make it move

**The secret: she never moves. The forest does!**

![The forest slides by; the grass is faster than the trees](../../images/tutorial/forest_2.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_2.py
    ```

2. Watch the forest slide by.

## The idea

Sit in a car, and look out of the window. The trees fly by, but the moon stays with you. We do the same: the grass goes fast, the trees go slower, and the purple light goes very slowly. When a picture is gone on the left, we put it back on the right. So the forest never ends.

## The code: `step_2.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="step_2.py" linenums="1"
"""The haunted forest, step 2"""
from os.path import abspath, dirname, join

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Three quotes make a note for people. Python skips it. |
| 2 | Three tools to find files on your computer. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 7 | `App` is an empty app. We build our game on top of it. |
| 8 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 9 | `Builder` reads the kv words, which describe how things look. |
| 10 | A `Widget` is an empty thing on the screen. Our game will be one. |

### A new helper: move!

She never really runs. The forest moves to the left, and it only *looks* like she runs. This helper does the moving.

```python title="step_2.py" linenums="15"
class Mover(GameSystem):
    """Moves things to the left."""

    def update(self, dt):
        for thing in self.components:
            if thing is None:
                continue
            place = self.gameworld.entities[thing.entity_id].position
            place.x -= thing.speed * dt
            if place.x < thing.end:
                place.x += thing.jump_back
```

| Line | What it does |
|---|---|
| 15 | The plan of our helper. It starts as an empty `GameSystem`. |
| 16 | A note for people: what does this helper do? |
| 18 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 19 | Look at all the things that must move, one by one. |
| 20 | Is this place empty? |
| 21 | Then go on with the next one. |
| 22 | Find its box, and take its place out. |
| 23 | Move it to the left. `speed` is how far it goes in one second. We only take the tiny part of a second that went by. |
| 24 | Is it gone on the left side? |
| 25 | Put it back on the right side. That's why the forest never ends! |

### Tell Kivy about our helper

```python title="step_2.py" linenums="28"
Factory.register('Mover', cls=Mover)
```

| Line | What it does |
|---|---|
| 28 | Tell Kivy the name of our helper. Now the kv words can use `Mover`. |

### Our own helper: move!

```python title="step_2.py" linenums="43"
        Mover:
            system_id: 'mover'
            gameworld: gameworld
            zones: ['general']
            updateable: True
```

| Line | What it does |
|---|---|
| 43 | Make our own helper. Kivy knows it because of `Factory.register`. |
| 44 | Its name is `mover`. Python uses this name too. |
| 45 | It works for our game world. |
| 46 | It looks after the things in the room `general`. |
| 47 | "Yes, call me again and again!" It does its work many times each second. |

### The game begins

Now we are back in Python. A **class** is a plan, like a drawing of a house. A **def** is one job in that plan.

```python title="step_2.py" linenums="72"
class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld([
            'position', 'mover', 'camera', 'scenery'], callback=self.start)
```

| Line | What it does |
|---|---|
| 72 | The plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 73 | Kivy calls this job by itself, when the kv words have been read. `self` means "this game". |
| 74 | Find the thing called `gameworld` in the kv words, and remember it. |
| 75 | Wake up the helpers: |
| 76 | their names. And when everybody is awake, do the job `start`. |

### Make the forest

The forest is three long pictures, one in front of the other. It's like a puppet show!

```python title="step_2.py" linenums="93"
    def make_forest(self):
        # name, how wide, how high up, and how fast
        for name, width, y, speed in (
                ('back', 704, 240, 30),
                ('middle', 704, 240, 90),
                ('ground', 768, 0, 260)):
            for n in range(4):  # side by side
                self.gameworld.init_entity({
                    'position': (width * (n + .5), y),
                    'scenery': {'texture': name, 'model_key': name},
                    'mover': {'speed': speed, 'end': -width / 2,
                              'jump_back': width * 4},
                }, ['position', 'scenery', 'mover'])
```

| Line | What it does |
|---|---|
| 93 | The job that makes the forest. |
| 94 | A note for people. Python skips it. |
| 95 | Do the lines below for three pictures. We say the name, how wide it is, how high up, and how fast it goes: |
| 96 | the purple light is far away, so it's slow. |
| 97 | The trees are closer, so they're faster. |
| 98 | The grass is very close, so it's the fastest. Look out of the window of a car, and you see the same! |
| 99 | One picture is too small for the window. So we put four next to each other. |
| 100 | Give a new toy box to the game, and put this in: |
| 101 | its place. Each one starts where the last one ends. (`.5` is there because the place is the *middle* of the picture.) |
| 102 | Its picture and its shape. They have the same name. |
| 103 | For our own helper: how fast, and when is it gone on the left side? |
| 104 | And how far must it go back to the right? As far as four pictures. |
| 105 | In this order the helpers look at the box. |

## What stays the same

You know these parts already. Did you forget one? Go back and look.

| Lines | Part | You saw it in |
|---|---|---|
| 12 | Where are the pictures? | [step 1](trees.md) |
| 30–32 | Describe the game | [step 1](trees.md) |
| 34 | What is in the game? | [step 1](trees.md) |
| 35–39 | The game world | [step 1](trees.md) |
| 40–42 | Helper: where is it? | [step 1](trees.md) |
| 48–55 | Helper: the camera | [step 1](trees.md) |
| 56–62 | Helper: draw it! | [step 1](trees.md) |
| 63–69 | The page | [step 1](trees.md) |
| 78–84 | When all is ready | [step 1](trees.md) |
| 86–91 | Get the pictures | [step 1](trees.md) |
| 108–110 | The app | [step 1](trees.md) |
| 113–114 | Go! | [step 1](trees.md) |

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Run like the wind.** In line 98 of `step_2.py`, change `('ground', 768, 0, 260)` to `('ground', 768, 0, 600)`.

!!! success "It moves!"
    Now somebody has to run. [Here she comes.](heroine.md)
