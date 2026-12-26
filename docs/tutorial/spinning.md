---
title: Turn the world
description: Turn the camera with the mouse wheel.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/spinning.md instead. -->

# 15. Turn the world

**Round and round we go!**

![The whole view turns around](../images/tutorial/spinning.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/15_camera_rotate
    python main.py
    ```

2. Press **Draw Some Stuff**. Then turn the wheel of your mouse.

## The idea

The camera from [lesson 6](looking.md) can turn too. When you turn the mouse wheel, we turn the camera a tiny bit.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### What is this?

Three quotes start a long note for people. Python skips it.

```python title="main.py" linenums="1"
"""15_camera_rotate

This example shows off the ability to rotate the camera.
To do this, simply start the example and use the scroll
wheel to rotate the camera.
"""
```

| Line | What it does |
|---|---|
| 1 | The name of the example. |
| 3 | It shows that the camera can turn. |
| 4 | And how do you do it? |
| 5–6 | With the wheel of your mouse. |

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="7"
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
from kivy.logger import Logger
```

| Line | What it does |
|---|---|
| 7 | `App` is an empty app. We build our game on top of it. |
| 8 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 9 | `Clock` is an alarm clock. It can call us later. |
| 10 | `Window` is the window of the game. It knows how wide and how high it is. This example doesn't use it. |
| 11 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. This example only uses `randint`. |
| 12 | Tools for angles. We only use `radians` here. It turns degrees (a full turn is 360) into the numbers that computers like. |
| 13 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 14 | Get KivEnt's **bumping** helpers. |
| 15 | `GameWorld` is the box that everything lives in. |
| 16 | `texture_manager` looks after all the pictures. |
| 17 | The helper that **draws** things, also when they are turned. |
| 18 | The helper that knows **where** things are. |
| 19 | The helper that knows which way things **point**. |
| 20 | The helper that lets you **grab** things. |
| 21 | One holds words, the other holds a number. When they change, the screen changes too. |
| 22 | A tool for the line that is switched off further down. |
| 23 | Three tools to find files on your computer. |
| 24 | A tool that writes messages. This example doesn't use it. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="26"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'background_objects.atlas'))
```

| Line | What it does |
|---|---|
| 26 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 27 | The name of the sheet. It has pictures of stars and an asteroid. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="31"
class TestGame(Widget):
    """Test Game to show off camera rotation functionality."""

    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['cymunk_physics', 'rotate_renderer', 'rotate', 'position',
            'cymunk_touch', 'camera1'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 31 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 32 | A note for people: what is this game for? |
| 34 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 35 | Wake up the helpers. In the next line, we tell which ones. |
| 36 | The names of the helpers. You will see the same names in the kv file. |
| 37 | The helper to grab things, and a new one: the camera. |
| 38 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="40"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.gameview = self.gameworld.system_manager['camera1']
```

| Line | What it does |
|---|---|
| 40 | The job that starts when all the helpers are awake. |
| 41 | Tell the game what "playing" means. |
| 42 | Start playing! |
| 43 | Find the camera, and remember it. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="45"
    def draw_some_stuff(self):
        x, y = int(-self.gameview.camera_pos[0]), int(-self.gameview.camera_pos[1])
        w, h =  int(self.gameview.size[0] + x), int(self.gameview.size[1] + y)
        create_asteroid = self.create_asteroid

        rows_cols = (4, 5)

        # Spread out the drawn asteroids all over the non-rotated gamewindow
        rows = 5
        cols = 4
        rows_offset = w * 1 / rows / 2
        cols_offset = h * 1 / cols / 2

        for i in range(rows):
            for j in range(cols):
                ent_id = create_asteroid(
                    (
                        x + w*i/rows + rows_offset,
                        y + h*j/cols + cols_offset
                    )
                )

        self.app.count += 100
```

| Line | What it does |
|---|---|
| 45 | The job that makes the things you see. |
| 46 | Where is the camera looking? `x` and `y` are the left and the bottom of what you see. The camera counts the other way around, so we need the `-`. |
| 47 | And `w` and `h` are the right and the top of what you see. |
| 48 | A short name for the job that makes one asteroid. |
| 50 | Two numbers that nobody uses. You can delete this line. |
| 52 | A note for people. Python skips it. |
| 53 | 5 places from left to right... |
| 54 | ...and 4 from the bottom to the top. That makes 20 asteroids. |
| 55 | Half of one place. So the asteroid sits in the middle of its place, not at the edge. |
| 56 | The same, but for up and down. |
| 58 | For every place from left to right... |
| 59 | ...and for every place from the bottom to the top: |
| 60 | make an asteroid. |
| 61 | Where? These are two numbers: |
| 62 | how far to the right, |
| 63–65 | and how far up. |
| 67 | Count 100 more. (That's not right: there are only 20 new ones! Can you fix it?) |

### Make one asteroid

This is the longest part. We only fill in a form: how fast, which shape, which picture.

```python title="main.py" linenums="69"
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
            'velocity': (x_vel,y_vel),
            'position': pos, 'angle': angle,
            'angular_velocity': angular_velocity,
            'vel_limit': 1250,
            'ang_vel_limit': radians(1200),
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
| 69 | The job that makes one asteroid. `pos` is where. |
| 70 | How fast to the right? Less than 0 is to the left. |
| 71 | How fast up? Less than 0 is down. |
| 72 | How is it turned? Any angle is fine. |
| 73 | How fast does it spin? Both numbers are the same, so it's always -150 degrees each second. |
| 74 | Now the part that bumps. It has no hole (0), and it is 22 from the middle to the edge. |
| 75 | It weighs 50, and it sits right in the middle. |
| 76 | What is that part like? It is a circle, and a bit bouncy. 0 is not bouncy at all. |
| 77 | It is in team 1, it has the size from above, and it is rough. |
| 78 | A list of all the parts that bump. We have only one. |
| 79 | Now the component for the bump helper. It is a circle. |
| 80 | How fast it goes: the two numbers from above. |
| 81 | Where it starts, and how it is turned. |
| 82 | How fast it spins. |
| 83 | It can never go faster than 1250. |
| 84 | It can never spin faster than 1200 degrees each second. |
| 85 | It weighs 50, and these are the parts that bump. |
| 86 | Open the toy box. Now we put the components in. First, how it moves and bumps, |
| 87 | then how it looks: the picture is `asteroid1`, |
| 88 | 45 wide and 45 high, |
| 89 | and yes, please draw it, |
| 90 | and last its place and its angle. |
| 91 | In which order do the helpers look at the box? First its place, its angle and its picture... |
| 92 | ...and the bump helper last. It needs the others. |
| 93 | Give the box to the game, and give back its number. |
| 94 | This is the box, and this is the order. |

### A spare job

```python title="main.py" linenums="96"
    def update(self, dt):
        self.gameworld.update(dt)
```

| Line | What it does |
|---|---|
| 96 | A job that moves the game on a little. KivEnt already does this by itself, so nobody calls it here. |
| 97 | "Game world, do your work." |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="99"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['rotate_renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['rotate_renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 99 | A job that describes our states. |
| 100 | Make a new state, and call it `main`. |
| 101 | Which helpers may draw now? The one called `rotate_renderer`. |
| 102 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 103 | Which helpers must be awake now? These: `'rotate_renderer'`. |
| 104 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="106"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 106 | The job that starts the game. |
| 107 | "The game is now in the state `main`." From here on, you see something. |

### Turn the wheel, turn the world

Kivy thinks that the mouse wheel is a kind of tap.

```python title="main.py" linenums="110"
    def on_touch_down(self, arg):
        """Implement scrollwheel camera rotation."""
        if arg.button == 'scrollup':
            self.gameview.camera_rotate -= radians(3)
        if arg.button == 'scrolldown':
            self.gameview.camera_rotate += radians(3)

        # Afte checking for mouse wheel events, still
        # support dragging asteroids around, as it
        # is quite fun:
        super().on_touch_down(arg)
```

| Line | What it does |
|---|---|
| 110 | Kivy calls this job when you tap, or turn the wheel. `arg` knows what you did. |
| 111 | A note for people: what does this job do? |
| 112 | Did you turn the wheel one way? |
| 113 | Turn the camera a tiny bit: 3 degrees. A full turn is 360. |
| 114 | Did you turn it the other way? |
| 115 | Then turn the camera back 3 degrees. |
| 117–119 | A note for people. Python skips it. |
| 120 | Now let the others feel the tap too. That's why you can still grab asteroids. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="123"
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
| 123 | The plan of a little text box. |
| 124 | A place for the words. It's empty at first. |
| 126 | This job is done when the box is made. |
| 127 | First let `Widget` do its own start. Never forget this line! |
| 128 | Alarm clock: "do `update_fps` as soon as you can". |
| 130 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 131 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 132 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="134"
class YourAppNameApp(App):
    count = NumericProperty(0)
```

| Line | What it does |
|---|---|
| 134 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 135 | A number that counts our things. It starts at 0. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="138"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 138 | "Did somebody start this file?" Then do the next line. |
| 139 | Make the app and run it. The window opens! |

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
            pos: root.pos
            do_scroll_lock: False
            window_size: root.size
            updateable: True
```

| Line | What it does |
|---|---|
| 39 | Make a camera. |
| 40 | Its name is `camera1`. Python uses this name too. |
| 41 | It works for our game world. |
| 42 | The picture of the camera is as big as the game. |
| 43 | At the same place as the game. |
| 44 | The camera may go anywhere. With `True`, it must stay inside the map. |
| 45 | And so is the window. If you forget this line, you only see a small corner of the world! |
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

**Get dizzy.** In lines 113 and 115 of `main.py`, change both `radians(3)` to `radians(15)`.

!!! success "Are you dizzy?"
    The asteroids don't know that you turned. Only the camera did!
