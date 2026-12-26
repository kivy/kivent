---
title: Drawings that bump
description: Use the shapes of an SVG drawing for the physics, too.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/bumpy_drawings.md instead. -->

# 16. Drawings that bump

**The tiger lesson and the bump lesson, together.**

![Red and green shapes get pushed around](../images/tutorial/bumpy_drawings.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/16_svg_phys_objects
    python main.py
    ```

2. Hold a shape, and push the others with it.

## The idea

This is the tiger lesson and the bump lesson together. We use every shape of the drawing two times: once to **draw** it, and once to **bump** with it.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from kivy.app import App
from kivy.logger import Logger
from kivy.uix.widget import Widget
from kivy.clock import Clock
from kivy.core.window import Window
from random import randint, choice
from math import radians, pi, sin, cos
import kivent_core
import kivent_cymunk
from kivent_core.gameworld import GameWorld
from kivent_core.managers.resource_managers import texture_manager

from kivent_core.rendering.svg_loader import SVGModelInfo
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
| 2 | `Logger` writes messages in the window where you typed `python main.py`. |
| 3 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 4 | `Clock` is an alarm clock. It can call us later. |
| 5 | `Window` is the window of the game. It knows how wide and how high it is. This example doesn't use it. |
| 6 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. This example only uses `randint`. |
| 7 | Tools for angles. We only use `radians` here. It turns degrees (a full turn is 360) into the numbers that computers like. |
| 8 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 9 | Get KivEnt's **bumping** helpers. |
| 10 | `GameWorld` is the box that everything lives in. |
| 11 | `texture_manager` looks after all the pictures. |
| 13 | The box that one shape of a drawing comes in. |
| 14 | The helper that **draws** things, also when they are turned. This example doesn't use it. |
| 15 | The helper that knows **where** things are. |
| 16 | The helper that knows which way things **point**. |
| 17 | The helper that lets you **grab** things. |
| 18 | One holds words, the other holds a number. When they change, the screen changes too. |
| 19 | A tool for the line that is switched off further down. |
| 20 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="22"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'background_objects.atlas'))
```

| Line | What it does |
|---|---|
| 22 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 23 | The name of the sheet. It has pictures of stars and an asteroid. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="27"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['cymunk_physics', 'poly_renderer', 'rotate', 'position',  'cymunk_touch' ],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 27 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 28 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 29 | Wake up the helpers. In the next line, we tell which ones. |
| 30 | The names of the helpers: bump, draw shapes, angle, place and grab. |
| 31 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="33"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.draw_some_stuff()
```

| Line | What it does |
|---|---|
| 33 | The job that starts when all the helpers are awake. |
| 34 | Tell the game what "playing" means. |
| 35 | Start playing! |
| 36 | Put things on the screen. |

### Take one away

This job can delete an asteroid. The game doesn't use it now, but you can: see the line with `#` in the next part.

```python title="main.py" linenums="38"
    def destroy_created_entity(self, ent_id, dt):
        self.gameworld.remove_entity(ent_id)
        self.app.count -= 1
```

| Line | What it does |
|---|---|
| 38 | A job that needs a number: *which* asteroid must go? |
| 39 | Take that box out of the game. |
| 40 | Count one less. |

### Get the drawing

```python title="main.py" linenums="42"
    def draw_some_stuff(self):

        self.load_svg('objects.svg', self.gameworld)
```

| Line | What it does |
|---|---|
| 42 | The job behind the button `Draw Some Stuff`. |
| 44 | Read the drawing `objects.svg`, and put its shapes in our game. |

### A spare job: put a shape in the middle

The game doesn't use this job. It is here for you: it moves a shape so that its middle is at 0, 0. You may skip this part!

```python title="main.py" linenums="46"
    def normalize_info(self, info):
        def _median(li):
            li = sorted(li)
            lenli = len(li)
            if lenli % 2:
                return li[lenli//2]
            else:
                return (li[lenli//2 - 1] + li[lenli//2])/2.0

        #first - calculate (very roughly middle of the object), median
        xmid = _median([ x['pos'][0] for x in info.vertices.values()])
        ymid = _median([ x['pos'][1] for x in info.vertices.values()])

        ret = SVGModelInfo(info.indices,
                       info.vertices.copy(),
                       custom_data=info.custom_data,
                       description=info.description,
                       element_id=info.element_id,
                       title=info.title,
                       path_vertices=info.path_vertices[:]
                       )

        #now substract it from vertices
        for k in ret.vertices:
            v = ret.vertices[k].copy()
            x, y = v['pos']
            v['pos'] = (x - xmid, y - ymid)
            ret.vertices[k] = v

        #and path vertices
        for i, (x, y) in enumerate(ret.path_vertices):
            ret.path_vertices[i] = (x - xmid, y - ymid)

        return ret, (xmid, ymid)
```

| Line | What it does |
|---|---|
| 46 | The job needs one shape of the drawing. |
| 47 | A small job *inside* the job. It finds the number in the middle of a list. |
| 48 | Put the numbers in order, from small to big. |
| 49 | How many are there? |
| 50 | Is that an odd number, like 3 or 5? |
| 51 | Then there is one in the middle. Give it back. |
| 52 | If not, there are two in the middle. |
| 53 | Give back the number that's between those two. |
| 55 | A note for people. Python skips it. |
| 56 | Look at all the corners. What is the middle, from left to right? |
| 57 | And from bottom to top? |
| 59 | Make a copy of the shape, so the old one stays the same. First the dot-to-dot list, |
| 60 | then the corners, |
| 61 | the extra words that belong to it, |
| 62 | what somebody wrote about it, |
| 63 | its name in the drawing, |
| 64 | its title, |
| 65–66 | and the line around it. `[:]` means "a copy of the whole list". |
| 68 | A note for people. Python skips it. |
| 69 | Do the lines below for every corner. |
| 70 | Take a copy of the corner. |
| 71 | Where is it? |
| 72 | Move it, so the middle of the shape is at 0, 0. |
| 73 | Put it back. |
| 75 | A note for people. Python skips it. |
| 76 | Do the same for the line around the shape. `i` counts along. |
| 77 | Move that corner too. |
| 79 | Give back the new shape, and where its middle was. |

### Draw it, and bump with it

We use every shape of the drawing two times: once to **draw** it, and once to **bump** with it.

```python title="main.py" linenums="82"
    def load_svg(self, fname, gameworld):
        mm = gameworld.model_manager
        data = mm.get_model_info_for_svg(fname)

        for info in data['model_info']:

            pos = (randint(0, 200), randint(0, 200))
            #info, pos = self.normalize_info(info)

            Logger.debug("adding object with title/element_id=%s/%s and desc=%s", info.title, info.element_id, info.description)
            model_name = mm.load_model_from_model_info(info, data['svg_name'])

            poly_shape = {
                'shape_type': 'poly',
                'elasticity': 0.6,
                'collision_type': 1,
                'friction': 1.0,
                'shape_info': {
                    'mass': 50,
                    'offset': (0, 0),
                    'vertices': info.path_vertices
                }

            }



            physics = {
                    'main_shape': 'poly',
                    'velocity': (0, 0),
                    'position': pos,
                    'angle': 0,
                    'angular_velocity': radians(0),
                    'ang_vel_limit': radians(0),
                    'mass': 50,
                    'col_shapes': [poly_shape]
            }

            create_dict = {
                    'position': pos,
                    'poly_renderer': {'model_key': model_name},
                    'cymunk_physics': physics,
                    'rotate': radians(0),
            }

            ent = gameworld.init_entity(create_dict, ['position', 'rotate', 'poly_renderer', 'cymunk_physics'])
            self.app.count += 1
```

| Line | What it does |
|---|---|
| 82 | The job needs the name of the file, and the game world. |
| 83 | The model manager looks after all the shapes. We give it a very short name. |
| 84 | Read the drawing. We get a pile of shapes. |
| 86 | Do the lines below for every shape in the pile. |
| 88 | Pick a place near the corner of the window. |
| 89 | This line is switched off. It would use the spare job from above. |
| 91 | Write a message about this shape. You only see it if you ask Kivy for all its messages. |
| 92 | Make the real shape. We get its name back. |
| 94 | Now the part that bumps: |
| 95 | `poly` means "a shape with corners". |
| 96 | How bouncy is it? A bit more than half. |
| 97 | It is in team 1. |
| 98 | It is rough. |
| 99 | More about the shape: |
| 100 | it weighs 50, |
| 101 | it sits right in the middle, |
| 102–105 | and these are its corners, straight out of the drawing! |
| 109 | Now the component for the bump helper: |
| 110 | it's a shape with corners, |
| 111 | it doesn't move yet, |
| 112 | this is where it is, |
| 113 | it's not turned, |
| 114 | it doesn't spin, |
| 115 | and it's not allowed to spin either. |
| 116 | it weighs 50, |
| 117–118 | This is the part that bumps. |
| 120 | Open the toy box. Now we put the components in: |
| 121 | this is where it is, |
| 122 | the shape to draw, |
| 123 | the shape to bump with, |
| 124–125 | and its angle. |
| 127 | Give the box to the game. In this order the helpers look at it. |
| 128 | Count one more. |

### A spare job

```python title="main.py" linenums="130"
    def update(self, dt):
        self.gameworld.update(dt)
```

| Line | What it does |
|---|---|
| 130 | A job that moves the game on a little. KivEnt already does this by itself, so nobody calls it here. |
| 131 | "Game world, do your work." |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="133"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['poly_renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['poly_renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 133 | A job that describes our states. |
| 134 | Make a new state, and call it `main`. |
| 135 | Which helpers may draw now? The one called `poly_renderer`. |
| 136 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 137 | Which helpers must be awake now? These: `'poly_renderer'`. |
| 138 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="140"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 140 | The job that starts the game. |
| 141 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="144"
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
| 144 | The plan of a little text box. |
| 145 | A place for the words. It's empty at first. |
| 147 | This job is done when the box is made. |
| 148 | First let `Widget` do its own start. Never forget this line! |
| 149 | Alarm clock: "do `update_fps` as soon as you can". |
| 151 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 152 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 153 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="155"
class YourAppNameApp(App):
    count = NumericProperty(0)
```

| Line | What it does |
|---|---|
| 155 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 156 | A number that counts our things. It starts at 0. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="159"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 159 | "Did somebody start this file?" Then do the next line. |
| 160 | Make the app and run it. The window opens! |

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
        zones: {'general': 20000, 'touch': 100}
        model_format_allocations: {'vertex_format_2f4ub': (150*1024, 150*1024),'vertex_format_4f': (150*1024, 150*1024) }
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | A **zone** is a room. `general` has place for 20000 things. `touch` is a small room for 100 fingers. |
| 16 | How much memory the shapes may use, in KiB. Shapes with many corners need more. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="17"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general', 'touch']
```

| Line | What it does |
|---|---|
| 17 | Make the helper that knows where things are. |
| 18 | Its name is `position`. Python uses this name too. |
| 19 | It works for our game world. |
| 20 | It looks after two rooms: `general` and `touch`. |

### Helper: which way does it point?

```yaml title="yourappname.kv" linenums="22"
        RotateSystem2D:
            system_id: 'rotate'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 22 | Make the helper that knows which way things point. |
| 23 | Its name is `rotate`. Python uses this name too. |
| 24 | It works for our game world. |
| 25 | It looks after the things in the room `general`. |

### Helper: draw shapes!

```yaml title="yourappname.kv" linenums="27"
        PolyRenderer:
            id: 'poly_renderer'
            system_id: 'poly_renderer'
            gameworld: gameworld
            zones: ['general']
            frame_count: 2
            updateable: True
            shader_source:  'poscolorshader.glsl'
```

| Line | What it does |
|---|---|
| 27 | Make the helper that draws shapes made of triangles. |
| 28 | Its name in this file. |
| 29 | Its name is `poly_renderer`. Python uses this name too. |
| 30 | It works for our game world. |
| 31 | It looks after the things in the room `general`. |
| 32 | Use 2 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 33 | "Yes, call me again and again!" It does its work many times each second. |
| 34 | Use `poscolorshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: bump!

```yaml title="yourappname.kv" linenums="36"
        CymunkPhysics:
            gameworld: root.gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 36 | Make the helper that moves things, and makes them bump. |
| 37 | It works for our game world. |
| 38 | It looks after the things in the room `general`. |

### Helper: grab it!

```yaml title="yourappname.kv" linenums="40"
        CymunkTouchSystem:
            gameworld: root.gameworld
            zones: ['touch']
            zone_to_use: 'touch'
            physics_system: 'cymunk_physics'
            touch_radius: 30
```

| Line | What it does |
|---|---|
| 40 | Make the helper that lets you grab things. When you touch, it makes a ball under your finger that you can't see. The ball holds on to what you touch. |
| 41 | It works for our game world. |
| 42 | It looks after the things in the room `touch`. |
| 43 | Put those balls in the room `touch`. |
| 44 | You can grab the things of this bump helper. |
| 45 | How big is your finger? You can miss by 30, and still grab something. |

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

**Give them a push.** In line 111 of `main.py`, change `'velocity': (0, 0)` to `'velocity': (40, 80)`.

!!! success "Any shape can bump!"
    Draw a rock, a car or a banana. It will bump like one.
