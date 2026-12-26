---
title: "Bump!"
description: Give things a shape and a weight, and the physics lets them bump.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/bumping.md instead. -->

# 4. Bump!

**A hundred asteroids, and they all bump.**

![Gray asteroids fly around and bounce off each other](../images/tutorial/bumping.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/4_adding_physics_objects
    python main.py
    ```

2. Press **Draw Some Stuff**. Press it again!

## The idea

You don't have to work out how things bump. You only tell the bump helper three things: what shape it is, how heavy it is, and how fast it goes.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from kivy.app import App
from kivy.uix.widget import Widget
from kivy.clock import Clock
from kivy.core.window import Window
from random import randint, choice
from math import radians, pi, sin, cos
import kivent_core
import kivent_cymunk
from kivent_core.gameworld import GameWorld
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.renderers import RotateRenderer
from kivent_core.systems.position_systems import PositionSystem2D
from kivent_core.systems.rotate_systems import RotateSystem2D
from kivy.properties import StringProperty, NumericProperty
from functools import partial
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. |
| 5 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. This example only uses `randint`. |
| 6 | Tools for angles. We only use `radians` here. It turns degrees (a full turn is 360) into the numbers that computers like. |
| 7 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 8 | Get KivEnt's **bumping** helpers. |
| 9 | `GameWorld` is the box that everything lives in. |
| 10 | `texture_manager` looks after all the pictures. |
| 11 | The helper that **draws** things, also when they are turned. |
| 12 | The helper that knows **where** things are. |
| 13 | The helper that knows which way things **point**. |
| 14 | One holds words, the other holds a number. When they change, the screen changes too. |
| 15 | A tool for the line that is switched off further down. |
| 16 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="18"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'background_objects.atlas'))
```

| Line | What it does |
|---|---|
| 18 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 19 | The name of the sheet. It has pictures of stars and an asteroid. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="22"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['cymunk_physics', 'rotate_renderer', 'rotate', 'position',],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 22 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 23 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 24 | Wake up the helpers. In the next line, we tell which ones. |
| 25 | The names of the helpers. You will see the same names in the kv file. |
| 26 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="28"
    def init_game(self):
        self.setup_states()
        self.set_state()
```

| Line | What it does |
|---|---|
| 28 | The job that starts when all the helpers are awake. |
| 29 | Tell the game what "playing" means. |
| 30 | Start playing! |

### Take one away

This job can delete an asteroid. The game doesn't use it now, but you can: see the line with `#` in the next part.

```python title="main.py" linenums="32"
    def destroy_created_entity(self, ent_id, dt):
        self.gameworld.remove_entity(ent_id)
        self.app.count -= 1
```

| Line | What it does |
|---|---|
| 32 | A job that needs a number: *which* asteroid must go? |
| 33 | Take that box out of the game. |
| 34 | Count one less. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="36"
    def draw_some_stuff(self):
        size = Window.size
        w, h = size
        delete_time = 2.5
        create_asteroid = self.create_asteroid
        destroy_ent = self.destroy_created_entity
        for x in range(100):
            pos = (randint(0, int(w)), randint(0, int(h)))
            ent_id = create_asteroid(pos)
            #Clock.schedule_once(partial(destroy_ent, ent_id), delete_time)
        self.app.count += 100
```

| Line | What it does |
|---|---|
| 36 | The job that makes the things you see. |
| 37 | How big is the window? |
| 38 | `w` is the width, and `h` is the height. |
| 39 | After how many seconds must an asteroid go away? Only the switched-off line uses it. |
| 40 | A short name for the job that makes one asteroid. |
| 41 | A short name for the job that takes one away. |
| 42 | Do the lines below 100 times. |
| 43 | Pick a place somewhere in the window. |
| 44 | Make an asteroid there. We get its number back. |
| 45 | This line is switched off. Take away the `#`, and every asteroid goes away after 2.5 seconds. |
| 46 | Count 100 more. You see this number in the window. |

### Make one asteroid

This is the longest part. We only fill in a form: how fast, which shape, which picture.

```python title="main.py" linenums="48"
    def create_asteroid(self, pos):
        x_vel = randint(-500, 500)
        y_vel = randint(-500, 500)
        angle = radians(randint(-360, 360))
        angular_velocity = radians(randint(-150, -150))
        shape_dict = {
            'inner_radius': 0, 'outer_radius': 20,
            'mass': 50, 'offset': (0, 0)
            }
        col_shape = {
            'shape_type': 'circle', 'elasticity': .5,
            'collision_type': 1, 'shape_info': shape_dict, 'friction': 1.0
            }
        col_shapes = [col_shape]
        physics_component = {'main_shape': 'circle',
                            'velocity': (x_vel, y_vel),
                            'position': pos, 'angle': angle,
                            'angular_velocity': angular_velocity,
                            'vel_limit': 250,
                            'ang_vel_limit': radians(200),
                            'mass': 50, 'col_shapes': col_shapes}
        create_component_dict = {
            'cymunk_physics': physics_component,
            'rotate_renderer': {
                'texture': 'asteroid1',
                'size': (45, 45),
                'render': True
                },
            'position': pos,
            'rotate': 0, }
        component_order = ['position', 'rotate', 'rotate_renderer',
            'cymunk_physics',]
        return self.gameworld.init_entity(
            create_component_dict, component_order)
```

| Line | What it does |
|---|---|
| 48 | The job that makes one asteroid. `pos` is where. |
| 49 | How fast to the right? Less than 0 is to the left. |
| 50 | How fast up? Less than 0 is down. |
| 51 | How is it turned? Any angle is fine. |
| 52 | How fast does it spin? Both numbers are the same, so it's always -150 degrees each second. |
| 53 | Now the part that bumps: |
| 54 | it has no hole (0), and it is 20 from the middle to the edge. |
| 55–56 | It weighs 50, and it sits right in the middle. |
| 57 | What is that part like? |
| 58 | It is a circle, and a bit bouncy. 0 is not bouncy at all. |
| 59–60 | It is in team 1, it has the size from above, and it is rough. |
| 61 | A list of all the parts that bump. We have only one. |
| 62 | Now the component for the bump helper. It is a circle. |
| 63 | How fast it goes: the two numbers from above. |
| 64 | Where it starts, and how it is turned. |
| 65 | How fast it spins. |
| 66 | It can never go faster than 250. |
| 67 | It can never spin faster than 200 degrees each second. |
| 68 | It weighs 50, and these are the parts that bump. |
| 69 | Open the toy box. Now we put the components in: |
| 70 | how it moves and bumps, |
| 71 | how it looks: |
| 72 | the picture is `asteroid1`, |
| 73 | 45 wide and 45 high, |
| 74–75 | and yes, please draw it, |
| 76 | its place, |
| 77 | and its angle. |
| 78 | In which order do the helpers look at the box? First its place, its angle and its picture... |
| 79 | ...and the bump helper last. It needs the others. |
| 80 | Give the box to the game, and give back its number. |
| 81 | This is the box, and this is the order. |

### A spare job

```python title="main.py" linenums="83"
    def update(self, dt):
        self.gameworld.update(dt)
```

| Line | What it does |
|---|---|
| 83 | A job that moves the game on a little. KivEnt already does this by itself, so nobody calls it here. |
| 84 | "Game world, do your work." |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="86"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['rotate_renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['rotate_renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 86 | A job that describes our states. |
| 87 | Make a new state, and call it `main`. |
| 88 | Which helpers may draw now? The one called `rotate_renderer`. |
| 89 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 90 | Which helpers must be awake now? These: `'rotate_renderer'`. |
| 91 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="93"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 93 | The job that starts the game. |
| 94 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="97"
class DebugPanel(Widget):
    fps = StringProperty(None)

    def __init__(self, **kwargs):
        super(DebugPanel, self).__init__(**kwargs)
        Clock.schedule_once(self.update_fps)

    def update_fps(self,dt):
        self.fps = str(int(Clock.get_fps()))
        Clock.schedule_once(self.update_fps, .05)
```

| Line | What it does |
|---|---|
| 97 | The plan of a little text box. |
| 98 | A place for the words. It's empty at first. |
| 100 | This job is done when the box is made. |
| 101 | First let `Widget` do its own start. Never forget this line! |
| 102 | Alarm clock: "do `update_fps` as soon as you can". |
| 104 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 105 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 106 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="108"
class YourAppNameApp(App):
    count = NumericProperty(0)
```

| Line | What it does |
|---|---|
| 108 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 109 | A number that counts our things. It starts at 0. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="112"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 112 | "Did somebody start this file?" Then do the next line. |
| 113 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
#:import path os.path
#:import dirname os.path.dirname
#:import main __main__
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |
| 2 | Get the tool `path`, to find files. |
| 3 | Get the tool `dirname`. It gives you the folder of a file. |
| 4 | `main` is now our Python file. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="6"
TestGame:
```

| Line | What it does |
|---|---|
| 6 | Make our game, and put it in the window. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="8"
<TestGame>:
    gameworld: gameworld
    app: app
```

| Line | What it does |
|---|---|
| 8 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 9 | A shortcut. Python can now say `self.gameworld`. |
| 10 | A shortcut to the app. Python can now say `self.app`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="11"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        zones: {'general': 20000}
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | A **zone** is a room. We make one room called `general`, with place for 20000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="16"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 16 | Make the helper that knows where things are. |
| 17 | Its name is `position`. Python uses this name too. |
| 18 | It works for our game world. |
| 19 | It looks after the things in the room `general`. |

### Helper: which way does it point?

```yaml title="yourappname.kv" linenums="20"
        RotateSystem2D:
            system_id: 'rotate'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 20 | Make the helper that knows which way things point. |
| 21 | Its name is `rotate`. Python uses this name too. |
| 22 | It works for our game world. |
| 23 | It looks after the things in the room `general`. |

### Helper: draw it, also when it is turned!

```yaml title="yourappname.kv" linenums="24"
        RotateRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: path.join(dirname(dirname(path.abspath(main.__file__))), 'assets', 'glsl', 'positionrotateshader.glsl')
```

| Line | What it does |
|---|---|
| 24 | Make the helper that draws things that can turn. |
| 25 | It works for our game world. |
| 26 | It looks after the things in the room `general`. |
| 27 | Where to find `positionrotateshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: bump!

```yaml title="yourappname.kv" linenums="28"
        CymunkPhysics:
            gameworld: root.gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 28 | Make the helper that moves things, and makes them bump. |
| 29 | It works for our game world. |
| 30 | It looks after the things in the room `general`. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="31"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 31 | Make the helper that shows the pages. |
| 32 | Its name in this file. The game world used this name above. |
| 33 | As big as the thing it is in. |
| 34 | At the same place as the thing it is in. |
| 35 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="37"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 37 | The rule for the helper that shows the pages. |
| 38 | It has one page: `MainScreen`. |
| 39 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="41"
<MainScreen@GameScreen>:
    name: 'main'
    FloatLayout:
        Button:
            text: 'Draw Some Stuff'
            size_hint: (.2, .1)
            pos_hint: {'x': .025, 'y': .025}
            on_release: app.root.draw_some_stuff()
        DebugPanel:
            size_hint: (.2, .1)
            pos_hint: {'x': .225, 'y': .025}
        Label:
            text: str(app.count)
            size_hint: (.2, .1)
            font_size: 24
            pos_hint: {'x': .425, 'y': .025}
```

| Line | What it does |
|---|---|
| 41 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 42 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 43 | A box where you can put things at any place. |
| 44 | A button that you can press. |
| 45 | The words on the button. |
| 46 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 47 | Where? .025 of the page from the left, and .025 from the bottom. |
| 48 | When you let go of the button, do the job `draw_some_stuff`. |
| 49 | Put our little FPS box in it. |
| 50 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 51 | Where? .225 of the page from the left, and .025 from the bottom. |
| 52 | A `Label` shows words. |
| 53 | Show how many things we made. When `count` changes, the words change by themselves. |
| 54 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 55 | How big are the letters? |
| 56 | Where? .425 of the page from the left, and .025 from the bottom. |

### How does the FPS box look?

```yaml title="yourappname.kv" linenums="58"
<DebugPanel>:
    Label:
        pos: root.pos
        size: root.size
        font_size: root.size[1]*.5
        halign: 'center'
        valign: 'middle'
        color: (1,1,1,1)
        text: 'FPS: ' + root.fps if root.fps != None else 'FPS:'
```

| Line | What it does |
|---|---|
| 58 | The rule for our little FPS box. |
| 59 | A `Label` shows words. |
| 60 | At the same place as the thing it is in. |
| 61 | As big as the thing it is in. |
| 62 | How big are the letters? Half as high as the box. |
| 63 | Put the words in the middle, from left to right. |
| 64 | Put the words in the middle, from top to bottom. |
| 65 | White letters. |
| 66 | The words. Do we know how fast we are? Then show the number too. If not, show only `FPS:`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make them all fly up.** In line 49 of `main.py`, change `x_vel = randint(-500, 500)` to `x_vel = 0`. In line 50 of `main.py`, change `y_vel = randint(-500, 500)` to `y_vel = 200`.
Then press the button.

!!! success "Bump, bump, bump!"
    You say what a thing is like. The helper does the hard sums.
