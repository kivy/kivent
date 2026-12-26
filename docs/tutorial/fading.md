---
title: Stars that fade
description: Change colors a little in every frame, and let stars come and go.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/fading.md instead. -->

# 7. Stars that fade

**Slowly they come, and slowly they go.**

![Stars get brighter and darker](../images/tutorial/fading.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/7_star_fade
    python main.py
    ```

2. Wait a little. It takes about ten seconds before the stars are bright.

## The idea

Every star has a little clock. Our own helper looks at the clock, and makes the star a bit brighter, or a bit darker. When the time is over, it takes the star away and makes a new one.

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
from kivent_core.managers.resource_managers import texture_manager
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. |
| 5 | Three tools for luck. `randint` and `randrange` pick a number. `choice` picks one thing from a list. |
| 6 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 7 | `GameWorld` is the box that everything lives in. |
| 8 | The helper that knows **where** things are. |
| 9 | The helper that **draws** things. This example doesn't use it. |
| 10 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 11 | `texture_manager` looks after all the pictures. |
| 12 | `StringProperty` holds words. `ObjectProperty` can hold anything. |
| 13 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 14 | `texture_manager` looks after all the pictures. |
| 15 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="17"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'stars.atlas'))
```

| Line | What it does |
|---|---|
| 17 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 18 | The name of the sheet. It has pictures of stars. |

### A little sum

`lerp` finds a number between two other numbers. It is like a slider.

```python title="main.py" linenums="20"
def lerp(v0, v1, t):
    return (1.-t)*v0 + t * v1
```

| Line | What it does |
|---|---|
| 20 | A job that needs three numbers: the start, the end, and how far we are. For `t`, 0 is the start, 1 is the end, and 0.5 is half way. |
| 21 | Do the sum, and give back the answer. `lerp(0, 255, .5)` gives about 127. |

### Our own helper: fade!

Every star has a clock. This helper looks at the clock, and says how bright the star must be.

```python title="main.py" linenums="23"
class FadingSystem(GameSystem):
    make_entity = ObjectProperty(None)

    def update(self, dt):
        entities = self.gameworld.entities
        for component in self.components:
            if component is not None:
                entity_id = component.entity_id
                entity = entities[entity_id]
                color_comp = entity.color
                component.current_time += dt
                current_time = component.current_time
                fade_out_start = component.fade_out_start
                time = component.time
                fade_out_time = time - fade_out_start
                if current_time >= time:
                    self.gameworld.remove_entity(entity_id)
                    self.make_entity()
                    continue
                if current_time < fade_out_start:
                    color_comp.a = lerp(0., 255.,
                        current_time / fade_out_start)
                else:
                    color_comp.a = lerp(255., 0.,
                        (current_time - fade_out_start) / fade_out_time)


Factory.register('FadingSystem', cls=FadingSystem)
```

| Line | What it does |
|---|---|
| 23 | The plan of our helper. It starts as an empty `GameSystem`. |
| 24 | A place for a job: *how do I make a new star?* The kv file fills it in. |
| 26 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 27 | All the boxes in the game. We give them a short name. |
| 28 | Look at all the things that this helper looks after, one by one. |
| 29 | Some places are empty (`None`). Skip those. |
| 30 | Which box is it in? This is the number of the box. |
| 31 | Get that box. |
| 32 | Take its color out of the box. |
| 33 | The clock of this star goes on a little. |
| 34 | What time is it on the clock of this star? |
| 35 | When must it start to get darker? |
| 36 | When is it over? |
| 37 | So how long does it take to get dark? |
| 38 | Is the time over? |
| 39 | Then take this star away... |
| 40 | ...and make a new one. |
| 41 | Go on with the next star. This one is gone. |
| 42 | Is it still getting brighter? |
| 43 | Then go from 0 (you see nothing) to 255 (you see everything)... |
| 44 | ...and this is how far we are. |
| 45 | If not, it is getting darker. |
| 46 | Now go the other way, from 255 to 0... |
| 47 | ...and this is how far we are. |
| 50 | Tell Kivy the name of our helper. Now the kv file can use `FadingSystem`. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="53"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['color', 'position', 'renderer', 'fade'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 53 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 54 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 55 | Wake up the helpers. In the next line, we tell which ones. |
| 56 | The names of the helpers. `fade` is our own! |
| 57 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="59"
    def init_game(self):
        self.setup_states()
        self.load_resources()
        self.set_state()
        self.draw_some_stuff()
```

| Line | What it does |
|---|---|
| 59 | The job that starts when all the helpers are awake. |
| 60 | Tell the game what "playing" means. |
| 61 | Make the shapes, and all the stars. |
| 62 | Start playing! |
| 63 | Put things on the screen. |

### Make shapes and stars

We make 100 shapes, and then 1000 stars that use them.

```python title="main.py" linenums="65"
    def load_resources(self):
        keys = ['star1', 'star2', 'star3', 'star_circle', 'star_square']
        self.model_keys = model_keys = []
        mk_a = model_keys.append
        model_manager = self.gameworld.model_manager
        load_textured_rectangle = model_manager.load_textured_rectangle
        for x in range(100):
            model_key = 'star_m_' + str(x)
            tex_key = choice(keys)
            wh = randrange(1, 7)
            real_name = load_textured_rectangle(
                'vertex_format_4f', wh, wh, tex_key, model_key)
            mk_a((model_key, tex_key))
```

| Line | What it does |
|---|---|
| 65 | The job that makes the shapes and the stars. |
| 66 | The names of five pictures on our sheet of stickers. |
| 67 | An empty list for the names of our shapes. It has two names: a long one for other jobs, and a short one for here. |
| 68 | `append` puts something at the end of a list. We give it a short name. |
| 69 | The model manager looks after all the shapes. We give it a short name. |
| 70 | A short name for the job that makes a rectangle with a picture on it. |
| 71 | Do the lines below 100 times. |
| 72 | Give each shape a name: `star_m_0`, `star_m_1`, `star_m_2`... |
| 73 | Pick one of the five pictures. |
| 74 | Pick a size, from 1 to 6. |
| 75 | Make the shape. We get its real name back, but we don't need it here. |
| 76 | It is as wide as it is high. It has the picture and the name that we picked. |
| 77 | Write down the shape and its picture, at the end of our list. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main.py" linenums="79"
    def draw_some_stuff(self):
        init_entity = self.gameworld.init_entity
        for x in range(1000):
            self.draw_a_star()
```

| Line | What it does |
|---|---|
| 79 | The job that makes the things you see. |
| 80 | `init_entity` makes a new entity. We give it a short name, because we use it a lot. |
| 81 | Do the lines below 1000 times. |
| 82 | Make one star. |

### Make one star

Another toy box!

```python title="main.py" linenums="84"
    def draw_a_star(self):
        model_to_use = choice(self.model_keys)
        pos = (randint(0, int(Window.width)),
               randint(0, int(Window.height)))
        fade_in = randrange(10, 15)
        fade_out = randrange(10, 15)
        create_dict = {
            'position': pos,
            'color': (255, 255, 255, 0),
            'renderer': {'texture': model_to_use[1],
                'model_key': model_to_use[0]},
            'fade': {'time': fade_in + fade_out,
                'fade_out_start': fade_in,
                'current_time': 0,},
        }
        ent = self.gameworld.init_entity(create_dict, ['position', 'color',
            'renderer', 'fade'])
```

| Line | What it does |
|---|---|
| 84 | The job that makes one star. |
| 85 | Pick one of the 100 shapes. |
| 86 | Pick a place. How far to the right? Something between 0 and the width of the window. |
| 87 | And how far up? Something between 0 and the height of the window. |
| 88 | How many seconds does it get brighter? Between 10 and 14. |
| 89 | And how many seconds does it get darker? |
| 90 | Open the box. Now we put the components in: |
| 91 | its place, |
| 92 | its color: red, green, blue, and how much you can see. 0 means you can't see it yet, |
| 93 | its picture, |
| 94 | its shape, |
| 95 | and its clock: when is it over? |
| 96 | When does it get darker? |
| 97–98 | And what time is it now? 0, we are just starting. |
| 99 | Give the box to the game. The list says in which order the helpers look at it... |
| 100 | ...and these are the last two. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="102"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['renderer', 'fade'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 102 | A job that describes our states. |
| 103 | Make a new state, and call it `main`. |
| 104 | Which helpers may draw now? The one called `renderer`. |
| 105 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 106 | Which helpers must be awake now? These: `'renderer', 'fade'`. |
| 107 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="109"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 109 | The job that starts the game. |
| 110 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="112"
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
| 112 | The plan of a little text box. |
| 113 | A place for the words. It's empty at first. |
| 115 | This job is done when the box is made. |
| 116 | First let `Widget` do its own start. Never forget this line! |
| 117 | Alarm clock: "do `update_fps` as soon as you can". |
| 119 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 120 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 121 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="124"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (0, 0, 0, 1.)
```

| Line | What it does |
|---|---|
| 124 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 125 | Kivy calls this job to build the app. |
| 126 | Paint the window black. The numbers are red, green, blue, and how solid it is. All go from 0 to 1. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="129"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 129 | "Did somebody start this file?" Then do the next line. |
| 130 | Make the app and run it. The window opens! |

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
        system_count: 4
        size: root.size
        pos: root.pos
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
| 16 | As big as the game. |
| 17 | At the same place as the game. |
| 18 | A **zone** is a room. We make one room called `general`, with place for 10000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="19"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
            size_of_component_block: 128
```

| Line | What it does |
|---|---|
| 19 | Make the helper that knows where things are. |
| 20 | Its name is `position`. Python uses this name too. |
| 21 | It works for our game world. |
| 22 | It looks after the things in the room `general`. |
| 23 | How big its blocks of memory are, in KiB. You can leave it like this. |

### Helper: which color?

```yaml title="yourappname.kv" linenums="24"
        ColorSystem:
            system_id: 'color'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 24 | Make the helper that knows the color of things. |
| 25 | Its name is `color`. Python uses this name too. |
| 26 | It works for our game world. |
| 27 | It looks after the things in the room `general`. |

### Helper: draw it, in color!

```yaml title="yourappname.kv" linenums="28"
        ColorRenderer:
            gameworld: gameworld
            system_id: 'renderer'
            zones: ['general']
            frame_count: 3
            updateable: True
            system_names: ['renderer', 'position','color']
            size_of_batches: 256
            size_of_component_block: 128
            shader_source: path.join(dirname(dirname(path.abspath(main.__file__))), 'assets', 'glsl', 'positioncolor.glsl')
```

| Line | What it does |
|---|---|
| 28 | Make the helper that draws things in their own color. |
| 29 | It works for our game world. |
| 30 | Its name is `renderer`. Python uses this name too. |
| 31 | It looks after the things in the room `general`. |
| 32 | Use 3 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 33 | "Yes, call me again and again!" It does its work many times each second. |
| 34 | What does it need from the box? The picture, the place and the color. |
| 35 | It draws things in groups. This is how big a group may be, in KiB. |
| 36 | How big its blocks of memory are, in KiB. You can leave it like this. |
| 37 | Where to find `positioncolor.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Our own helper

```yaml title="yourappname.kv" linenums="38"
        FadingSystem:
            gameworld: gameworld
            system_id: 'fade'
            updateable: True
            make_entity: root.draw_a_star
            update_time: 1./24.
```

| Line | What it does |
|---|---|
| 38 | Make our own helper! Kivy knows it because of `Factory.register`. |
| 39 | It works for our game world. |
| 40 | Its name is `fade`. Python uses this name too. |
| 41 | "Yes, call me again and again!" It does its work many times each second. |
| 42 | How do you make a new star? With the job `draw_a_star`. |
| 43 | How often? 24 times each second. That is enough for slow fading. |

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

**Hurry up!** In lines 88 and 89 of `main.py`, change both `randrange(10, 15)` to `randrange(1, 3)`.

!!! success "Now you see it, now you don't!"
    Fading is nice for ghosts, smoke and magic.
