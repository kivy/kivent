---
title: A sky full of stars
description: Draw 2000 pictures at once, and learn what an entity is.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/stars.md instead. -->

# 2. A sky full of stars

**One star is easy. How about 2000?**

![A black sky full of small blue stars](../images/tutorial/stars.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/2_basic_app
    python main.py
    ```

2. Look at all the stars! :star:

## The idea

One star is a toy box with a place and a picture in it. We make 2000 of those boxes. Two helpers do the rest: one knows where the stars are, and one draws them.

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
from kivy.clock import Clock
from kivy.core.window import Window
from random import randint, choice
import kivent_core
from kivent_core.gameworld import GameWorld
from kivent_core.systems.position_systems import PositionSystem2D
from kivent_core.systems.renderers import Renderer
from kivent_core.managers.resource_managers import texture_manager
from kivy.properties import StringProperty
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | Get **Kivy**. It opens the window, and it feels your fingers and your mouse. |
| 3 | `App` is an empty app. We build our game on top of it. |
| 4 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 5 | `Clock` is an alarm clock. It can call us later. |
| 6 | `Window` is the window of the game. It knows how wide and how high it is. |
| 7 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. |
| 8 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 9 | `GameWorld` is the box that everything lives in. |
| 10 | The helper that knows **where** things are. |
| 11 | The helper that **draws** things. |
| 12 | `texture_manager` looks after all the pictures. |
| 13 | `StringProperty` holds words. When the words change, the screen changes too. |
| 14 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="16"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'background_objects.atlas'))
```

| Line | What it does |
|---|---|
| 16 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 17 | The name of the sheet. It has pictures of stars and an asteroid. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="20"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['renderer', 'position'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 20 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 21 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 22 | Wake up the helpers. In the next line, we tell which ones. |
| 23 | The names of the helpers. You will see the same names in the kv file. |
| 24 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="26"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.load_models()
        self.draw_some_stuff()
```

| Line | What it does |
|---|---|
| 26 | The job that starts when all the helpers are awake. |
| 27 | Tell the game what "playing" means. |
| 28 | Start playing! |
| 29 | Make the shapes. |
| 30 | Put things on the screen. |

### Make the shapes

A **model** is a shape with a picture on it.

```python title="main.py" linenums="32"
    def load_models(self):
        model_manager = self.gameworld.model_manager
        model_manager.load_textured_rectangle('vertex_format_4f', 7., 7.,
            'star1', 'star1-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 10., 10.,
            'star1', 'star1-4-2')
```

| Line | What it does |
|---|---|
| 32 | The job that makes the shapes. |
| 33 | The model manager looks after all the shapes. We give it a short name. |
| 34 | Make a rectangle, 7 wide and 7 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 35 | Put the picture `star1` on it, and call the shape `star1-4`. |
| 36 | Make a rectangle, 10 wide and 10 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 37 | Put the picture `star1` on it, and call the shape `star1-4-2`. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="39"
    def draw_some_stuff(self):
        init_entity = self.gameworld.init_entity
        for x in range(2000):
            pos = (randint(0, int(Window.width)),
                   randint(0, int(Window.height)))
            model_key = choice(['star1-4', 'star1-4-2'])
            create_dict = {
                'position': pos,
                'renderer': {'texture': 'star1',
                    'model_key': model_key},
            }
            ent = init_entity(create_dict, ['position', 'renderer'])
        #If you do not set Renderer.force_update to True, call update_trigger
        #self.ids.renderer.update_trigger()
```

| Line | What it does |
|---|---|
| 39 | The job that makes the things you see. |
| 40 | `init_entity` makes a new entity. We give it a short name, because we use it a lot. |
| 41 | Do the lines below 2000 times. |
| 42 | Pick a place. How far to the right? Something between 0 and the width of the window. |
| 43 | And how far up? Something between 0 and the height of the window. |
| 44 | Pick a shape: the small star or the bigger one. |
| 45 | Open the box. Now we put the components in: |
| 46 | its place, |
| 47 | its picture, |
| 48–49 | and its shape. |
| 50 | Give the box to the game. The list says in which order the helpers look at it. `ent` is the number of the new entity. |
| 51 | A note for people: we need the next line if `force_update` is off in the kv file. |
| 52 | This line is switched off. The `#` does that. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="54"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['renderer'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 54 | A job that describes our states. |
| 55 | Make a new state, and call it `main`. |
| 56 | Which helpers may draw now? The one called `renderer`. |
| 57 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 58 | Which helpers must be awake now? These: `'renderer'`. |
| 59 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="61"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 61 | The job that starts the game. |
| 62 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="64"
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
| 64 | The plan of a little text box. |
| 65 | A place for the words. It's empty at first. |
| 67 | This job is done when the box is made. |
| 68 | First let `Widget` do its own start. Never forget this line! |
| 69 | Alarm clock: "do `update_fps` as soon as you can". |
| 71 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 72 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 73 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="75"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (0, 0, 0, 1.)
```

| Line | What it does |
|---|---|
| 75 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 76 | Kivy calls this job to build the app. |
| 77 | Paint the window black. The numbers are red, green, blue, and how solid it is. All go from 0 to 1. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="79"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 79 | "Did somebody start this file?" Then do the next line. |
| 80 | Make the app and run it. The window opens! |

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
```

| Line | What it does |
|---|---|
| 8 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 9 | A shortcut. Python can now say `self.gameworld`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="10"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        size_of_entity_block: 128
        system_count: 2
        zones: {'general': 10000}
```

| Line | What it does |
|---|---|
| 10 | Make the game world. |
| 11 | Its name in this file. |
| 12 | This is the helper that shows the pages. We make it further down. |
| 13 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 14 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 15 | About how many helpers we have. KivEnt keeps places free for them. |
| 16 | A **zone** is a room. We make one room called `general`, with place for 10000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="17"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
            size_of_component_block: 128
```

| Line | What it does |
|---|---|
| 17 | Make the helper that knows where things are. |
| 18 | Its name is `position`. Python uses this name too. |
| 19 | It works for our game world. |
| 20 | It looks after the things in the room `general`. |
| 21 | How big its blocks of memory are, in KiB. You can leave it like this. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="22"
        Renderer:
            gameworld: gameworld
            system_id: 'renderer'
            zones: ['general']
            frame_count: 1
            updateable: False
            force_update: True
            size_of_batches: 512
            size_of_component_block: 128
            shader_source: path.join(dirname(dirname(path.abspath(main.__file__))), 'assets', 'glsl', 'positionshader.glsl')
```

| Line | What it does |
|---|---|
| 22 | Make the helper that draws. |
| 23 | It works for our game world. |
| 24 | Its name is `renderer`. Python uses this name too. |
| 25 | It looks after the things in the room `general`. |
| 26 | Use 1 copy of the drawing list. That's enough when nothing moves. |
| 27 | Don't draw everything again and again. These things don't move. |
| 28 | When something new comes, draw it right away. |
| 29 | It draws things in groups. This is how big a group may be, in KiB. |
| 30 | How big its blocks of memory are, in KiB. You can leave it like this. |
| 31 | Where to find `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="32"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 32 | Make the helper that shows the pages. |
| 33 | Its name in this file. The game world used this name above. |
| 34 | As big as the thing it is in. |
| 35 | At the same place as the thing it is in. |
| 36 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="38"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 38 | The rule for the helper that shows the pages. |
| 39 | It has one page: `MainScreen`. |
| 40 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="42"
<MainScreen@GameScreen>:
    name: 'main'
    FloatLayout:
        DebugPanel:
            size_hint: (.2, .1)
            pos_hint: {'x': .225, 'y': .025}
```

| Line | What it does |
|---|---|
| 42 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 43 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 44 | A box where you can put things at any place. |
| 45 | Put our little FPS box in it. |
| 46 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 47 | Where? .225 of the page from the left, and .025 from the bottom. |

### How does the FPS box look?

```yaml title="yourappname.kv" linenums="49"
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
| 49 | The rule for our little FPS box. |
| 50 | A `Label` shows words. |
| 51 | At the same place as the thing it is in. |
| 52 | As big as the thing it is in. |
| 53 | How big are the letters? Half as high as the box. |
| 54 | Put the words in the middle, from left to right. |
| 55 | Put the words in the middle, from top to bottom. |
| 56 | White letters. |
| 57 | The words. Do we know how fast we are? Then show the number too. If not, show only `FPS:`. |

!!! tip "Do you want to start from nothing?"
    Two examples are empty on purpose. [Look at them here.](empty.md)

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make big stars.** In line 34 of `main.py`, change `7., 7.` to `30., 30.`

**Make fewer stars.** In line 41 of `main.py`, change `range(2000)` to `range(50)`.

!!! success "You filled the sky!"
    One box or 2000 boxes, the code is almost the same.
