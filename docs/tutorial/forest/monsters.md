---
title: "The haunted forest, step 4: the monsters"
description: Send a hound, a ghost and a burning skull through the forest.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/forest/monsters.md instead. -->

# 4. The monsters

**Something is in the forest...**

![The heroine jumps over a hound, a ghost and a burning skull](../../images/tutorial/forest_4.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_4.py
    ```

2. Tap to jump over them. If you bump into one: poof!

## The idea

Every 1.6 seconds, a monster comes from the right. The helper from step 2 already moves it for us! We only need one new helper. It looks how close the monster is.

## The code: `step_4.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="step_4.py" linenums="1"
"""The haunted forest, step 4"""
from os.path import abspath, dirname, join
from random import choice

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Three quotes make a note for people. Python skips it. |
| 2 | Three tools to find files on your computer. |
| 3 | `choice` picks one thing from a list. It picks the next monster. |
| 5 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 6 | `texture_manager` looks after all the pictures. |
| 7 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 8 | `App` is an empty app. We build our game on top of it. |
| 9 | `Clock` is an alarm clock. It can call us later. |
| 10 | `Window` is the window of the game. It can hear your keyboard. |
| 11 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 12 | `Builder` reads the kv words, which describe how things look. |
| 13 | A `Widget` is an empty thing on the screen. Our game will be one. |

### The list of monsters

```python title="step_4.py" linenums="17"
# Everything the heroine can meet: how high up it is, and how fast
MONSTERS = {
    'hound': (110, 420),
    'ghost': (150, 300),
    'skull': (126, 350),
}
```

| Line | What it does |
|---|---|
| 17 | A note for people. Python skips it. |
| 18 | A list with names. Every monster gets two numbers: how high up it is, and how fast. |
| 19 | The hound runs on the ground, and it's the fastest. |
| 20 | The ghost flies a bit higher, and it's the slowest. |
| 21–22 | The burning skull is as high as she is. |

### A new helper: move!

She never really runs. The forest moves to the left, and it only *looks* like she runs. This helper does the moving.

```python title="step_4.py" linenums="25"
class Mover(GameSystem):
    """Moves things to the left."""

    def update(self, dt):
        for thing in self.components:
            if thing is None:
                continue
            place = self.gameworld.entities[thing.entity_id].position
            place.x -= thing.speed * dt
            if place.x < thing.end:
                if thing.jump_back:
                    place.x += thing.jump_back
                else:
                    self.gameworld.remove_entity(thing.entity_id)
```

| Line | What it does |
|---|---|
| 25 | The plan of our helper. It starts as an empty `GameSystem`. |
| 26 | A note for people: what does this helper do? |
| 28 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 29 | Look at all the things that must move, one by one. |
| 30 | Is this place empty? |
| 31 | Then go on with the next one. |
| 32 | Find its box, and take its place out. |
| 33 | Move it to the left. `speed` is how far it goes in one second. We only take the tiny part of a second that went by. |
| 34 | Is it gone on the left side? |
| 35 | Does it have to come back? The forest does... |
| 36 | Put it back on the right side. That's why the forest never ends! |
| 37 | ...but a monster doesn't. |
| 38 | So throw its box away. |

### A new helper: watch out!

This helper looks how close every monster is.

```python title="step_4.py" linenums="58"
class Monster(GameSystem):
    """Checks if a monster touches the heroine or her sword."""

    def update(self, dt):
        game = self.gameworld.parent
        heroine = self.gameworld.entities[game.heroine]
        for monster in self.components:
            if monster is None:
                continue
            place = self.gameworld.entities[monster.entity_id].position
            ahead = place.x - heroine.position.x
            above = abs(place.y - heroine.position.y)
            if abs(ahead) < 60 and above < 75:
                game.poof(monster.entity_id)
```

| Line | What it does |
|---|---|
| 58 | The plan of our helper. |
| 59 | A note for people: what does this helper do? |
| 61 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 62 | The game world is in the game. So its `parent` is the game. |
| 63 | Find the box of the heroine. |
| 64 | Look at all the monsters, one by one. |
| 65 | Is this place empty? |
| 66 | Then go on with the next one. |
| 67 | Find its box, and take its place out. |
| 68 | How far is it in front of her? |
| 69 | How much higher or lower is it? `abs` takes the minus away: -20 is also 20 far. |
| 70 | Is it very close, sideways and up and down? |
| 71 | Then: poof! |

### Tell Kivy about our helper

```python title="step_4.py" linenums="74"
Factory.register('Mover', cls=Mover)
Factory.register('Heroine', cls=Heroine)
Factory.register('Monster', cls=Monster)
```

| Line | What it does |
|---|---|
| 74 | Tell Kivy the name of our helper. Now the kv words can use `Mover`. |
| 75 | Tell Kivy the name of our helper. Now the kv words can use `Heroine`. |
| 76 | Tell Kivy the name of our helper. Now the kv words can use `Monster`. |

### Our own helper: jump!

```python title="step_4.py" linenums="96"
        Heroine:
            system_id: 'heroine'
            gameworld: gameworld
            zones: ['general']
            updateable: True
```

| Line | What it does |
|---|---|
| 96 | Make our helper for jumping. |
| 97 | Its name is `heroine`. Python uses this name too. |
| 98 | It works for our game world. |
| 99 | It looks after the things in the room `general`. |
| 100 | "Yes, call me again and again!" It does its work many times each second. |

### Our own helper: watch out!

```python title="step_4.py" linenums="101"
        Monster:
            system_id: 'monster'
            gameworld: gameworld
            zones: ['general']
            updateable: True
```

| Line | What it does |
|---|---|
| 101 | Make our helper that looks how close the monsters are. |
| 102 | Its name is `monster`. Python uses this name too. |
| 103 | It works for our game world. |
| 104 | It looks after the things in the room `general`. |
| 105 | "Yes, call me again and again!" It does its work many times each second. |

### The game begins

Now we are back in Python. A **class** is a plan, like a drawing of a house. A **def** is one job in that plan.

```python title="step_4.py" linenums="138"
class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld([
            'position', 'mover', 'heroine', 'monster', 'animation', 'camera',
            'scenery', 'renderer'], callback=self.start)
```

| Line | What it does |
|---|---|
| 138 | The plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 139 | Kivy calls this job by itself, when the kv words have been read. `self` means "this game". |
| 140 | Find the thing called `gameworld` in the kv words, and remember it. |
| 141 | Wake up the helpers: |
| 142 | their names... |
| 143 | ...and the last ones. When everybody is awake, do the job `start`. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="step_4.py" linenums="145"
    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery', 'renderer'])
        self.gameworld.state = 'main'
        self.make_forest()
        self.make_heroine()
        Window.bind(on_key_down=self.on_key)
        Clock.schedule_interval(self.make_monster, 1.6)
```

| Line | What it does |
|---|---|
| 145 | The job that starts when all the helpers are awake. |
| 146 | Get the pictures. |
| 147 | A game can be in different **states**: playing, or game over. Make a new state: |
| 148 | its name is `main`, and it shows the page `main`. |
| 149 | Which helpers may draw now? The one for the scenery, and the one for everything that is alive. |
| 150 | "The game is now in the state `main`." The helpers are awake. |
| 151 | Make the forest. |
| 152 | Make the heroine. |
| 153 | "Window, when somebody presses a key, do the job `on_key`." |
| 154 | Alarm clock: "do `make_monster` every 1.6 seconds". |

### Get the pictures

One file holds many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="step_4.py" linenums="156"
    def load_pictures(self):
        pictures = texture_manager.load_atlas(join(ASSETS, 'scenery.atlas'))
        pictures |= texture_manager.load_atlas(join(ASSETS, 'actors.atlas'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            self.gameworld.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, count in (
                ('run', 7), ('jump', 4), ('hound', 5), ('ghost', 4),
                ('skull', 8), ('poof', 8)):
            self.gameworld.animation_manager.load_animation(name, count, [
                {'texture': f'{name}{n}', 'model': f'{name}{n}', 'duration': 80}
                for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 156 | The job that loads the pictures. |
| 157 | Load the sheet with the forest. We get a list with the names of all the pictures. |
| 158 | Load the sheet with the heroine and the monsters. `|=` puts its names in the same list. |
| 159 | Do the lines below for every picture. `name` is its name, and `key` is its number. |
| 160 | How wide and how high is it? |
| 161 | Make a rectangle for it to stand on: |
| 162 | just as big, with this picture, and with the same name. |
| 163 | Now the animations. We say the name, and how many pictures it has: |
| 164 | running, jumping, the hound and the ghost, |
| 165 | the skull, and the little cloud when a monster is gone. |
| 166 | Make an animation, with this name and this many pictures: |
| 167 | the pictures are called `run1`, `run2`, `run3`... You see each one for 80 thousandths of a second. |
| 168 | `n` counts along: 1, 2, 3, up to the last picture. |

### Make a monster

The alarm clock does this job every 1.6 seconds.

```python title="step_4.py" linenums="208"
    def make_monster(self, dt):
        name = choice(list(MONSTERS))
        height, speed = MONSTERS[name]
        x = 480 * self.width / self.height + 100  # just outside the window
        self.make_actor(
            name, x, height, monster={'kind': name},
            mover={'speed': speed, 'end': -100, 'jump_back': 0})
```

| Line | What it does |
|---|---|
| 208 | The job that makes a monster. |
| 209 | Pick a monster. Nobody knows which one! |
| 210 | Look in our list: how high up, and how fast? |
| 211 | Where is the right side of the window? 100 more, so you don't see it coming. |
| 212 | Make it: |
| 213 | with its name and its place. For our helper `Monster`, we write down which one it is. |
| 214 | And for `Mover`: how fast, and that it does *not* come back when it's gone. |

### Poof!

```python title="step_4.py" linenums="216"
    def poof(self, monster):
        place = self.gameworld.entities[monster].position
        cloud = self.make_actor('poof', place.x, place.y, loop=False)
        self.gameworld.remove_entity(monster)
        Clock.schedule_once(
            lambda dt: self.gameworld.remove_entity(cloud), .6)
```

| Line | What it does |
|---|---|
| 216 | The job that changes a monster into a little cloud. |
| 217 | Where is the monster? |
| 218 | Make a little cloud at that place. `loop=False`: you see it only once. |
| 219 | Throw the monster away. |
| 220 | Alarm clock: |
| 221 | "In 0.6 seconds, throw the cloud away too." `lambda` is a tiny job without a name. |

## What stays the same

You know these parts already. Did you forget one? Go back and look.

| Lines | Part | You saw it in |
|---|---|---|
| 15 | Where are the pictures? | [step 1](trees.md) |
| 41–55 | A new helper: jump! | [step 3](heroine.md) |
| 78–80 | Describe the game | [step 1](trees.md) |
| 82 | What is in the game? | [step 1](trees.md) |
| 83–87 | The game world | [step 1](trees.md) |
| 88–90 | Helper: where is it? | [step 1](trees.md) |
| 91–95 | Our own helper: move! | [step 2](move.md) |
| 106–108 | Helper: play the animation | [step 3](heroine.md) |
| 109–116 | Helper: the camera | [step 3](heroine.md) |
| 117–128 | Helper: draw it! | [step 3](heroine.md) |
| 129–135 | The page | [step 1](trees.md) |
| 170–182 | Make the forest | [step 2](move.md) |
| 184–190 | Make somebody | [step 3](heroine.md) |
| 192–193 | Make the heroine | [step 3](heroine.md) |
| 195–196 | When you tap | [step 3](heroine.md) |
| 198–200 | When you press a key | [step 3](heroine.md) |
| 202–206 | Jump! | [step 3](heroine.md) |
| 224–226 | The app | [step 1](trees.md) |
| 229–230 | Go! | [step 1](trees.md) |

## Now play with it!

Change one thing, save the file, run the game again, and look.

**More monsters!** In line 154 of `step_4.py`, change `self.make_monster, 1.6` to `self.make_monster, .8`. Good luck!

!!! success "Eek, monsters!"
    She needs something to fight them. [Get the sword!](sword.md)
