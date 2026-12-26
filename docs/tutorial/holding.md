---
title: "Hold on tight!"
description: Join two things together with a pin, a spring and other joints.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/holding.md instead. -->

# 17. Hold on tight!

**Two things, and they never let go.**

![Colored balls fall down, and small balls hang on to them](../images/tutorial/holding.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/17_joints
    python main.py
    ```

2. Press **Draw Some Stuff** a few times.

## The idea

See the small red ball under the green one? They hold hands. That is called a **joint**. There are three kinds of things here, and each press on the button makes the next one.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from random import randint, choice
from math import radians, pi, sin, cos
from itertools import cycle
from functools import partial
from os.path import dirname, join, abspath

from cymunk import Body, PivotJoint
from kivy.app import App
from kivy.uix.widget import Widget
from kivy.clock import Clock
from kivy.core.window import Window
import kivent_core
import kivent_cymunk
from kivent_core.gameworld import GameWorld
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.renderers import RotateRenderer
from kivent_core.systems.position_systems import PositionSystem2D
from kivent_core.systems.rotate_systems import RotateSystem2D
from kivent_cymunk.interaction import CymunkTouchSystem
from kivy.properties import StringProperty, NumericProperty
```

| Line | What it does |
|---|---|
| 1 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. This example only uses `randint`. |
| 2 | Tools for angles. We only use `radians` here. It turns degrees (a full turn is 360) into the numbers that computers like. |
| 3 | `cycle` goes around and around in a list: 1, 2, 3, 1, 2, 3... |
| 4 | A tool for the line that is switched off further down. |
| 5 | Three tools to find files on your computer. |
| 7 | **Cymunk** does the bumping. `PivotJoint` lets two things hold hands. This example only uses `PivotJoint`. |
| 8 | `App` is an empty app. We build our game on top of it. |
| 9 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 10 | `Clock` is an alarm clock. It can call us later. |
| 11 | `Window` is the window of the game. It knows how wide and how high it is. |
| 12 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 13 | Get KivEnt's **bumping** helpers. |
| 14 | `GameWorld` is the box that everything lives in. |
| 15 | `texture_manager` looks after all the pictures. |
| 16 | The helper that **draws** things, also when they are turned. |
| 17 | The helper that knows **where** things are. |
| 18 | The helper that knows which way things **point**. |
| 19 | The helper that lets you **grab** things. |
| 20 | One holds words, the other holds a number. When they change, the screen changes too. |

### Find a file

A small job that we use a lot. It finds a file in the folder with the pictures.

```python title="main.py" linenums="22"
def get_asset_path(asset, asset_loc):
    return join(dirname(dirname(abspath(__file__))), asset_loc, asset)
```

| Line | What it does |
|---|---|
| 22 | It needs the name of the file, and the name of the folder. |
| 23 | Start at this file, go two folders up, and then into the folder. Give back the whole way to the file. |

### Get the pictures

Here every picture is its own file.

```python title="main.py" linenums="25"
texture_manager.load_image('redcircle.png')
texture_manager.load_image('greencircle.png')
texture_manager.load_image('circlewoffset.png')
texture_manager.load_image('roundrect.png')
texture_manager.load_image(get_asset_path('blue-tile.png', 'assets'))
```

| Line | What it does |
|---|---|
| 25 | Load the red circle. |
| 26 | Load the green circle. |
| 27 | Load the circle that wobbles. |
| 28 | Load the brown flower. |
| 29 | Load the blue square. We use it for the floor. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="33"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['cymunk_physics', 'rotate_renderer', 'rotate', 'position',
            'cymunk_touch'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 33 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 34 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 35 | Wake up the helpers. In the next line, we tell which ones. |
| 36 | The names of the helpers. You will see the same names in the kv file. |
| 37 | This one is new: the helper that lets you grab things. |
| 38 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="40"
    def init_game(self):
        self.setup_states()
        self.set_state()

        phy = self.gameworld.physics
        phy.space.set_default_collision_handler(begin=self.on_default_collision)

        self.draw_floor()

        self.createbody = iter(cycle([self.create_roundrect2body, self.create_1body, self.create_2body]))
```

| Line | What it does |
|---|---|
| 40 | The job that starts when all the helpers are awake. |
| 41 | Tell the game what "playing" means. |
| 42 | Start playing! |
| 44 | Get the bump helper, and give it a short name. The kv file made this shortcut. |
| 45 | "When two things touch, first ask `on_default_collision` if they may bump." |
| 47 | Make the floor. |
| 49 | A list of three jobs that make things. We go around and around in it. |

### Make the floor

The floor is a very long, thin box that never moves.

```python title="main.py" linenums="51"
    def draw_floor(self):
        self.gameworld.init_entity(
                    {'cymunk_physics': {'main_shape': 'box',
                                        'velocity': (0, 0),
                                        'position': (0, 0),
                                        'angle': 0,
                                        'angular_velocity': 0,
                                        'ang_vel_limit': 0,
                                        'mass': 0,
                                        'col_shapes': [{'shape_info': {'width': 100000,
                                                                       'height': 10,
                                                                       'mass': 0},
                                                        'shape_type': 'box',
                                                        'elasticity': 0.8,
                                                        'collision_type': 1,
                                                        'friction': 0.8}]},
                      'rotate_renderer': {'texture': 'blue-tile',
                                          'size': (100000, 10),
                                          'render': True},
                      'position': (0, 0),
                      'rotate': 0},
                    ['position', 'rotate', 'rotate_renderer', 'cymunk_physics']
                )
```

| Line | What it does |
|---|---|
| 51 | The job that makes the floor. |
| 52 | Give a new box to the game. This time, we fill it right here: |
| 53 | how it bumps: it's a box, |
| 54 | it doesn't move, |
| 55 | it is at the bottom of the window, |
| 56 | it's not turned, |
| 57 | it doesn't spin, |
| 58 | and it never will. |
| 59 | It weighs 0. For the bump helper that means: "nobody can push it away". |
| 60 | The part that bumps is 100000 wide... |
| 61 | ...and only 10 high, |
| 62 | and this part weighs 0 too. |
| 63 | It's a box. |
| 64 | It is bouncy. |
| 65 | It is in team 1. |
| 66 | And it's rough. |
| 67 | How does it look? Like a blue square... |
| 68 | ...that is pulled out to 100000 wide and 10 high, |
| 69 | and yes, please draw it. |
| 70 | Its place, |
| 71 | and its angle. |
| 72–73 | In this order the helpers look at the box. |

### Press the button

Each time you press **Draw Some Stuff**, you get the next one of three things.

```python title="main.py" linenums="75"
    def draw_some_stuff(self):
        size = Window.size
        w, h = size
        pos = (randint(0, int(w)), randint(0, int(h)))

        fn = next(self.createbody)
        fn(pos)
```

| Line | What it does |
|---|---|
| 75 | The job behind the button. |
| 76 | How big is the window? |
| 77 | `w` is the width, and `h` is the height. |
| 78 | Pick a place somewhere in the window. |
| 80 | Take the next job from our list that goes around. |
| 81 | And do it, at that place. |

### Thing 1: a flower with a ball

A brown flower, made of four circles. A small red ball hangs on it.

```python title="main.py" linenums="83"
    def create_roundrect2body(self, pos):
        w = 100
        mass = 50
        col_shapes = []
        for x in (-w/4, w/4):
            for y in (-w/4, w/4):
                col_shapes.append({
                                'shape_type': 'circle',
                                 'elasticity': .0,
                                 'collision_type': 1,
                                 'shape_info': {'inner_radius': 0,
                                                'outer_radius': w/4,
                                                'mass': mass/4,
                                                'offset': (x,y)},
                                 'friction': 1.0
                                })
        physics_component = {'main_shape': 'circle',
                             'velocity': (0, 0),
                             'position': pos,
                             'angle': 0,
                             'angular_velocity': 0,
                             'vel_limit': 250,
                             'ang_vel_limit': radians(200),
                             'mass': mass,
                             'col_shapes': col_shapes}
        create_component_dict = {'cymunk_physics': physics_component,
                                 'rotate_renderer': {'texture': 'roundrect',
                                                     'size': (w, w),
                                                     'render': True},
                                                     'position': pos, 'rotate': 0,
                                }
        component_order = ['position', 'rotate', 'rotate_renderer',
                           'cymunk_physics',]
        eid = self.gameworld.init_entity(create_component_dict, component_order)

        posx, posy = pos
        pos2 = posx, posy - w

        e2 = self.create_body(pos2, 20, 'redcircle', mass=100, collision_type=0)

        body1 = self.gameworld.entities[eid].cymunk_physics.body
        body2 = self.gameworld.entities[e2].cymunk_physics.body

        pivot = PivotJoint(body1, body2, pos2)
        self.gameworld.physics.space.add(pivot)
```

| Line | What it does |
|---|---|
| 83 | The job that makes the flower. `pos` is where. |
| 84 | How big is it? 100. |
| 85 | How heavy is it? 50. |
| 86 | An empty list for the parts that bump. |
| 87 | Once for the left side, and once for the right side... |
| 88 | ...and once for the bottom, and once for the top. That makes four circles. |
| 89 | Put a circle in the list: |
| 90 | it's a circle, |
| 91 | it's not bouncy at all, |
| 92 | it is in team 1, |
| 93 | it has no hole, |
| 94 | it is 25 from the middle to the edge, |
| 95 | it has a quarter of the weight, |
| 96 | and this is its place in the flower. |
| 97–98 | It is rough. |
| 99 | Now the component for the bump helper. It is a circle. |
| 100 | It doesn't move yet. |
| 101 | This is where it is. |
| 102 | It's not turned. |
| 103 | It doesn't spin yet. |
| 104 | It can never go faster than 250. |
| 105 | It can never spin faster than 200 degrees each second. |
| 106 | It has the weight from above. |
| 107 | And these are the parts that bump. |
| 108 | Open the toy box. Now we put the components in. First, how it moves and bumps, |
| 109 | then how it looks: the picture is `roundrect`, |
| 110 | as wide as it is high, |
| 111 | and yes, please draw it, |
| 112–113 | and last its place and its angle. |
| 114 | In which order do the helpers look at the box? First its place, its angle and its picture... |
| 115 | ...and the bump helper last. It needs the others. |
| 116 | Give the box to the game. `eid` is the number of the flower. |
| 118 | Take the two numbers of its place apart. |
| 119 | The red ball hangs 100 lower. |
| 121 | Make the red ball. It is in team 0: things in team 0 don't bump. |
| 123 | Get the part of the flower that moves... |
| 124 | ...and the part of the ball that moves. |
| 126 | Let them hold hands! `pos2` is the place where they hold on. |
| 127 | Tell the bump helper about it. Now they never let go. |

### Thing 2: a circle that wobbles

This circle doesn't turn around its middle, but around its edge. So it wobbles when it falls.

```python title="main.py" linenums="129"
    def create_1body(self, pos):
        """ create one body with center of gravity below center of circle """
        radius = 90
        mass = 100
        shape_dict = {'inner_radius': 0,
                       'outer_radius': radius,
                      'mass': mass, 'offset': (0, -radius)}
        col_shape = {'shape_type': 'circle',
                     'elasticity': .0,
                     'collision_type': 1,
                     'shape_info': shape_dict,
                     'friction': 1.0}
        physics_component = {'main_shape': 'circle',
                             'velocity': (0, 0),
                             'position': pos,
                             'angle': 0,
                             'angular_velocity': 0,
                             'vel_limit': 250,
                             'ang_vel_limit': radians(200),
                             'mass': mass,
                             'col_shapes': [col_shape]}
        create_component_dict = {'cymunk_physics': physics_component,
                                 'rotate_renderer': {'texture': 'circlewoffset',
                                                     'size': (2*radius, 4*radius),
                                                     'render': True},
                                                     'position': pos, 'rotate': 0,
                                }
        component_order = ['position', 'rotate', 'rotate_renderer',
                           'cymunk_physics',]
        return self.gameworld.init_entity(create_component_dict, component_order)
```

| Line | What it does |
|---|---|
| 129 | The job that makes the wobbly circle. |
| 130 | A note for people: the weight is not in the middle of the circle. |
| 131 | 90 from the middle to the edge. |
| 132 | It weighs 100. |
| 133 | Now the part that bumps. It has no hole, |
| 134 | it is 90 from the middle to the edge, |
| 135 | it has all the weight, and it sits 90 too low. *That* makes it wobble! |
| 136 | What is that part like? It's a circle, |
| 137 | it's not bouncy at all, |
| 138 | it is in team 1, |
| 139 | it has the size from above, |
| 140 | and it is rough. |
| 141 | Now the component for the bump helper. It is a circle. |
| 142 | It doesn't move yet. |
| 143 | This is where it is. |
| 144 | It's not turned. |
| 145 | It doesn't spin yet. |
| 146 | It can never go faster than 250. |
| 147 | It can never spin faster than 200 degrees each second. |
| 148 | It has the weight from above. |
| 149 | And this is the part that bumps. |
| 150 | Open the toy box. Now we put the components in. First, how it moves and bumps, |
| 151 | then how it looks: the picture is `circlewoffset`, |
| 152 | 180 wide, and 360 high. The top half of the picture is empty, because the circle sits lower. |
| 153 | and yes, please draw it, |
| 154–155 | and last its place and its angle. |
| 156 | In which order do the helpers look at the box? First its place, its angle and its picture... |
| 157 | ...and the bump helper last. It needs the others. |
| 158 | Give the box to the game, and give back its number. |

### Thing 3: a green ball with a red one

Now you know how it works, this one is easy.

```python title="main.py" linenums="160"
    def create_2body(self, pos):
        e1 = self.create_body(pos, 100, 'greencircle', mass=10)
        posx, posy = pos
        pos2 = posx, posy - 125
        e2 = self.create_body(pos2, 20, 'redcircle', mass=30, collision_type=0)

        body1 = self.gameworld.entities[e1].cymunk_physics.body
        body2 = self.gameworld.entities[e2].cymunk_physics.body

        pivot = PivotJoint(body1, body2, pos2)
        self.gameworld.physics.space.add(pivot)
```

| Line | What it does |
|---|---|
| 160 | The job that makes the two balls. |
| 161 | Make the green ball: 100 from the middle to the edge, and it only weighs 10. |
| 162 | Take the two numbers of its place apart. |
| 163 | The red ball hangs 125 lower. |
| 164 | Make the red ball. It's smaller, but heavier! And it is in team 0: things in team 0 don't bump. |
| 166 | Get the part of the green ball that moves... |
| 167 | ...and the part of the ball that moves. |
| 169 | Let them hold hands! `pos2` is the place where they hold on. |
| 170 | Tell the bump helper about it. Now they never let go. |

### Make one ball

The other jobs use this one. It makes any ball you like.

```python title="main.py" linenums="172"
    def create_body(self, pos, radius, texture, mass, collision_type=1):
        shape_dict = {'inner_radius': 0, 'outer_radius': radius,
            'mass': mass, 'offset': (0, 10)}
        col_shape = {'shape_type': 'circle', 'elasticity': -0.5,
            'collision_type': collision_type,
            'shape_info': shape_dict, 'friction': 1.5}
        col_shapes = [col_shape]
        physics_component = {'main_shape': 'circle',
            'velocity': (0, 0),
            'position': pos, 'angle': 0, 'angular_velocity': 0,
            'vel_limit': 250,
            'ang_vel_limit': radians(200),
            'mass': mass, 'col_shapes': col_shapes}
        create_component_dict = {'cymunk_physics': physics_component,
            'rotate_renderer': {'texture': texture,
            'size': (radius*2, radius*2),
            'render': True},
            'position': pos, 'rotate': 0, }
        component_order = ['position', 'rotate', 'rotate_renderer',
            'cymunk_physics',]
        return self.gameworld.init_entity(
            create_component_dict, component_order)
```

| Line | What it does |
|---|---|
| 172 | Tell it where, how big, which picture, how heavy, and which team. If you don't say a team, it's team 1. |
| 173 | Now the part that bumps. It has no hole, and it's as big as you asked. |
| 174 | It has the weight that you asked for, and it sits 10 too high. |
| 175 | It's a circle, and not bouncy at all. |
| 176 | It's in the team that you asked for. |
| 177 | It has the size from above, and it's very rough. |
| 178 | A list of all the parts that bump. We have only one. |
| 179 | Now the component for the bump helper. It is a circle. |
| 180 | It doesn't move yet. |
| 181 | This is where it is. It's not turned, and it doesn't spin. |
| 182 | It can never go faster than 250. |
| 183 | It can never spin faster than 200 degrees each second. |
| 184 | It has the weight that you asked for, and this is the part that bumps. |
| 185 | Open the toy box. Now we put the components in. First, how it moves and bumps, |
| 186 | then how it looks: the picture that you asked for, |
| 187 | two times the radius wide and high. That's the whole ball, |
| 188 | and yes, please draw it, |
| 189 | and last its place and its angle. |
| 190 | In which order do the helpers look at the box? First its place, its angle and its picture... |
| 191 | ...and the bump helper last. It needs the others. |
| 192 | Give the box to the game, and give back its number. |
| 193 | This is the box, and this is the order. |

### A spare job

```python title="main.py" linenums="195"
    def update(self, dt):
        self.gameworld.update(dt)
```

| Line | What it does |
|---|---|
| 195 | A job that moves the game on a little. KivEnt already does this by itself, so nobody calls it here. |
| 196 | "Game world, do your work." |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="198"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['rotate_renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['rotate_renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 198 | A job that describes our states. |
| 199 | Make a new state, and call it `main`. |
| 200 | Which helpers may draw now? The one called `rotate_renderer`. |
| 201 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 202 | Which helpers must be awake now? These: `'rotate_renderer'`. |
| 203 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="205"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 205 | The job that starts the game. |
| 206 | "The game is now in the state `main`." From here on, you see something. |

### May they bump?

The bump helper asks this each time two things touch.

```python title="main.py" linenums="208"
    def on_default_collision(self, arbiter):
        #ignore collision for shapes with collision_type == 0
        for shape in arbiter.shapes:
            if shape.collision_type == 0:
                return False
        return True
```

| Line | What it does |
|---|---|
| 208 | `arbiter` knows which two things touch. |
| 209 | A note for people. Python skips it. |
| 210 | Look at both of them. |
| 211 | Is one of them in team 0, like the red balls? |
| 212 | Then the answer is "no": they go through each other. |
| 213 | If not, the answer is "yes": bump! |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="217"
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
| 217 | The plan of a little text box. |
| 218 | A place for the words. It's empty at first. |
| 220 | This job is done when the box is made. |
| 221 | First let `Widget` do its own start. Never forget this line! |
| 222 | Alarm clock: "do `update_fps` as soon as you can". |
| 224 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 225 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 226 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="228"
class YourAppNameApp(App):
    count = NumericProperty(0)
```

| Line | What it does |
|---|---|
| 228 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 229 | A number that counts our things. It starts at 0. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="232"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 232 | "Did somebody start this file?" Then do the next line. |
| 233 | Make the app and run it. The window opens! |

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
        physics: physics
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | A **zone** is a room. `general` has place for 20000 things. `touch` is a small room for 100 fingers. |
| 16 | A shortcut to the bump helper. Python can now say `self.gameworld.physics`. |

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

```yaml title="yourappname.kv" linenums="21"
        RotateSystem2D:
            system_id: 'rotate'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 21 | Make the helper that knows which way things point. |
| 22 | Its name is `rotate`. Python uses this name too. |
| 23 | It works for our game world. |
| 24 | It looks after the things in the room `general`. |

### Helper: draw it, also when it is turned!

```yaml title="yourappname.kv" linenums="25"
        RotateRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: path.join(dirname(dirname(path.abspath(main.__file__))), 'assets', 'glsl', 'positionrotateshader.glsl')
```

| Line | What it does |
|---|---|
| 25 | Make the helper that draws things that can turn. |
| 26 | It works for our game world. |
| 27 | It looks after the things in the room `general`. |
| 28 | Where to find `positionrotateshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: bump!

```yaml title="yourappname.kv" linenums="29"
        CymunkPhysics:
            id: physics
            gameworld: root.gameworld
            zones: ['general']
            gravity: 0, -100.0
```

| Line | What it does |
|---|---|
| 29 | Make the helper that moves things, and makes them bump. |
| 30 | Its name in this file. |
| 31 | It works for our game world. |
| 32 | It looks after the things in the room `general`. |
| 33 | Things fall! The first number is sideways, the second is up. Less than 0 is down. |

### Helper: grab it!

```yaml title="yourappname.kv" linenums="34"
        CymunkTouchSystem:
            gameworld: root.gameworld
            zones: ['touch']
            zone_to_use: 'touch'
            physics_system: 'cymunk_physics'
            touch_radius: 30
```

| Line | What it does |
|---|---|
| 34 | Make the helper that lets you grab things. When you touch, it makes a ball under your finger that you can't see. The ball holds on to what you touch. |
| 35 | It works for our game world. |
| 36 | It looks after the things in the room `touch`. |
| 37 | Put those balls in the room `touch`. |
| 38 | You can grab the things of this bump helper. |
| 39 | How big is your finger? You can miss by 30, and still grab something. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="40"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 40 | Make the helper that shows the pages. |
| 41 | Its name in this file. The game world used this name above. |
| 42 | As big as the thing it is in. |
| 43 | At the same place as the thing it is in. |
| 44 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="46"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 46 | The rule for the helper that shows the pages. |
| 47 | It has one page: `MainScreen`. |
| 48 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="50"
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
| 50 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 51 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 52 | A box where you can put things at any place. |
| 53 | A button that you can press. |
| 54 | The words on the button. |
| 55 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 56 | Where? .025 of the page from the left, and .025 from the bottom. |
| 57 | When you let go of the button, do the job `draw_some_stuff`. |
| 58 | Put our little FPS box in it. |
| 59 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 60 | Where? .225 of the page from the left, and .025 from the bottom. |
| 61 | A `Label` shows words. |
| 62 | Show how many things we made. When `count` changes, the words change by themselves. |
| 63 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 64 | How big are the letters? |
| 65 | Where? .425 of the page from the left, and .025 from the bottom. |

### How does the FPS box look?

```yaml title="yourappname.kv" linenums="67"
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
| 67 | The rule for our little FPS box. |
| 68 | A `Label` shows words. |
| 69 | At the same place as the thing it is in. |
| 70 | As big as the thing it is in. |
| 71 | How big are the letters? Half as high as the box. |
| 72 | Put the words in the middle, from left to right. |
| 73 | Put the words in the middle, from top to bottom. |
| 74 | White letters. |
| 75 | The words. Do we know how fast we are? Then show the number too. If not, show only `FPS:`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make a small green ball.** In line 161 of `main.py`, change `100, 'greencircle'` to `50, 'greencircle'`.

!!! success "You know all the tricks!"
    Now use them. The [haunted forest](forest/index.md) is waiting...
