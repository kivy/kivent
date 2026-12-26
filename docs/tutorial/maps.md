---
title: Draw your own map
description: Draw a map in the Tiled editor, and show it in your game.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/maps.md instead. -->

# 14. Draw your own map

**Draw a world with your mouse. Then walk in it.**

![A small map with grass, water and a path](../images/tutorial/maps.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/14_tmx_loader
    python main.py
    ```

2. Hold the window and pull, to look around.

## The idea

[Tiled](https://www.mapeditor.org) is a free app to draw maps. It saves them as `.tmx` files. KivEnt reads the file, and makes a toy box for every tile.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from kivy.app import App
from kivy.core.window import Window
from kivy.clock import Clock
from kivy.uix.widget import Widget
from kivy.properties import StringProperty
from kivent_core.systems.gamesystem import GameSystem
from kivent_core.managers.resource_managers import texture_manager
from os.path import dirname, join, abspath
from kivent_maps import map_utils
from kivent_maps.map_system import MapSystem
from kivy.logger import Logger
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | `Window` is the window of the game. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 5 | `StringProperty` holds words. When the words change, the screen changes too. |
| 6 | `GameSystem` is an empty helper. You can build your own helper on top of it. This example doesn't use it. |
| 7 | `texture_manager` looks after all the pictures. This example doesn't use it. |
| 8 | Three tools to find files on your computer. |
| 9 | A box of tools for maps. |
| 10 | The helper that looks after maps. |
| 11 | `Logger` writes messages in the window where you typed `python main.py`. |

### How big is the window?

```python title="main.py" linenums="13"
Window.system_size = (640, 640)
```

| Line | What it does |
|---|---|
| 13 | Make the window 640 wide and 640 high. |

### Find a file

A small job that we use a lot. It finds a file in the folder with the pictures.

```python title="main.py" linenums="15"
def get_asset_path(asset, asset_loc):
    return join(dirname(dirname(abspath(__file__))), asset_loc, asset)
```

| Line | What it does |
|---|---|
| 15 | It needs the name of the file, and the name of the folder. |
| 16 | Start at this file, go two folders up, and then into the folder. Give back the whole way to the file. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="18"
class TestGame(Widget):
    """Testgame to show off kivent_maps functionality."""

    def on_kv_post(self, *args):

        # Args required for Renderer init
        map_render_args = {
            'zones': ['general'],
            'frame_count': 2,
            'gameview': 'camera1',
            'shader_source': get_asset_path('positionshader.glsl', 'assets/glsl')
        }
        # Args for AnimationSystem init
        map_anim_args = {
            'zones': ['general'],
        }
        # Args for PolyRenderer init
        map_poly_args = {
            'zones': ['general'],
            'frame_count': 2,
            'gameview': 'camera1',
            'shader_source': 'poscolorshader.glsl'
        }

        # Initialise systems for 4 map layers and get the renderer and
        # animator names
        self.map_layers, self.map_layer_animators = \
                map_utils.load_map_systems(4, self.gameworld,
                        map_render_args, map_anim_args, map_poly_args)

        # Set the camera1 render order to render lower layers first
        self.camera1.render_system_order = reversed(self.map_layers)

        # Init gameworld with all the systems
        self.gameworld.init_gameworld(
            ['position', 'color', 'camera1', 'tile_map']
            + self.map_layers
            + self.map_layer_animators,
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 18 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 19 | A note for people: what is this game for? |
| 21 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 23 | A note for people. Python skips it. |
| 24 | A list with wishes for the helpers that will draw the map: |
| 25 | work in the room `general`, |
| 26 | use 2 copies of the drawing list, so it stays smooth, |
| 27 | look through the camera `camera1`, |
| 28–29 | and use this shader, the little program for the graphics card. |
| 30 | A note for people. Python skips it. |
| 31 | Wishes for the helpers that make tiles move, like water: |
| 32–33 | work in the room `general`, |
| 34 | A note for people. Python skips it. |
| 35 | Wishes for the helpers that draw shapes, like the triangle on the map: |
| 36 | work in the room `general`, |
| 37 | use 2 copies of the drawing list, so it stays smooth, |
| 38 | look through the camera `camera1`, |
| 39–40 | and use this shader. It draws colors, not pictures. |
| 42–43 | A note for people. Python skips it. |
| 44 | We get two lists back: who draws, and who moves. (The `\` means: "this goes on in the next line".) |
| 45 | Make all those helpers for us! The map has 4 layers, like 4 sheets of glass on top of each other... |
| 46 | ...and these are our wishes. |
| 48 | A note for people. Python skips it. |
| 49 | Which layer is drawn first? The ground, and then the things on top of it. The camera wants to know it the other way around, so we use `reversed`. |
| 51 | A note for people. Python skips it. |
| 52 | Now wake up all the helpers. |
| 53 | First these four... |
| 54 | ...then all the helpers that draw the layers... |
| 55 | ...and all the helpers that make them move. |
| 56 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="59"
    def init_game(self):
        self.setup_states()
        self.setup_tile_map()
        self.set_state()
```

| Line | What it does |
|---|---|
| 59 | The job that starts when all the helpers are awake. |
| 60 | Tell the game what "playing" means. |
| 61 | Read the map. |
| 62 | Start playing! |

### Read the map

Somebody drew this map in the app **Tiled**. We only have to read it.

```python title="main.py" linenums="64"
    def setup_tile_map(self):
        # The map file to load
        # Change to hexagonal/isometric/isometric_staggered.tmx for other maps
        filename = get_asset_path('orthogonal.tmx','assets/maps')
        map_manager = self.gameworld.managers['map_manager']

        # Load TMX data and create a TileMap from it
        map_name = map_utils.parse_tmx(filename, self.gameworld)

        # Initialise each tile as an entity in the gameworld
        map_utils.init_entities_from_map(map_manager.maps[map_name],
                                       self.gameworld.init_entity)

        self.tilemap = map_manager.maps[map_name]
        Logger.info('timemap set')
```

| Line | What it does |
|---|---|
| 64 | The job that reads the map. |
| 65–66 | A note for people. Python skips it. |
| 67 | This is the file with the map. |
| 68 | The map manager looks after all the maps. We give it a short name. |
| 70 | A note for people. Python skips it. |
| 71 | Read the file. This one line also gets all the pictures! We get the name of the map back. |
| 73 | A note for people. Python skips it. |
| 74 | Make one toy box for every tile on the map... |
| 75 | ...with this job. |
| 77 | Remember the map. We need it when you tap. |
| 78 | Write a message: the map is ready. You can read it in the window where you typed `python main.py`. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="80"
    def setup_states(self):
        # We want renderers to be added and unpaused
        # and animators to be unpaused
        self.gameworld.add_state(state_name='main',
                systems_added=self.map_layers,
                systems_unpaused=self.map_layer_animators + self.map_layers)
```

| Line | What it does |
|---|---|
| 80 | A job that describes our states. |
| 81–82 | A note for people. Python skips it. |
| 83 | Make a new state, and call it `main`. |
| 84 | Which helpers may draw now? All the layers. |
| 85 | Which helpers must be awake? All of them. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="87"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 87 | The job that starts the game. |
| 88 | "The game is now in the state `main`." From here on, you see something. |

### Which tile did you tap?

```python title="main.py" linenums="90"
    def screen_touched(self,event):
        x,y = event.pos
        cx,cy = self.camera1.camera_pos
        x -= self.pos[0] + cx
        y -= self.pos[1] + cy

        Logger.info('Tile %d,%d clicked' % self.tilemap.get_tile_index(x,y))
```

| Line | What it does |
|---|---|
| 90 | The kv file calls this job when you tap. |
| 91 | Where is your finger? |
| 92 | Where is the camera? |
| 93 | The camera may have moved. So we work out where your finger is on the *map*: sideways... |
| 94 | ...and up. |
| 96 | Write down which tile it is. Tap, and look at the window where you typed `python main.py`! |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main.py" linenums="98"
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
| 98 | The plan of a little text box. |
| 99 | A place for the words. It's empty at first. |
| 101 | This job is done when the box is made. |
| 102 | First let `Widget` do its own start. Never forget this line! |
| 103 | Alarm clock: "do `update_fps` as soon as you can". |
| 105 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 106 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 107 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="110"
class YourAppNameApp(App):
    pass
```

| Line | What it does |
|---|---|
| 110 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 111 | Nothing more to do. The kv file does the rest. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="114"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 114 | "Did somebody start this file?" Then do the next line. |
| 115 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
#:import get_asset_path __main__.get_asset_path
#:set map_layers ['map_layer%d' % i for i in range(4)]
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |
| 2 | Get `get_asset_path`. It is the job that we made in the Python file. |
| 3 | Make a list of four names, from `map_layer0` to `map_layer3`. This file doesn't use it further down. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="5"
TestGame:
    on_touch_down: self.screen_touched(args[1])
```

| Line | What it does |
|---|---|
| 5 | Make our game, and put it in the window. |
| 6 | When you tap, do the job `screen_touched`. `args[1]` is the tap. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="8"
<TestGame>:
    gameworld: gameworld
    camera1: camera1
```

| Line | What it does |
|---|---|
| 8 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 9 | A shortcut. Python can now say `self.gameworld`. |
| 10 | A shortcut. Python can now say `self.camera1`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="11"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 250*1024
        system_count: 4
        zones: {'general': 100000}
```

| Line | What it does |
|---|---|
| 11 | Make the game world. |
| 12 | Its name in this file. |
| 13 | This is the helper that shows the pages. We make it further down. |
| 14 | How much memory the game may use: 250 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 15 | About how many helpers we have. KivEnt keeps places free for them. |
| 16 | A **zone** is a room. We make one room called `general`, with place for 100000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="17"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 17 | Make the helper that knows where things are. |
| 18 | Its name is `position`. Python uses this name too. |
| 19 | It works for our game world. |
| 20 | It looks after the things in the room `general`. |

### Helper: which color?

```yaml title="yourappname.kv" linenums="21"
        ColorSystem:
            system_id: 'color'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 21 | Make the helper that knows the color of things. |
| 22 | Its name is `color`. Python uses this name too. |
| 23 | It works for our game world. |
| 24 | It looks after the things in the room `general`. |

### Helper: the map

```yaml title="yourappname.kv" linenums="25"
        MapSystem:
            system_id: 'tile_map'
            id: tile_map
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 25 | Make the helper that knows which tile is where. |
| 26 | Its name is `tile_map`. Python uses this name too. |
| 27 | Its name in this file. |
| 28 | It works for our game world. |
| 29 | It looks after the things in the room `general`. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="30"
        GameView:
            system_id: 'camera1'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            pos: root.pos
            do_scroll_lock: False
            id: camera1
            updateable: True
```

| Line | What it does |
|---|---|
| 30 | Make a camera. |
| 31 | Its name is `camera1`. Python uses this name too. |
| 32 | It works for our game world. |
| 33 | The picture of the camera is as big as the game. |
| 34 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 35 | At the same place as the game. |
| 36 | The camera may go anywhere. With `True`, it must stay inside the map. |
| 37 | Its name in this file. |
| 38 | "Yes, call me again and again!" It does its work many times each second. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="39"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 39 | Make the helper that shows the pages. |
| 40 | Its name in this file. The game world used this name above. |
| 41 | As big as the thing it is in. |
| 42 | At the same place as the thing it is in. |
| 43 | A shortcut. Python can now say `self.gameworld`. |

### Which pages are there?

```yaml title="yourappname.kv" linenums="45"
<GameScreenManager>:
    MainScreen:
        id: main_screen
```

| Line | What it does |
|---|---|
| 45 | The rule for the helper that shows the pages. |
| 46 | It has one page: `MainScreen`. |
| 47 | Its name in this file. |

### What is on the page?

```yaml title="yourappname.kv" linenums="49"
<MainScreen@GameScreen>:
    name: 'main'

    FloatLayout:
        DebugPanel:
            size_hint: (.2, .1)
            pos_hint: {'x': .225, 'y': .025}
```

| Line | What it does |
|---|---|
| 49 | Make a new kind of page, called `MainScreen`. It starts as a normal `GameScreen`. |
| 50 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 52 | A box where you can put things at any place. |
| 53 | Put our little FPS box in it. |
| 54 | It is 0.2 of the page wide, and 0.1 high. (1 would be the whole page.) |
| 55 | Where? .225 of the page from the left, and .025 from the bottom. |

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

**Try tiles with six sides.** In line 67 of `main.py`, change `'orthogonal.tmx'` to `'hexagonal.tmx'`.

**Draw your own.** Open `examples/assets/maps/orthogonal.tmx` in Tiled, paint something, save it, and
run the game again.

!!! success "You made a world!"
    Now somebody needs to live in it.
