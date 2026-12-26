---
title: "The haunted forest, step 3: the heroine"
description: Add a heroine who runs and jumps.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/forest/heroine.md instead. -->

# 3. The heroine

**Run, run, run... and jump!**

![The heroine runs and jumps through the forest](../../images/tutorial/forest_3.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_3.py
    ```

2. Tap the window, or press ++space++. She jumps!

## The idea

She has a set of pictures for running, and one for jumping. We play them like a cartoon. For the jump, we give her one big push up. Then our own helper pulls her down again.

## The code: `step_3.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="step_3.py" linenums="1"
"""The haunted forest, step 3"""
from os.path import abspath, dirname, join

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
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
| 8 | `Window` is the window of the game. It can hear your keyboard. |
| 9 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 10 | `Builder` reads the kv words, which describe how things look. |
| 11 | A `Widget` is an empty thing on the screen. Our game will be one. |

### A new helper: jump!

When you throw a ball up, it goes slower and slower, stops, and comes down. She jumps in the same way.

```python title="step_3.py" linenums="29"
class Heroine(GameSystem):
    """Lets the heroine jump, and pulls her down again."""

    def update(self, dt):
        for heroine in self.components:
            if heroine is None:
                continue
            entity = self.gameworld.entities[heroine.entity_id]
            if entity.position.y > 126 or heroine.up > 0:
                entity.position.y += heroine.up * dt
                heroine.up -= 2200 * dt
                if entity.position.y <= 126:  # back on the ground
                    entity.position.y = 126
                    heroine.up = 0
                    entity.animation.animation = 'run'
```

| Line | What it does |
|---|---|
| 29 | The plan of our helper. |
| 30 | A note for people: what does this helper do? |
| 32 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 33 | Look at all the heroines. There is only one! |
| 34 | Is this place empty? |
| 35 | Then go on with the next one. |
| 36 | Find her box. |
| 37 | Is she in the air, or did she just start to jump? `126` is the ground. |
| 38 | Move her up. `up` is how fast she goes. If it's less than 0, she goes down. |
| 39 | Pull her down: `up` gets smaller and smaller. |
| 40 | Is she back on the ground, or already too low? |
| 41 | Then put her right on the ground. |
| 42 | Stop falling. |
| 43 | And run again. |

### Tell Kivy about our helper

```python title="step_3.py" linenums="46"
Factory.register('Mover', cls=Mover)
Factory.register('Heroine', cls=Heroine)
```

| Line | What it does |
|---|---|
| 46 | Tell Kivy the name of our helper. Now the kv words can use `Mover`. |
| 47 | Tell Kivy the name of our helper. Now the kv words can use `Heroine`. |

### Our own helper: jump!

```python title="step_3.py" linenums="67"
        Heroine:
            system_id: 'heroine'
            gameworld: gameworld
            zones: ['general']
            updateable: True
```

| Line | What it does |
|---|---|
| 67 | Make our helper for jumping. |
| 68 | Its name is `heroine`. Python uses this name too. |
| 69 | It works for our game world. |
| 70 | It looks after the things in the room `general`. |
| 71 | "Yes, call me again and again!" It does its work many times each second. |

### Helper: play the animation

```python title="step_3.py" linenums="72"
        AnimationSystem:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 72 | Make the helper that swaps the pictures for us. |
| 73 | It works for our game world. |
| 74 | It looks after the things in the room `general`. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```python title="step_3.py" linenums="75"
        GameView:
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 480 / max(1, root.height)  # always 480 high
            do_scroll: False
            render_system_order: ['renderer', 'scenery']  # the last is at the back
```

| Line | What it does |
|---|---|
| 75 | Make a camera. |
| 76 | Its name is `camera`. Python uses this name too. |
| 77 | It works for our game world. |
| 78 | The picture of the camera is as big as the game. |
| 79 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 80 | How far away is the camera? We do a little sum, so you always see a forest that is 480 high. It fits a big window, and also a small phone! |
| 81 | You can't pull the camera around with your finger. |
| 82 | Who is drawn first? The *last* one in this list: the scenery. Then comes the heroine, in front of it. |

### Helper: draw it!

We need two of them when the game is done: one for the forest at the back, and one for everything that is alive.

```python title="step_3.py" linenums="83"
        Renderer:
            system_id: 'scenery'
            system_names: ['scenery', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, 'position.glsl')
        Renderer:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, 'position.glsl')
```

| Line | What it does |
|---|---|
| 83 | Make a helper that draws. |
| 84 | Its name is `scenery`. Python uses this name too. |
| 85 | What does it need from the box? The picture and the place. |
| 86 | It works for our game world. |
| 87 | Look at the world through the camera called `camera`. |
| 88 | It looks after the things in the room `general`. |
| 89 | Use `position.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 90 | Make a helper that draws. |
| 91 | It works for our game world. |
| 92 | Look at the world through the camera called `camera`. |
| 93 | It looks after the things in the room `general`. |
| 94 | Use `position.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The game begins

Now we are back in Python. A **class** is a plan, like a drawing of a house. A **def** is one job in that plan.

```python title="step_3.py" linenums="104"
class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld([
            'position', 'mover', 'heroine', 'animation', 'camera', 'scenery',
            'renderer'], callback=self.start)
```

| Line | What it does |
|---|---|
| 104 | The plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 105 | Kivy calls this job by itself, when the kv words have been read. `self` means "this game". |
| 106 | Find the thing called `gameworld` in the kv words, and remember it. |
| 107 | Wake up the helpers: |
| 108 | their names... |
| 109 | ...and the last ones. When everybody is awake, do the job `start`. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="step_3.py" linenums="111"
    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery', 'renderer'])
        self.gameworld.state = 'main'
        self.make_forest()
        self.make_heroine()
        Window.bind(on_key_down=self.on_key)
```

| Line | What it does |
|---|---|
| 111 | The job that starts when all the helpers are awake. |
| 112 | Get the pictures. |
| 113 | A game can be in different **states**: playing, or game over. Make a new state: |
| 114 | its name is `main`, and it shows the page `main`. |
| 115 | Which helpers may draw now? The one for the scenery, and the one for everything that is alive. |
| 116 | "The game is now in the state `main`." The helpers are awake. |
| 117 | Make the forest. |
| 118 | Make the heroine. |
| 119 | "Window, when somebody presses a key, do the job `on_key`." |

### Get the pictures

One file holds many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="step_3.py" linenums="121"
    def load_pictures(self):
        pictures = texture_manager.load_atlas(join(ASSETS, 'scenery.atlas'))
        pictures |= texture_manager.load_atlas(join(ASSETS, 'actors.atlas'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            self.gameworld.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, count in (('run', 7), ('jump', 4)):
            self.gameworld.animation_manager.load_animation(name, count, [
                {'texture': f'{name}{n}', 'model': f'{name}{n}', 'duration': 80}
                for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 121 | The job that loads the pictures. |
| 122 | Load the sheet with the forest. We get a list with the names of all the pictures. |
| 123 | Load the sheet with the heroine and the monsters. `|=` puts its names in the same list. |
| 124 | Do the lines below for every picture. `name` is its name, and `key` is its number. |
| 125 | How wide and how high is it? |
| 126 | Make a rectangle for it to stand on: |
| 127 | just as big, with this picture, and with the same name. |
| 128 | Now the animations. Running has 7 pictures, and jumping has 4. |
| 129 | Make an animation, with this name and this many pictures: |
| 130 | the pictures are called `run1`, `run2`, `run3`... You see each one for 80 thousandths of a second. |
| 131 | `n` counts along: 1, 2, 3, up to the last picture. |

### Make somebody

The heroine, the monsters and the little cloud: they all have a place, a picture and an animation. So we need only one job for all of them.

```python title="step_3.py" linenums="147"
    def make_actor(self, name, x, y, loop=True, **more):
        return self.gameworld.init_entity({
            'position': (x, y),
            'renderer': {'texture': f'{name}1', 'model_key': f'{name}1'},
            'animation': {'name': name, 'loop': loop},
            **more,
        }, ['position', 'renderer', 'animation', *more])
```

| Line | What it does |
|---|---|
| 147 | Tell it the name, and where. `loop=True` means: "if you don't say anything, play the animation again and again". `**more` catches everything else that you want in the box. |
| 148 | Give a new toy box to the game, and give back its number. This goes in: |
| 149 | its place, |
| 150 | its first picture, like `run1`, |
| 151 | its animation, |
| 152 | and everything else that you asked for. |
| 153 | In this order the helpers look at the box. |

### Make the heroine

```python title="step_3.py" linenums="155"
    def make_heroine(self):
        self.heroine = self.make_actor('run', 160, 126, heroine={'up': 0})
```

| Line | What it does |
|---|---|
| 155 | The job that makes her. |
| 156 | She runs, she is 160 from the left, and she stands on the ground (126). `up` is 0: she isn't jumping. We remember her number. |

### When you tap

```python title="step_3.py" linenums="158"
    def on_touch_down(self, touch):
        self.jump()
```

| Line | What it does |
|---|---|
| 158 | Kivy calls this job when you tap. `touch` knows where your finger is. |
| 159 | Jump! |

### When you press a key

```python title="step_3.py" linenums="161"
    def on_key(self, window, key, scancode, text, modifiers):
        if text == ' ':
            self.jump()
```

| Line | What it does |
|---|---|
| 161 | The window calls this job. We only need `text`: the letter on the key. |
| 162 | Is it the space bar? |
| 163 | Jump! |

### Jump!

```python title="step_3.py" linenums="165"
    def jump(self):
        entity = self.gameworld.entities[self.heroine]
        if entity.position.y == 126:  # only from the ground
            entity.heroine.up = 950
            entity.animation.animation = 'jump'
```

| Line | What it does |
|---|---|
| 165 | The job that makes her jump. |
| 166 | Find her box. |
| 167 | Is she on the ground? You can't jump when you're already in the air. |
| 168 | Then give her a big push up. Our helper `Heroine` does the rest. |
| 169 | Show the pictures of jumping. |

## What stays the same

You know these parts already. Did you forget one? Go back and look.

| Lines | Part | You saw it in |
|---|---|---|
| 13 | Where are the pictures? | [step 1](trees.md) |
| 16–26 | A new helper: move! | [step 2](move.md) |
| 49–51 | Describe the game | [step 1](trees.md) |
| 53 | What is in the game? | [step 1](trees.md) |
| 54–58 | The game world | [step 1](trees.md) |
| 59–61 | Helper: where is it? | [step 1](trees.md) |
| 62–66 | Our own helper: move! | [step 2](move.md) |
| 95–101 | The page | [step 1](trees.md) |
| 133–145 | Make the forest | [step 2](move.md) |
| 172–174 | The app | [step 1](trees.md) |
| 177–178 | Go! | [step 1](trees.md) |

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Jump like a frog.** In line 168 of `step_3.py`, change `entity.heroine.up = 950` to `entity.heroine.up = 1100`.

!!! success "She can jump!"
    Good, because now it gets scary. [Here come the monsters!](monsters.md)
