---
title: Look around
description: Move a camera through a world that is bigger than the window.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/looking.md instead. -->

# 6. Look around

**The world is bigger than your window.**

![The view moves over a field of asteroids](../images/tutorial/looking.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/6_controlling_the_viewing_area
    python main.py
    ```

2. Press **Draw Some Stuff**. Then hold an *empty* place, and pull. The whole world moves!

## The idea

Think of a camera. The world is big, and the camera sees one part of it. You move the camera, not the world.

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
from kivent_cymunk.interaction import CymunkTouchSystem
from kivy.properties import StringProperty, NumericProperty
from functools import partial
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. This example doesn't use it. |
| 5 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. This example only uses `randint`. |
| 6 | Tools for angles. We only use `radians` here. It turns degrees (a full turn is 360) into the numbers that computers like. |
| 7 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 8 | Get KivEnt's **bumping** helpers. |
| 9 | `GameWorld` is the box that everything lives in. |
| 10 | `texture_manager` looks after all the pictures. |
| 11 | The helper that **draws** things, also when they are turned. |
| 12 | The helper that knows **where** things are. |
| 13 | The helper that knows which way things **point**. |
| 14 | The helper that lets you **grab** things. |
| 15 | One holds words, the other holds a number. When they change, the screen changes too. |
| 16 | A tool for the line that is switched off further down. |
| 17 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="19"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'background_objects.atlas'))
```

| Line | What it does |
|---|---|
| 19 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 20 | The name of the sheet. It has pictures of stars and an asteroid. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="24"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['cymunk_physics', 'rotate_renderer', 'rotate', 'position',
            'cymunk_touch', 'camera1'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 24 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 25 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 26 | Wake up the helpers. In the next line, we tell which ones. |
| 27 | The names of the helpers. You will see the same names in the kv file. |
| 28 | The helper to grab things, and a new one: the camera. |
| 29 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="31"
    def init_game(self):
        self.setup_states()
        self.set_state()
```

| Line | What it does |
|---|---|
| 31 | The job that starts when all the helpers are awake. |
| 32 | Tell the game what "playing" means. |
| 33 | Start playing! |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="35"
    def draw_some_stuff(self):
        gameview = self.gameworld.system_manager['camera1']
        x, y = int(-gameview.camera_pos[0]), int(-gameview.camera_pos[1])
        w, h =  int(gameview.size[0] + x), int(gameview.size[1] + y)
        create_asteroid = self.create_asteroid
        for i in range(100):
            pos = (randint(x, w), randint(y, h))
            ent_id = create_asteroid(pos)
        self.app.count += 100
```

| Line | What it does |
|---|---|
| 35 | The job that makes the things you see. |
| 36 | Find the camera, and give it a short name. |
| 37 | Where is the camera looking? `x` and `y` are the left and the bottom of what you see. The camera counts the other way around, so we need the `-`. |
| 38 | And `w` and `h` are the right and the top of what you see. |
| 39 | A short name for the job that makes one asteroid. |
| 40 | Do the lines below 100 times. `i` counts along: 0, 1, 2... |
| 41 | Pick a place that the camera can see. |
| 42 | Make an asteroid there. We get its number back. |
| 43 | Count 100 more. You see this number in the window. |

### Make one asteroid

This is the longest part. We only fill in a form: how fast, which shape, which picture.

```python title="main.py" linenums="45"
    def create_asteroid(self, pos):
        x_vel = randint(-500, 500)
        y_vel = randint(-500, 500)
        angle = radians(randint(-360, 360))
        angular_velocity = radians(randint(-150, -150))
        shape_dict = {'inner_radius': 0, 'outer_radius': 22,
            'mass': 50, 'offset': (0, 0)}
        col_shape = {'shape_type': 'circle', 'elasticity': .5,
            'collision_type': 1, 'shape_info': shape_dict, 'friction': 1.0}
        col_shapes = [col_shape]
        physics_component = {'main_shape': 'circle',
            'velocity': (x_vel, y_vel),
            'position': pos, 'angle': angle,
            'angular_velocity': angular_velocity,
            'vel_limit': 250,
            'ang_vel_limit': radians(200),
            'mass': 50, 'col_shapes': col_shapes}
        create_component_dict = {'cymunk_physics': physics_component,
            'rotate_renderer': {'texture': 'asteroid1',
            'size': (45, 45),
            'render': True},
            'position': pos, 'rotate': 0, }
        component_order = ['position', 'rotate', 'rotate_renderer',
            'cymunk_physics',]
        return self.gameworld.init_entity(
            create_component_dict, component_order)
```

| Line | What it does |
|---|---|
| 45 | The job that makes one asteroid. `pos` is where. |
| 46 | How fast to the right? Less than 0 is to the left. |
| 47 | How fast up? Less than 0 is down. |
| 48 | How is it turned? Any angle is fine. |
| 49 | How fast does it spin? Both numbers are the same, so it's always -150 degrees each second. |
| 50 | Now the part that bumps. It has no hole (0), and it is 22 from the middle to the edge. |
| 51 | It weighs 50, and it sits right in the middle. |
| 52 | What is that part like? It is a circle, and a bit bouncy. 0 is not bouncy at all. |
| 53 | It is in team 1, it has the size from above, and it is rough. |
| 54 | A list of all the parts that bump. We have only one. |
| 55 | Now the component for the bump helper. It is a circle. |
| 56 | How fast it goes: the two numbers from above. |
| 57 | Where it starts, and how it is turned. |
| 58 | How fast it spins. |
| 59 | It can never go faster than 250. |
| 60 | It can never spin faster than 200 degrees each second. |
| 61 | It weighs 50, and these are the parts that bump. |
| 62 | Open the toy box. Now we put the components in. First, how it moves and bumps, |
| 63 | then how it looks: the picture is `asteroid1`, |
| 64 | 45 wide and 45 high, |
| 65 | and yes, please draw it, |
| 66 | and last its place and its angle. |
| 67 | In which order do the helpers look at the box? First its place, its angle and its picture... |
| 68 | ...and the bump helper last. It needs the others. |
| 69 | Give the box to the game, and give back its number. |
| 70 | This is the box, and this is the order. |

### A spare job

```python title="main.py" linenums="72"
    def update(self, dt):
        self.gameworld.update(dt)
```

| Line | What it does |
|---|---|
| 72 | A job that moves the game on a little. KivEnt already does this by itself, so nobody calls it here. |
| 73 | "Game world, do your work." |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="75"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['rotate_renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['rotate_renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 75 | A job that describes our states. |
| 76 | Make a new state, and call it `main`. |
| 77 | Which helpers may draw now? The one called `rotate_renderer`. |
| 78 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 79 | Which helpers must be awake now? These: `'rotate_renderer'`. |
| 80 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="82"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 82 | The job that starts the game. |
| 83 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="86"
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
| 86 | The plan of a little text box. |
| 87 | A place for the words. It's empty at first. |
| 89 | This job is done when the box is made. |
| 90 | First let `Widget` do its own start. Never forget this line! |
| 91 | Alarm clock: "do `update_fps` as soon as you can". |
| 93 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 94 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 95 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="97"
class YourAppNameApp(App):
    count = NumericProperty(0)
```

| Line | What it does |
|---|---|
| 97 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 98 | A number that counts our things. It starts at 0. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="101"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 101 | "Did somebody start this file?" Then do the next line. |
| 102 | Make the app and run it. The window opens! |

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
        zones: {'general': 10000, 'touch': 100}
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | A **zone** is a room. `general` has place for 10000 things. `touch` is a small room for 100 fingers. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="16"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general', 'touch']
```

| Line | What it does |
|---|---|
| 16 | Make the helper that knows where things are. |
| 17 | Its name is `position`. Python uses this name too. |
| 18 | It works for our game world. |
| 19 | It looks after two rooms: `general` and `touch`. |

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
            gameview: 'camera1'
```

| Line | What it does |
|---|---|
| 24 | Make the helper that draws things that can turn. |
| 25 | It works for our game world. |
| 26 | It looks after the things in the room `general`. |
| 27 | Where to find `positionrotateshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 28 | Look at the world through the camera called `camera1`. |

### Helper: bump!

```yaml title="yourappname.kv" linenums="29"
        CymunkPhysics:
            gameworld: root.gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 29 | Make the helper that moves things, and makes them bump. |
| 30 | It works for our game world. |
| 31 | It looks after the things in the room `general`. |

### Helper: grab it!

```yaml title="yourappname.kv" linenums="32"
        CymunkTouchSystem:
            gameworld: root.gameworld
            zones: ['touch']
            zone_to_use: 'touch'
            physics_system: 'cymunk_physics'
            touch_radius: 30
            gameview: 'camera1'
```

| Line | What it does |
|---|---|
| 32 | Make the helper that lets you grab things. When you touch, it makes a ball under your finger that you can't see. The ball holds on to what you touch. |
| 33 | It works for our game world. |
| 34 | It looks after the things in the room `touch`. |
| 35 | Put those balls in the room `touch`. |
| 36 | You can grab the things of this bump helper. |
| 37 | How big is your finger? You can miss by 30, and still grab something. |
| 38 | Look at the world through the camera called `camera1`. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="39"
        GameView:
            system_id: 'camera1'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            pos: root.pos
            do_scroll_lock: False
            updateable: True
```

| Line | What it does |
|---|---|
| 39 | Make a camera. |
| 40 | Its name is `camera1`. Python uses this name too. |
| 41 | It works for our game world. |
| 42 | The picture of the camera is as big as the game. |
| 43 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 44 | At the same place as the game. |
| 45 | The camera may go anywhere. With `True`, it must stay inside the map. |
| 46 | "Yes, call me again and again!" It does its work many times each second. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="47"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 47 | Make the helper that shows the pages. |
| 48 | Its name in this file. The game world used this name above. |
| 49 | As big as the thing it is in. |
| 50 | At the same place as the thing it is in. |
| 51 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="53"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 53 | The rule for the helper that shows the pages. |
| 54 | It has one page: `MainScreen`. |
| 55 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="57"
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
| 57 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 58 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 59 | A box where you can put things at any place. |
| 60 | A button that you can press. |
| 61 | The words on the button. |
| 62 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 63 | Where? .025 of the page from the left, and .025 from the bottom. |
| 64 | When you let go of the button, do the job `draw_some_stuff`. |
| 65 | Put our little FPS box in it. |
| 66 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 67 | Where? .225 of the page from the left, and .025 from the bottom. |
| 68 | A `Label` shows words. |
| 69 | Show how many things we made. When `count` changes, the words change by themselves. |
| 70 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 71 | How big are the letters? |
| 72 | Where? .425 of the page from the left, and .025 from the bottom. |

### How does the FPS box look?

```yaml title="yourappname.kv" linenums="74"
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
| 74 | The rule for our little FPS box. |
| 75 | A `Label` shows words. |
| 76 | At the same place as the thing it is in. |
| 77 | As big as the thing it is in. |
| 78 | How big are the letters? Half as high as the box. |
| 79 | Put the words in the middle, from left to right. |
| 80 | Put the words in the middle, from top to bottom. |
| 81 | White letters. |
| 82 | The words. Do we know how fast we are? Then show the number too. If not, show only `FPS:`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Look from close by.** Go to line 40 of `yourappname.kv`, and add a new line under it:

```text hl_lines="3"
        GameView:
            system_id: 'camera1'
            camera_scale: .5
```

Less than 1 is closer. More than 1 is further away.

!!! success "You are the camera now!"
    Big worlds, here we come.
