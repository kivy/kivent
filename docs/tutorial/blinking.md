---
title: Two pictures, one star
description: Swap the picture of an entity while the game runs.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/blinking.md instead. -->

# 8. Two pictures, one star

**Swap the picture. Swap it back. It moves!**

![White stars that switch between two shapes](../images/tutorial/blinking.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/8_simple_animation
    python main.py
    ```

2. Look closely. Every second, the stars change.

## The idea

A cartoon is only pictures, one after the other. We have two pictures, and our own helper swaps them every second.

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
from random import randint, choice, randrange
import kivent_core
from kivent_core.gameworld import GameWorld
from kivent_core.systems.position_systems import PositionSystem2D
from kivent_core.systems.renderers import Renderer
from kivent_core.systems.gamesystem import GameSystem
from kivent_core.managers.resource_managers import texture_manager
from kivy.properties import StringProperty, ObjectProperty
from kivy.factory import Factory
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. |
| 5 | Three tools for luck. `randint` and `randrange` pick a number. `choice` picks one thing from a list. This example only uses `randint`. |
| 6 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 7 | `GameWorld` is the box that everything lives in. |
| 8 | The helper that knows **where** things are. |
| 9 | The helper that **draws** things. |
| 10 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 11 | `texture_manager` looks after all the pictures. |
| 12 | `StringProperty` holds words. `ObjectProperty` can hold anything. This example only uses `StringProperty`. |
| 13 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 14 | Three tools to find files on your computer. |

### Get the pictures

Here every picture is its own file.

```python title="main.py" linenums="16"
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star1.png'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star2.png'))
```

| Line | What it does |
|---|---|
| 16 | Load one picture from the folder `assets`... |
| 17 | ...and this is its name: `star1`. |
| 18 | Load one picture from the folder `assets`... |
| 19 | ...and this is its name: `star2`. |

### Our own helper: swap!

A cartoon is only pictures, one after the other. This helper swaps two pictures.

```python title="main.py" linenums="22"
class MyAnimationSystem(GameSystem):

    def update(self, dt):
        entities = self.gameworld.entities
        for component in self.components:
            if component is not None:
                entity_id = component.entity_id
                entity = entities[entity_id]
                render_comp = entity.renderer
                if render_comp.texture_key == 'star1':
                    render_comp.texture_key = 'star2'
                else:
                    render_comp.texture_key = 'star1'

Factory.register('MyAnimationSystem', cls=MyAnimationSystem)
```

| Line | What it does |
|---|---|
| 22 | The plan of our helper. It starts as an empty `GameSystem`. |
| 24 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 25 | All the boxes in the game. We give them a short name. |
| 26 | Look at all the things that this helper looks after, one by one. |
| 27 | Some places are empty (`None`). Skip those. |
| 28 | Which box is it in? This is the number of the box. |
| 29 | Get that box. |
| 30 | Take its picture out of the box. |
| 31 | Is it the picture `star1`? (Two `==` means "is it the same?") |
| 32 | Then change it to `star2`. |
| 33 | If not... |
| 34 | ...change it back to `star1`. |
| 36 | Tell Kivy the name of our helper. Now the kv file can use `MyAnimationSystem`. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="38"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['color', 'position', 'renderer'],
            callback=self.init_game)
        self.entities = []
```

| Line | What it does |
|---|---|
| 38 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 39 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 40 | Wake up the helpers. In the next line, we tell which ones. |
| 41 | The names of the helpers. You will see the same names in the kv file. |
| 42 | "When everybody is awake, do the job `init_game`." |
| 43 | An empty list. We write down the numbers of our stars in it. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="45"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.draw_some_stuff()
```

| Line | What it does |
|---|---|
| 45 | The job that starts when all the helpers are awake. |
| 46 | Tell the game what "playing" means. |
| 47 | Start playing! |
| 48 | Put things on the screen. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="50"
    def draw_some_stuff(self):
        init_entity = self.gameworld.init_entity
        for x in range(100):
            self.draw_a_star()
```

| Line | What it does |
|---|---|
| 50 | The job that makes the things you see. |
| 51 | `init_entity` makes a new entity. We give it a short name, because we use it a lot. |
| 52 | Do the lines below 100 times. |
| 53 | Make one star. |

### Make one star

Another toy box!

```python title="main.py" linenums="55"
    def draw_a_star(self):
        pos = (randint(0, int(Window.width)),
               randint(0, int(Window.height)))
        create_dict = {
            'position': pos,
            'animation': {},
            'renderer': {'texture': 'star1', 'size': (50., 50.)},
        }
        ent = self.gameworld.init_entity(create_dict, ['position', 'renderer',
            'animation'])
        self.entities.append(ent)
```

| Line | What it does |
|---|---|
| 55 | The job that makes one star. |
| 56 | Pick a place. How far to the right? Something between 0 and the width of the window. |
| 57 | And how far up? Something between 0 and the height of the window. |
| 58 | Open the box. Now we put the components in: |
| 59 | its place, |
| 60 | a card for our own helper. It's empty, but now the helper knows this star, |
| 61–62 | and its picture, 50 wide and 50 high. |
| 63 | Give the box to the game. The list says in which order the helpers look at it... |
| 64 | ...and this is the last one. |
| 65 | Write down the number of the new star. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="68"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 68 | A job that describes our states. |
| 69 | Make a new state, and call it `main`. |
| 70 | Which helpers may draw now? The one called `renderer`. |
| 71 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 72 | Which helpers must be awake now? These: `'renderer'`. |
| 73 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="75"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 75 | The job that starts the game. |
| 76 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="78"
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
| 78 | The plan of a little text box. |
| 79 | A place for the words. It's empty at first. |
| 81 | This job is done when the box is made. |
| 82 | First let `Widget` do its own start. Never forget this line! |
| 83 | Alarm clock: "do `update_fps` as soon as you can". |
| 85 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 86 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 87 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="90"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (0, 0, 0, 1.)
```

| Line | What it does |
|---|---|
| 90 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 91 | Kivy calls this job to build the app. |
| 92 | Paint the window black. The numbers are red, green, blue, and how solid it is. All go from 0 to 1. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="95"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 95 | "Did somebody start this file?" Then do the next line. |
| 96 | Make the app and run it. The window opens! |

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

```yaml title="yourappname.kv" linenums="9"
<TestGame>:
    gameworld: gameworld
```

| Line | What it does |
|---|---|
| 9 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 10 | A shortcut. Python can now say `self.gameworld`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="11"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        size_of_entity_block: 128
        system_count: 4
        size: root.size
        pos: root.pos
        zones: {'general': 10000,}
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 16 | About how many helpers we have. KivEnt keeps places free for them. |
| 17 | As big as the game. |
| 18 | At the same place as the game. |
| 19 | A **zone** is a room. We make one room called `general`, with place for 10000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="20"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
            size_of_component_block: 128
```

| Line | What it does |
|---|---|
| 20 | Make the helper that knows where things are. |
| 21 | Its name is `position`. Python uses this name too. |
| 22 | It works for our game world. |
| 23 | It looks after the things in the room `general`. |
| 24 | How big its blocks of memory are, in KiB. You can leave it like this. |

### Helper: which color?

```yaml title="yourappname.kv" linenums="25"
        ColorSystem:
            system_id: 'color'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 25 | Make the helper that knows the color of things. |
| 26 | Its name is `color`. Python uses this name too. |
| 27 | It works for our game world. |
| 28 | It looks after the things in the room `general`. |

### Our own helper

```yaml title="yourappname.kv" linenums="29"
        MyAnimationSystem:
            system_id: 'animation'
            gameworld: gameworld
            update_time: 1.0
            updateable: True
```

| Line | What it does |
|---|---|
| 29 | Make our own helper! Kivy knows it because of `Factory.register`. |
| 30 | Its name is `animation`. Python uses this name too. |
| 31 | It works for our game world. |
| 32 | How often? Once every second. |
| 33 | "Yes, call me again and again!" It does its work many times each second. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="34"
        Renderer:
            gameworld: gameworld
            system_id: 'renderer'
            zones: ['general']
            frame_count: 3
            updateable: True
            system_names: ['renderer', 'position']
            size_of_batches: 256
            size_of_component_block: 128
            shader_source: path.join(dirname(dirname(path.abspath(main.__file__))), 'assets', 'glsl', 'positionshader.glsl')
```

| Line | What it does |
|---|---|
| 34 | Make the helper that draws. |
| 35 | It works for our game world. |
| 36 | Its name is `renderer`. Python uses this name too. |
| 37 | It looks after the things in the room `general`. |
| 38 | Use 3 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 39 | "Yes, call me again and again!" It does its work many times each second. |
| 40 | What does it need from the box? The picture and the place. |
| 41 | It draws things in groups. This is how big a group may be, in KiB. |
| 42 | How big its blocks of memory are, in KiB. You can leave it like this. |
| 43 | Where to find `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="44"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 44 | Make the helper that shows the pages. |
| 45 | Its name in this file. The game world used this name above. |
| 46 | As big as the thing it is in. |
| 47 | At the same place as the thing it is in. |
| 48 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="51"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 51 | The rule for the helper that shows the pages. |
| 52 | It has one page: `MainScreen`. |
| 53 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="56"
<MainScreen@GameScreen>:
    name: 'main'
    FloatLayout:
        DebugPanel:
            size_hint: (.2, .1)
            pos_hint: {'x': .225, 'y': .025}
```

| Line | What it does |
|---|---|
| 56 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 57 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 58 | A box where you can put things at any place. |
| 59 | Put our little FPS box in it. |
| 60 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 61 | Where? .225 of the page from the left, and .025 from the bottom. |

### How does the FPS box look?

```yaml title="yourappname.kv" linenums="64"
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
| 64 | The rule for our little FPS box. |
| 65 | A `Label` shows words. |
| 66 | At the same place as the thing it is in. |
| 67 | As big as the thing it is in. |
| 68 | How big are the letters? Half as high as the box. |
| 69 | Put the words in the middle, from left to right. |
| 70 | Put the words in the middle, from top to bottom. |
| 71 | White letters. |
| 72 | The words. Do we know how fast we are? Then show the number too. If not, show only `FPS:`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Go faster.** In line 32 of `yourappname.kv`, change `update_time: 1.0` to `update_time: .3`.

!!! success "You made a cartoon!"
    In the next lesson, KivEnt swaps the pictures for you.
