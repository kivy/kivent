---
title: Sparkles
description: Make smoke, fire and magic with particles.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/sparkles.md instead. -->

# 10. Sparkles

**A thousand sparkles from one box.**

![A cloud of small gray sparkles](../images/tutorial/sparkles.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/10_particles_demo
    python main.py
    ```

2. Look at the cloud of sparkles.

## The idea

Smoke, fire and magic are many little pictures. They are called **particles**. You don't make them one by one. You make an **emitter**, and it throws them out.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
import kivy
from kivy.app import App
from kivy.uix.widget import Widget
import kivent_core
import kivent_particles
from kivent_core.managers.resource_managers import texture_manager
```

| Line | What it does |
|---|---|
| 1 | Get **Kivy**. It opens the window, and it feels your fingers and your mouse. |
| 2 | `App` is an empty app. We build our game on top of it. |
| 3 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | Get KivEnt's **sparkle** helpers. |
| 6 | `texture_manager` looks after all the pictures. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="8"
texture_manager.load_atlas('assets/stars.atlas')
```

| Line | What it does |
|---|---|
| 8 | Load the sheet of stickers with the stars. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="11"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(['position', 'scale', 'rotate',
            'color', 'particles', 'emitters', 'particle_renderer', 'renderer'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 11 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 12 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 13 | Wake up the helpers. Sparkles need a lot of them: a place, a size and an angle... |
| 14 | ...a color, the sparkles, the emitter that throws them, and two that draw. |
| 15 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="17"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.load_emitter()
```

| Line | What it does |
|---|---|
| 17 | The job that starts when all the helpers are awake. |
| 18 | Tell the game what "playing" means. |
| 19 | Start playing! |
| 20 | Make the emitter. |

### Make the emitter

An **emitter** is a thing that throws out sparkles, like a fountain.

```python title="main.py" linenums="22"
    def load_emitter(self):
        emitter_system = self.ids.emitter
        data = {'number_of_particles': 1000, 'texture': 'star3', 'paused': False,
            'pos_variance': (150., 150.), 'life_span_variance': 2.0, 'speed_variance': 50.}
        eff_id = emitter_system.load_effect_from_data(data, 'effect_test')
        comp_args = {
            'position': (200., 200.),
            'rotate': 0.,
            'emitters': ['effect_test'],
            # 'renderer': {'texture': 'star2'},
            }
        self.gameworld.init_entity(comp_args, ['position', 'rotate',
            'emitters'])
```

| Line | What it does |
|---|---|
| 22 | The job that makes our emitter. |
| 23 | Find the helper called `emitter` in the kv file. |
| 24 | Our wish list: 1000 sparkles, with the picture `star3`, and start right away. |
| 25 | `variance` means "how different are they?" They start up to 150 away from the middle, some live 2 seconds longer than others, and some are faster. |
| 26 | Give the wish list to the helper, and call it `effect_test`. |
| 27 | Open the toy box. Now we put the components in: |
| 28 | its place: 200 to the right, and 200 up, |
| 29 | its angle: not turned, |
| 30 | and what it throws: our wish list from above. |
| 31–32 | This line is switched off. It would show a star in the middle. |
| 33 | Give the box to the game. The list says in which order the helpers look at it... |
| 34 | ...and this is the last one. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="36"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['particle_renderer', 'renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['particle_renderer', 'renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 36 | A job that describes our states. |
| 37 | Make a new state, and call it `main`. |
| 38 | Which helpers may draw now? The one for the sparkles, and the normal one. |
| 39 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 40 | Which helpers must be awake now? These: `'particle_renderer', 'renderer'`. |
| 41 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="43"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 43 | The job that starts the game. |
| 44 | "The game is now in the state `main`." From here on, you see something. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="47"
class YourAppNameApp(App):
    def build(self):
        pass
```

| Line | What it does |
|---|---|
| 47 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 48 | Kivy calls this job to build the app. |
| 49 | "Do nothing." The kv file already says that the game must be shown. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="52"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 52 | "Did somebody start this file?" Then do the next line. |
| 53 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="3"
TestGame:
```

| Line | What it does |
|---|---|
| 3 | Make our game, and put it in the window. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="5"
<TestGame>:
    gameworld: gameworld
```

| Line | What it does |
|---|---|
| 5 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 6 | A shortcut. Python can now say `self.gameworld`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="7"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        size_of_entity_block: 128
        system_count: 12
        zones: {'general': 10000, 'particles': 10000}
```

| Line | What it does |
|---|---|
| 7 | Make the game world. |
| 8 | Its name in this file. |
| 9 | This is the helper that shows the pages. We make it further down. |
| 10 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 11 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 12 | About how many helpers we have. KivEnt keeps places free for them. |
| 13 | A **zone** is a room. `general` is for normal things, and `particles` is for the sparkles. Each has place for 10000. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="14"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general', 'particles']
            size_of_component_block: 128
```

| Line | What it does |
|---|---|
| 14 | Make the helper that knows where things are. |
| 15 | Its name is `position`. Python uses this name too. |
| 16 | It works for our game world. |
| 17 | It looks after both rooms. |
| 18 | How big its blocks of memory are, in KiB. You can leave it like this. |

### Helper: which way does it point?

```yaml title="yourappname.kv" linenums="19"
        RotateSystem2D:
            gameworld: gameworld
            zones: ['general', 'particles']
```

| Line | What it does |
|---|---|
| 19 | Make the helper that knows which way things point. |
| 20 | It works for our game world. |
| 21 | It looks after both rooms. |

### Helper: how big is it?

```yaml title="yourappname.kv" linenums="22"
        ScaleSystem2D:
            gameworld: gameworld
            zones: ['general', 'particles']
```

| Line | What it does |
|---|---|
| 22 | Make the helper that knows how big things are. |
| 23 | It works for our game world. |
| 24 | It looks after both rooms. |

### Helper: which color?

```yaml title="yourappname.kv" linenums="25"
        ColorSystem:
            gameworld: gameworld
            zones: ['general', 'particles']
```

| Line | What it does |
|---|---|
| 25 | Make the helper that knows the color of things. |
| 26 | It works for our game world. |
| 27 | It looks after both rooms. |

### Helper: the sparkles

```yaml title="yourappname.kv" linenums="28"
        ParticleSystem:
            id: particles
            gameworld: gameworld
            zones: ['particles']
            particle_zone: 'particles'
```

| Line | What it does |
|---|---|
| 28 | Make the helper that moves all the sparkles, and makes them fade away. |
| 29 | Its name in this file. |
| 30 | It works for our game world. |
| 31 | It looks after the things in the room `particles`. |
| 32 | New sparkles go in the room `particles`. |

### Helper: draw the sparkles

```yaml title="yourappname.kv" linenums="33"
        ParticleRenderer:
            gameworld: gameworld
            zones: ['particles']
            shader_source: 'assets/glsl/positionrotatecolorscale.glsl'
            frame_count: 3
            updateable: True
```

| Line | What it does |
|---|---|
| 33 | Make the helper that draws the sparkles. |
| 34 | It works for our game world. |
| 35 | It looks after the things in the room `particles`. |
| 36 | Use `positionrotatecolorscale.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 37 | Use 3 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 38 | "Yes, call me again and again!" It does its work many times each second. |

### Helper: the emitter

```yaml title="yourappname.kv" linenums="39"
        EmitterSystem:
            id: emitter
            gameworld: gameworld
            zones: ['general']
            particle_system: particles.__self__
```

| Line | What it does |
|---|---|
| 39 | Make the helper that throws out sparkles. |
| 40 | Its name in this file. Python used it above, in `self.ids.emitter`. |
| 41 | It works for our game world. |
| 42 | It looks after the things in the room `general`. |
| 43 | It gives its sparkles to the helper called `particles`. `__self__` means "the real one". |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="44"
        Renderer:
            zones: ['general']
            gameworld: gameworld
            shader_source: 'assets/glsl/positionshader.glsl'
            frame_count: 3
            updateable: True
```

| Line | What it does |
|---|---|
| 44 | Make the helper that draws. |
| 45 | It looks after the things in the room `general`. |
| 46 | It works for our game world. |
| 47 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 48 | Use 3 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 49 | "Yes, call me again and again!" It does its work many times each second. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="50"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
        GameScreen:
            name: 'main'
```

| Line | What it does |
|---|---|
| 50 | Make the helper that shows the pages. |
| 51 | Its name in this file. The game world used this name above. |
| 52 | As big as the thing it is in. |
| 53 | At the same place as the thing it is in. |
| 54 | A shortcut. Python can now say `self.gameworld`. |
| 55 | One page. |
| 56 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make fire colors.** Go to line 24 of `main.py`, and add a new line under it. The sparkles start orange, and turn into
nothing:

```text
            'start_color': (255, 120, 0, 255), 'end_color': (255, 0, 0, 0),
```

!!! success "Magic!"
    One emitter, a thousand sparkles.
