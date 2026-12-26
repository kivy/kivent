---
title: "The haunted forest, step 1: the forest"
description: Build a dark forest from three long pictures.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/forest/trees.md instead. -->

# 1. The forest

**First, we need a scary place.**

![A dark forest with purple light behind the trees](../../images/tutorial/forest_1.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_1.py
    ```

2. Look at the forest. Nothing moves yet.

## The idea

The forest is three long pictures, one in front of the other: purple light far away, the trees, and the grass. It's like a puppet show! Two helpers are enough: one knows where the pictures are, and one draws them.

## The code: `step_1.py`

Here is all of it, part by part. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="step_1.py" linenums="1"
"""The haunted forest, step 1"""
from os.path import abspath, dirname, join

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.lang import Builder
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Three quotes make a note for people. Python skips it. |
| 2 | Three tools to find files on your computer. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | `App` is an empty app. We build our game on top of it. |
| 7 | `Builder` reads the kv words, which describe how things look. |
| 8 | A `Widget` is an empty thing on the screen. Our game will be one. |

### Where are the pictures?

```python title="step_1.py" linenums="10"
ASSETS = join(dirname(abspath(__file__)), 'assets')
```

| Line | What it does |
|---|---|
| 10 | `__file__` is this file. The pictures are next to it, in the folder `assets`. We remember the way to that folder. |

### Describe the game

This part is not Python, but **kv**. That is Kivy's own little language, and it says how things look. Everything that is moved to the right belongs to the line above it.

```python title="step_1.py" linenums="13"
Builder.load_string('''
#:import join os.path.join
#:import ASSETS __main__.ASSETS
```

| Line | What it does |
|---|---|
| 13 | "Kivy, please read these words." The three quotes `'''` start a long text. |
| 14 | Get the tool `join`. It puts the name of a folder and a file together. |
| 15 | Get the way to our pictures from the Python part. |

### What is in the game?

```python title="step_1.py" linenums="17"
<Game>:
```

| Line | What it does |
|---|---|
| 17 | The rule for our game: "every `Game` looks like this". |

### The game world

This is the big box. All the helpers live in it.

```python title="step_1.py" linenums="18"
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 1000}
```

| Line | What it does |
|---|---|
| 18 | Make the game world. |
| 19 | Its name in this file. |
| 20 | This is the helper that shows the pages. We make it further down. |
| 21 | How much memory the game may use. If your game gets much bigger, make this number bigger. |
| 22 | A **zone** is a room. We make one room called `general`, with place for 1000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```python title="step_1.py" linenums="23"
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 23 | Make the helper that knows where things are. |
| 24 | It works for our game world. |
| 25 | It looks after the things in the room `general`. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```python title="step_1.py" linenums="26"
        GameView:
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 480 / max(1, root.height)  # always 480 high
            do_scroll: False
            render_system_order: ['scenery']
```

| Line | What it does |
|---|---|
| 26 | Make a camera. |
| 27 | Its name is `camera`. Python uses this name too. |
| 28 | It works for our game world. |
| 29 | The picture of the camera is as big as the game. |
| 30 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 31 | How far away is the camera? We do a little sum, so you always see a forest that is 480 high. It fits a big window, and also a small phone! |
| 32 | You can't pull the camera around with your finger. |
| 33 | Who is drawn? The helper called `scenery`. |

### Helper: draw it!

We need two of them when the game is done: one for the forest at the back, and one for everything that is alive.

```python title="step_1.py" linenums="34"
        Renderer:
            system_id: 'scenery'
            system_names: ['scenery', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, 'position.glsl')
```

| Line | What it does |
|---|---|
| 34 | Make a helper that draws. |
| 35 | Its name is `scenery`. Python uses this name too. |
| 36 | What does it need from the box? The picture and the place. |
| 37 | It works for our game world. |
| 38 | Look at the world through the camera called `camera`. |
| 39 | It looks after the things in the room `general`. |
| 40 | Use `position.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The page

A game can have pages: a menu, the game, the end. We need one page.

```python title="step_1.py" linenums="41"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
''')
```

| Line | What it does |
|---|---|
| 41 | Make the helper that shows the pages. |
| 42 | Its name in this file. The game world used this name above. |
| 43 | As big as the game. |
| 44 | It works for our game world. |
| 45 | One page. |
| 46 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 47 | The end of the long text. |

### The game begins

Now we are back in Python. A **class** is a plan, like a drawing of a house. A **def** is one job in that plan.

```python title="step_1.py" linenums="50"
class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld([
            'position', 'camera', 'scenery'], callback=self.start)
```

| Line | What it does |
|---|---|
| 50 | The plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 51 | Kivy calls this job by itself, when the kv words have been read. `self` means "this game". |
| 52 | Find the thing called `gameworld` in the kv words, and remember it. |
| 53 | Wake up the helpers: |
| 54 | their names. And when everybody is awake, do the job `start`. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="step_1.py" linenums="56"
    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery'])
        self.gameworld.state = 'main'
        self.make_forest()
```

| Line | What it does |
|---|---|
| 56 | The job that starts when all the helpers are awake. |
| 57 | Get the pictures. |
| 58 | A game can be in different **states**: playing, or game over. Make a new state: |
| 59 | its name is `main`, and it shows the page `main`. |
| 60 | Which helper may draw now? The one for the scenery. |
| 61 | "The game is now in the state `main`." The helpers are awake. |
| 62 | Make the forest. |

### Get the pictures

One file holds many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="step_1.py" linenums="64"
    def load_pictures(self):
        pictures = texture_manager.load_atlas(join(ASSETS, 'scenery.atlas'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            self.gameworld.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
```

| Line | What it does |
|---|---|
| 64 | The job that loads the pictures. |
| 65 | Load the sheet with the forest. We get a list with the names of all the pictures. |
| 66 | Do the lines below for every picture. `name` is its name, and `key` is its number. |
| 67 | How wide and how high is it? |
| 68 | Make a rectangle for it to stand on: |
| 69 | just as big, with this picture, and with the same name. |

### Make the forest

The forest is three long pictures, one in front of the other. It's like a puppet show!

```python title="step_1.py" linenums="71"
    def make_forest(self):
        # name, how wide and how high up
        for name, width, y in (
                ('back', 704, 240), ('middle', 704, 240), ('ground', 768, 0)):
            for n in range(4):  # side by side
                self.gameworld.init_entity({
                    'position': (width * (n + .5), y),
                    'scenery': {'texture': name, 'model_key': name},
                }, ['position', 'scenery'])
```

| Line | What it does |
|---|---|
| 71 | The job that makes the forest. |
| 72 | A note for people. Python skips it. |
| 73 | Do the lines below for three pictures. We say the name, how wide it is, and how high up: |
| 74 | the purple light far away, the trees, and the grass. |
| 75 | One picture is too small for the window. So we put four next to each other. |
| 76 | Give a new toy box to the game, and put this in: |
| 77 | its place. Each one starts where the last one ends. (`.5` is there because the place is the *middle* of the picture.) |
| 78 | Its picture and its shape. They have the same name. |
| 79 | In this order the helpers look at the box. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="step_1.py" linenums="82"
class HauntedForestApp(App):
    def build(self):
        return Game()
```

| Line | What it does |
|---|---|
| 82 | The plan of our app. |
| 83 | Kivy calls this job to build the app. |
| 84 | Make our game, and hand it to Kivy. Now it's in the window. |

### Go!

These lines are in almost every Python program.

```python title="step_1.py" linenums="87"
if __name__ == '__main__':
    HauntedForestApp().run()
```

| Line | What it does |
|---|---|
| 87 | "Did somebody start this file?" Then do the next line. |
| 88 | Make the app and run it. The window opens! |

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Take the trees away.** In line 74 of `step_1.py`, delete `('middle', 704, 240), `. Now you can see the purple light behind them.

!!! success "You made a forest!"
    It is a bit quiet. [Let's make it move.](move.md)
