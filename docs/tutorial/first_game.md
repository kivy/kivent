---
title: Your first game
description: Tap the window, and asteroids fly and bump. Your first KivEnt game, line by line.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/first_game.md instead. -->

# 1. Your first game

**Tap the screen. Pop! An asteroid.**

![Asteroids appear where you tap, and bounce off each other](../images/tutorial/first_game.gif){ .game }

## Play it

1. Copy this code into a new file. Name it `first_game.py`, and put it in the
   `examples` folder.

    ??? example "The whole game"
        ```python
        --8<-- "first_game.py"
        ```

2. Type this:

    ```bash
    cd examples
    python first_game.py
    ```

3. Tap the window. :tada:

## The idea

A game is a box full of things, and a few helpers that look after them. We need four helpers here: one knows **where** things are, one knows which way they **point**, one **draws** them, and one makes them **bump**.

## The code: `first_game.py`

Now we read the whole game together, part by part. The numbers next to the code are the same as the numbers in your file.

[Is this your first code? Read this first.](reading_code.md)

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="first_game.py" linenums="1"
from random import randint

import kivent_core
import kivent_cymunk
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.lang import Builder
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | `randint` picks a whole number for us, like throwing dice. |
| 3 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 4 | Get KivEnt's **bumping** helpers. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | `App` is an empty app. We build our game on top of it. |
| 7 | `Builder` reads the kv words, which describe how things look. |
| 8 | A `Widget` is an empty thing on the screen. Our game will be one. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="first_game.py" linenums="10"
# 1. Load the pictures
texture_manager.load_atlas('assets/background_objects.atlas')
```

| Line | What it does |
|---|---|
| 10 | A note for people. Python skips it. |
| 11 | Load the sheet of stickers. One of the pictures is called `asteroid1`. |

### Describe the game

This part is not Python, but **kv**. That is Kivy's own little language, and it says how things look. Everything that is moved to the right belongs to the line above it.

```python title="first_game.py" linenums="13"
# 2. Describe the game world and its systems
Builder.load_string('''
<Game>:
```

| Line | What it does |
|---|---|
| 13 | A note for people. Python skips it. |
| 14 | "Kivy, please read these words." The three quotes `'''` start a long text. |
| 15 | The rule for our game: "every `Game` looks like this". |

### The game world

This is the big box. All the helpers live in it.

```python title="first_game.py" linenums="16"
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024  # KiB of memory for the game
        zones: {'general': 1000}
```

| Line | What it does |
|---|---|
| 16 | Make the game world: the big box that everything lives in. |
| 17 | Its name in this file. |
| 18 | This is the helper that shows the pages. We make it further down. |
| 19 | How much memory the game may use. If your game gets much bigger, make this number bigger. |
| 20 | A **zone** is a room. We make one room called `general`, with place for 1000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```python title="first_game.py" linenums="21"
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 21 | Make the helper that knows where things are. |
| 22 | It works for our game world. |
| 23 | It looks after the things in the room `general`. |

### Helper: which way does it point?

```python title="first_game.py" linenums="24"
        RotateSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 24 | Make the helper that knows which way things point. |
| 25 | It works for our game world. |
| 26 | It looks after the things in the room `general`. |

### Helper: draw it, also when it is turned!

```python title="first_game.py" linenums="27"
        RotateRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionrotateshader.glsl'
```

| Line | What it does |
|---|---|
| 27 | Make the helper that draws things that can turn. |
| 28 | It works for our game world. |
| 29 | It looks after the things in the room `general`. |
| 30 | Use `positionrotateshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: bump!

```python title="first_game.py" linenums="31"
        CymunkPhysics:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 31 | Make the helper that moves things, and makes them bump. |
| 32 | It works for our game world. |
| 33 | It looks after the things in the room `general`. |

### The page and the words

A game can have pages: a menu, the game, the end. We need one page.

```python title="first_game.py" linenums="34"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
    Label:
        text: 'Tap to add an asteroid'
        size: root.width, 80
''')
```

| Line | What it does |
|---|---|
| 34 | Make the helper that shows the pages. |
| 35 | Its name in this file. The game world used this name above. |
| 36 | As big as the game. |
| 37 | It works for our game world. |
| 38 | One page. |
| 39 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 40 | A `Label` shows words. |
| 41 | The words that you see. |
| 42 | As wide as the game, and 80 high. |
| 43 | The end of the long text. |

### The game begins

Now we are back in Python. A **class** is a plan, like a drawing of a house. A **def** is one job in that plan.

```python title="first_game.py" linenums="46"
class Game(Widget):
    # 3. Start the systems, then call start_game
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'],
            callback=self.start_game)
```

| Line | What it does |
|---|---|
| 46 | The plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 47 | A note for people. Python skips it. |
| 48 | Kivy calls this job by itself, when the kv words have been read. `self` means "this game". |
| 49 | Find the thing called `gameworld` in the kv words, and remember it. |
| 50 | Wake up the helpers. In the next line, we tell which ones. |
| 51 | The names of the four helpers. |
| 52 | "When everybody is awake, do the job `start_game`." |

### Start playing

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="first_game.py" linenums="54"
    def start_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['rotate_renderer'])
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 54 | The job that starts when all the helpers are awake. |
| 55 | Make a new state. |
| 56 | Its name is `main`, and it shows the page `main`. |
| 57 | Which helper may draw now? The one called `rotate_renderer`. |
| 58 | "The game is now in the state `main`." From here on, you see something. |

### Tap! Make an asteroid

Remember the toy box? We make a box, put four things in, and give it to the game.

```python title="first_game.py" linenums="60"
    # 4. Add an asteroid: one entity made of four components
    def on_touch_down(self, touch):
        circle = {
            'shape_type': 'circle', 'collision_type': 1,
            'elasticity': 0.8, 'friction': 0.5,
            'shape_info': {'inner_radius': 0, 'outer_radius': 40,
                           'mass': 10, 'offset': (0, 0)}}
        components = {
            'position': touch.pos,
            'rotate': 0,
            'rotate_renderer': {'texture': 'asteroid1', 'size': (90, 90)},
            'cymunk_physics': {
                'main_shape': 'circle', 'col_shapes': [circle], 'mass': 10,
                'position': touch.pos, 'angle': 0, 'angular_velocity': 1,
                'velocity': (randint(-200, 200), randint(-200, 200))}}
        self.gameworld.init_entity(
            components,
            ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'])
```

| Line | What it does |
|---|---|
| 60 | A note for people. Python skips it. |
| 61 | Kivy calls this job when you tap. `touch` knows where your finger is. |
| 62 | First we describe the part that bumps: |
| 63 | it is a circle. `collision_type` is the number of its team, and everybody is in team 1. |
| 64 | `elasticity` is how bouncy it is. `friction` is how rough it is. |
| 65 | It has no hole (0), and it is 40 from the middle to the edge. |
| 66 | It weighs 10, and it sits right in the middle. |
| 67 | Open the box. Now we put the components in: |
| 68 | its place: under your finger, |
| 69 | its angle: not turned, |
| 70 | its picture: `asteroid1`, 90 wide and 90 high, |
| 71 | and how it moves and bumps: |
| 72 | it is the circle that we made above, and it weighs 10. |
| 73 | It starts under your finger, not turned, and spins slowly. |
| 74 | How fast does it go? We throw dice: one number for left or right, one for up or down. |
| 75 | Give the box to the game! |
| 76 | This is the box... |
| 77 | ...and in this order the helpers look at it. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="first_game.py" linenums="80"
class FirstGameApp(App):
    def build(self):
        return Game()
```

| Line | What it does |
|---|---|
| 80 | The plan of our app. |
| 81 | Kivy calls this job to build the app. |
| 82 | Make our game, and hand it to Kivy. Now it's in the window. |

### Go!

These lines are in almost every Python program.

```python title="first_game.py" linenums="85"
if __name__ == '__main__':
    FirstGameApp().run()
```

| Line | What it does |
|---|---|
| 85 | "Did somebody start this file?" Then do the next line. |
| 86 | Make the app and run it. The window opens! |

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make them fall.** Go to line 33, and add a new line under it:

```text hl_lines="4"
        CymunkPhysics:
            gameworld: gameworld
            zones: ['general']
            gravity: 0, -500
```

![The asteroids fall down](../images/tutorial/first_game_gravity.gif){ .game }

**Make them huge.** In line 70 of `first_game.py`, change `90, 90` to `180, 180`. In line 65 of `first_game.py`, change `'outer_radius': 40` to
`'outer_radius': 80`. The first is the picture, and the second is the part that bumps.

!!! success "You made a game!"
    You know entities, components and systems now. Everything else in KivEnt is
    more of the same.
