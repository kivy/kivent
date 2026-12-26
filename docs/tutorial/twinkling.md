---
title: Twinkle, twinkle
description: Play animations with the AnimationSystem of KivEnt.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/twinkling.md instead. -->

# 9. Twinkle, twinkle

**Red, white and blue. And KivEnt does the work.**

![Small red, white and blue stars that twinkle](../images/tutorial/twinkling.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/9_twinkling_stars
    python main.py
    ```

2. Watch the stars twinkle. :sparkles:

## The idea

In the last lesson, we swapped the pictures ourselves. KivEnt has a helper for that! We only write a list: this picture, then this one, then this one.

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
import kivent_core
from kivent_core.gameworld import GameWorld
from kivent_core.systems.position_systems import PositionSystem2D
from kivent_core.systems.renderers import Renderer
from kivent_core.systems.animation_sys import AnimationSystem
from kivent_core.managers.resource_managers import texture_manager
from kivy.properties import StringProperty
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. |
| 5 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. |
| 6 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 7 | `GameWorld` is the box that everything lives in. |
| 8 | The helper that knows **where** things are. |
| 9 | The helper that **draws** things. |
| 10 | The helper that plays **animations**. |
| 11 | `texture_manager` looks after all the pictures. |
| 12 | `StringProperty` holds words. When the words change, the screen changes too. |
| 13 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="15"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'stars.atlas'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star1-blue.png'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star2-blue.png'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star3-blue.png'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star1-red.png'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star2-red.png'))
texture_manager.load_image(join(dirname(dirname(abspath(__file__))), 'assets',
    'star3-red.png'))
```

| Line | What it does |
|---|---|
| 15 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 16 | The name of the sheet. It has pictures of stars. |
| 17 | Load one picture from the folder `assets`... |
| 18 | ...and this is its name: `star1-blue`. |
| 19 | Load one picture from the folder `assets`... |
| 20 | ...and this is its name: `star2-blue`. |
| 21 | Load one picture from the folder `assets`... |
| 22 | ...and this is its name: `star3-blue`. |
| 23 | Load one picture from the folder `assets`... |
| 24 | ...and this is its name: `star1-red`. |
| 25 | Load one picture from the folder `assets`... |
| 26 | ...and this is its name: `star2-red`. |
| 27 | Load one picture from the folder `assets`... |
| 28 | ...and this is its name: `star3-red`. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="31"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['renderer', 'position', 'animation'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 31 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 32 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 33 | Wake up the helpers. In the next line, we tell which ones. |
| 34 | The names of the helpers. You will see the same names in the kv file. |
| 35 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="37"
    def init_game(self):
        self.setup_states()
        self.load_models()
        self.load_animations()
        self.set_state()
        self.draw_some_stuff()
        self.save_animations()
        Clock.schedule_interval(self.shuffle_animations,1)
```

| Line | What it does |
|---|---|
| 37 | The job that starts when all the helpers are awake. |
| 38 | Tell the game what "playing" means. |
| 39 | Make the shapes. |
| 40 | Make the animations. |
| 41 | Start playing! |
| 42 | Put things on the screen. |
| 43 | Save three of them in a file, to show how that works. |
| 44 | Alarm clock: "do `shuffle_animations` every second". |

### Make the shapes

A **model** is a shape with a picture on it.

```python title="main.py" linenums="46"
    def load_models(self):
        model_manager = self.gameworld.model_manager
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star1', 'star1-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star2', 'star2-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star3', 'star3-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star1-blue', 'star1-blue-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star2-blue', 'star2-blue-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star3-blue', 'star3-blue-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star1-red', 'star1-red-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star2-red', 'star2-red-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 8., 8.,
            'star3-red', 'star3-red-4')
```

| Line | What it does |
|---|---|
| 46 | The job that makes the shapes. |
| 47 | The model manager looks after all the shapes. We give it a short name. |
| 48 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 49 | Put the picture `star1` on it, and call the shape `star1-4`. |
| 50 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 51 | Put the picture `star2` on it, and call the shape `star2-4`. |
| 52 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 53 | Put the picture `star3` on it, and call the shape `star3-4`. |
| 54 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 55 | Put the picture `star1-blue` on it, and call the shape `star1-blue-4`. |
| 56 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 57 | Put the picture `star2-blue` on it, and call the shape `star2-blue-4`. |
| 58 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 59 | Put the picture `star3-blue` on it, and call the shape `star3-blue-4`. |
| 60 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 61 | Put the picture `star1-red` on it, and call the shape `star1-red-4`. |
| 62 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 63 | Put the picture `star2-red` on it, and call the shape `star2-red-4`. |
| 64 | Make a rectangle, 8 wide and 8 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 65 | Put the picture `star3-red` on it, and call the shape `star3-red-4`. |

### Make the animations

An **animation** is a list of pictures, and how long you see each one. We make 50 of them.

```python title="main.py" linenums="67"
    def load_animations(self):
        animation_manager = self.gameworld.animation_manager
        for i in range(50):
            time = randint(100,700)
            color = choice(['','-red','-blue'])
            animation_frames = [
                    {'texture': 'star1%s' % color,
                     'model' : 'star1%s-4' % color,
                     'duration' : time },
                    {'texture': 'star2%s' % color,
                     'model' : 'star2%s-4' % color,
                     'duration' : time },
                    {'texture': 'star3%s' % color,
                     'model' : 'star3%s-4' % color,
                     'duration' : time }]
            animation_manager.load_animation('star-animation-%d' % i, 3,
                                             animation_frames)
        animation_manager.load_json('../assets/animations.json')
```

| Line | What it does |
|---|---|
| 67 | The job that makes the animations. |
| 68 | The animation manager looks after all the animations. We give it a short name. |
| 69 | Do the lines below 50 times. `i` counts along: 0, 1, 2... |
| 70 | How long do you see each picture? Between 100 and 700 thousandths of a second. |
| 71 | Pick a color. The first one is empty: that is the white star. |
| 72 | Open the list of pictures: |
| 73 | picture 1. The color goes in the place of `%s`, so you get a name like `star1-red`. |
| 74 | The shape that belongs to it, like `star1-red-4`. |
| 75 | And how long you see it. |
| 76 | picture 2. The color goes in the place of `%s`, so you get a name like `star2-red`. |
| 77 | The shape that belongs to it, like `star2-red-4`. |
| 78 | And how long you see it. |
| 79 | picture 3. The color goes in the place of `%s`, so you get a name like `star3-red`. |
| 80 | The shape that belongs to it, like `star3-red-4`. |
| 81 | And how long you see it. `]` closes the list. |
| 82 | Give the list to the manager. Its name is `star-animation-0`, `star-animation-1`... and it has 3 pictures. |
| 83 | This is the list. |
| 84 | Animations can also come from a file. This file has two more: number 50 and number 51. |

### Save them in a file

You can write animations to a file, and use them in another game.

```python title="main.py" linenums="86"
    def save_animations(self):
        animation_manager = self.gameworld.animation_manager
        animation_manager.save_to_json(['star-animation-1',
                                        'star-animation-2'],
                                       'anim.json')
        animation_manager.save_to_json(['star-animation-3'],
                                       'anim.json')
```

| Line | What it does |
|---|---|
| 86 | The job that saves them. |
| 87 | The animation manager looks after all the animations. We give it a short name. |
| 88 | Save this one... |
| 89 | ...and this one... |
| 90 | ...in the file `anim.json`. |
| 91 | Save this one too... |
| 92 | ...in the file `anim.json`. |

### Mix them up

Every second, all stars get a new animation.

```python title="main.py" linenums="94"
    def shuffle_animations(self,dt):
        for i in range(3000):
            ent = self.gameworld.entities[i]
            try:
                anim_component = ent.animation
                anim_component.animation = 'star-animation-%d' % randint(0,51)
            except IndexError:
                pass
```

| Line | What it does |
|---|---|
| 94 | The job that the alarm clock does every second. |
| 95 | Do the lines below 3000 times. `i` counts along: 0, 1, 2... |
| 96 | Get star number `i`. |
| 97 | Try the next lines. If something goes wrong, don't stop the game. |
| 98 | Take its animation out of the box. |
| 99 | Give it another one. We throw dice for the number. |
| 100 | Does this box have no animation? |
| 101 | Then do nothing. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="103"
    def draw_some_stuff(self):
        init_entity = self.gameworld.init_entity
        for x in range(3000):
            pos = (randint(0, int(Window.width)),
                   randint(0, int(Window.height)))
            animation = randint(0,51)
            create_dict = {
                'position': pos,
                'renderer': {'texture': 'star1',
                    'model_key': 'star1-4'},
                'animation': {
                    'name': 'star-animation-%d' % animation,
                    'loop': True}
            }
            ent = init_entity(create_dict,
                              ['position', 'renderer', 'animation'])
```

| Line | What it does |
|---|---|
| 103 | The job that makes the things you see. |
| 104 | `init_entity` makes a new entity. We give it a short name, because we use it a lot. |
| 105 | Do the lines below 3000 times. |
| 106 | Pick a place. How far to the right? Something between 0 and the width of the window. |
| 107 | And how far up? Something between 0 and the height of the window. |
| 108 | Pick the number of an animation. |
| 109 | Open the box. Now we put the components in: |
| 110 | its place, |
| 111 | its picture, |
| 112 | its shape, |
| 113 | and its animation: |
| 114 | the name of the one that we picked. |
| 115–116 | "Again, again!" When it's over, it starts from the beginning. |
| 117 | Give the box to the game. |
| 118 | In this order the helpers look at it. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="120"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['renderer','animation'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 120 | A job that describes our states. |
| 121 | Make a new state, and call it `main`. |
| 122 | Which helpers may draw now? The one called `renderer`. |
| 123 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 124 | Which helpers must be awake now? These: `'renderer','animation'`. |
| 125 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="127"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 127 | The job that starts the game. |
| 128 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="130"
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
| 130 | The plan of a little text box. |
| 131 | A place for the words. It's empty at first. |
| 133 | This job is done when the box is made. |
| 134 | First let `Widget` do its own start. Never forget this line! |
| 135 | Alarm clock: "do `update_fps` as soon as you can". |
| 137 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 138 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 139 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="142"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (0, 0, 0, 1.)
```

| Line | What it does |
|---|---|
| 142 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 143 | Kivy calls this job to build the app. |
| 144 | Paint the window black. The numbers are red, green, blue, and how solid it is. All go from 0 to 1. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="147"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 147 | "Did somebody start this file?" Then do the next line. |
| 148 | Make the app and run it. The window opens! |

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
    test: 'test'
```

| Line | What it does |
|---|---|
| 8 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 9 | A shortcut. Python can now say `self.gameworld`. |
| 10 | A word that nobody uses. You can delete this line. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="11"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        size_of_entity_block: 128
        system_count: 3
        camera_size: root.size
        pos: root.pos
        zones: {'general': 10000}
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 16 | About how many helpers we have. KivEnt keeps places free for them. |
| 17 | Not used by the game world. You can delete this line. |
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

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="25"
        Renderer:
            id: renderer
            gameworld: gameworld
            system_id: 'renderer'
            zones: ['general']
            frame_count: 2
            updateable: True
            force_update: True
            size_of_batches: 128
            size_of_component_block: 128
            shader_source: path.join(dirname(dirname(path.abspath(main.__file__))), 'assets', 'glsl', 'positionshader.glsl')
            gameview: 'camera1'
```

| Line | What it does |
|---|---|
| 25 | Make the helper that draws. |
| 26 | Its name in this file. |
| 27 | It works for our game world. |
| 28 | Its name is `renderer`. Python uses this name too. |
| 29 | It looks after the things in the room `general`. |
| 30 | Use 2 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 31 | "Yes, call me again and again!" It does its work many times each second. |
| 32 | When something new comes, draw it right away. |
| 33 | It draws things in groups. This is how big a group may be, in KiB. |
| 34 | How big its blocks of memory are, in KiB. You can leave it like this. |
| 35 | Where to find `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 36 | Look at the world through the camera called `camera1`. |

### Helper: play the animation

```yaml title="yourappname.kv" linenums="37"
        AnimationSystem:
            id: animation
            gameworld: gameworld
            system_id: 'animation'
            zones: ['general']
```

| Line | What it does |
|---|---|
| 37 | Make the helper that swaps the pictures for us. |
| 38 | Its name in this file. |
| 39 | It works for our game world. |
| 40 | Its name is `animation`. Python uses this name too. |
| 41 | It looks after the things in the room `general`. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="42"
        GameView:
            system_id: 'camera1'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            pos: root.pos
            camera_pos: (0, 0)
            do_scroll_lock: False
            updateable: True
```

| Line | What it does |
|---|---|
| 42 | Make a camera. |
| 43 | Its name is `camera1`. Python uses this name too. |
| 44 | It works for our game world. |
| 45 | The picture of the camera is as big as the game. |
| 46 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 47 | At the same place as the game. |
| 48 | The camera starts at the corner of the world. |
| 49 | The camera may go anywhere. With `True`, it must stay inside the map. |
| 50 | "Yes, call me again and again!" It does its work many times each second. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="51"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 51 | Make the helper that shows the pages. |
| 52 | Its name in this file. The game world used this name above. |
| 53 | As big as the thing it is in. |
| 54 | At the same place as the thing it is in. |
| 55 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="57"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 57 | The rule for the helper that shows the pages. |
| 58 | It has one page: `MainScreen`. |
| 59 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="61"
<MainScreen@GameScreen>:
    name: 'main'
    FloatLayout:
        DebugPanel:
            size_hint: (.2, .1)
            pos_hint: {'x': .225, 'y': .025}
```

| Line | What it does |
|---|---|
| 61 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 62 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 63 | A box where you can put things at any place. |
| 64 | Put our little FPS box in it. |
| 65 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 66 | Where? .225 of the page from the left, and .025 from the bottom. |

### How does the FPS box look?

```yaml title="yourappname.kv" linenums="69"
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
| 69 | The rule for our little FPS box. |
| 70 | A `Label` shows words. |
| 71 | At the same place as the thing it is in. |
| 72 | As big as the thing it is in. |
| 73 | How big are the letters? Half as high as the box. |
| 74 | Put the words in the middle, from left to right. |
| 75 | Put the words in the middle, from top to bottom. |
| 76 | White letters. |
| 77 | The words. Do we know how fast we are? Then show the number too. If not, show only `FPS:`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make them big.** In lines 48, 50, 52, 54, 56, 58, 60, 62 and 64 of `main.py`, change every `8., 8.` to `30., 30.` Wow!

!!! success "Again, again!"
    Running, jumping, swinging a sword: it all works like this. You will see it in the haunted forest.
