---
title: A floor of tiles
description: Build a floor from many small squares.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/tiles.md instead. -->

# 13. A floor of tiles

**Put little squares next to each other. Now you have a floor!**

![A floor of colored tiles; the view moves over it](../images/tutorial/tiles.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/13_tilemap
    python main.py
    ```

2. Hold the window and pull, to walk over the floor.

## The idea

A big floor is many small squares next to each other. We make a list of rows, and each row is a list of tiles.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from kivy.app import App
from kivy.uix.widget import Widget
from random import choice, randint
from kivent_core.gameworld import GameWorld
from kivent_core.managers.resource_managers import texture_manager
from os.path import dirname, join, abspath
from kivent_core.systems.gamesystem import GameSystem
from kivent_maps import map_utils
from kivent_maps.map_system import MapSystem
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. |
| 4 | `GameWorld` is the box that everything lives in. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | Three tools to find files on your computer. |
| 7 | `GameSystem` is an empty helper. You can build your own helper on top of it. This example doesn't use it. |
| 8 | A box of tools for maps. |
| 9 | The helper that looks after maps. |

### Find a file

A small job that we use a lot. It finds a file in the folder with the pictures.

```python title="main.py" linenums="11"
def get_asset_path(asset, asset_loc):
    return join(dirname(dirname(abspath(__file__))), asset_loc, asset)
```

| Line | What it does |
|---|---|
| 11 | It needs the name of the file, and the name of the folder. |
| 12 | Start at this file, go two folders up, and then into the folder. Give back the whole way to the file. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="14"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['map_layer0', 'position', 'camera1', 'map_layer0_animator',
             'tile_map'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 14 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 15 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 16 | Wake up the helpers. In the next line, we tell which ones. |
| 17 | The names of the helpers: one that draws the tiles, the places, the camera, one that makes tiles blink... |
| 18 | ...and one for the map. |
| 19 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="21"
    def init_game(self):
        self.setup_states()
        self.load_textures()
        self.load_models()
        self.load_animations()
        self.set_state()
        self.setup_tile_map()
```

| Line | What it does |
|---|---|
| 21 | The job that starts when all the helpers are awake. |
| 22 | Tell the game what "playing" means. |
| 23 | Get the four pictures. |
| 24 | Make the shapes. |
| 25 | Make the blinking. |
| 26 | Start playing! |
| 27 | Make the map. |

### Get the pictures

Four pictures: an orange, a purple, a green and a blue square.

```python title="main.py" linenums="29"
    def load_textures(self):
        texture_manager.load_image(get_asset_path('orange-tile.png', 'assets'))
        texture_manager.load_image(get_asset_path('purple-tile.png', 'assets'))
        texture_manager.load_image(get_asset_path('green-tile.png', 'assets'))
        texture_manager.load_image(get_asset_path('blue-tile.png', 'assets'))
```

| Line | What it does |
|---|---|
| 29 | The job that loads the pictures. |
| 30 | Load the orange square. |
| 31 | Load the purple square. |
| 32 | Load the green square. |
| 33 | Load the blue square. |

### Make the tiles

A **model** is a shape with a picture on it. We make four squares of 64 by 64.

```python title="main.py" linenums="35"
    def load_models(self):
        model_manager = self.gameworld.model_manager
        model_manager.load_textured_rectangle('vertex_format_4f', 64., 64.,
                                              'orange-tile', 'orange-tile')
        model_manager.load_textured_rectangle('vertex_format_4f', 64., 64.,
                                              'purple-tile', 'purple-tile')
        model_manager.load_textured_rectangle('vertex_format_4f', 64., 64.,
                                              'green-tile', 'green-tile')
        model_manager.load_textured_rectangle('vertex_format_4f', 64., 64.,
                                              'blue-tile', 'blue-tile')
```

| Line | What it does |
|---|---|
| 35 | The job that makes the shapes. |
| 36 | The model manager looks after all the shapes. We give it a short name. |
| 37 | Make a rectangle, 64 wide and 64 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 38 | Put the orange picture on it. We call the shape `orange-tile` too. |
| 39 | Make a rectangle, 64 wide and 64 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 40 | Put the purple picture on it. We call the shape `purple-tile` too. |
| 41 | Make a rectangle, 64 wide and 64 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 42 | Put the green picture on it. We call the shape `green-tile` too. |
| 43 | Make a rectangle, 64 wide and 64 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 44 | Put the blue picture on it. We call the shape `blue-tile` too. |

### Make them blink

An **animation** is a list of pictures, and how long you see each one.

```python title="main.py" linenums="46"
    def load_animations(self):
        animation_manager = self.gameworld.animation_manager
        frames = [{
            'texture': 'orange-tile',
            'model': 'orange-tile',
            'duration': 500,
            },{
            'texture': 'purple-tile',
            'model': 'purple-tile',
            'duration': 500,
            },{
            'texture': 'green-tile',
            'model': 'green-tile',
            'duration': 500,
            },{
            'texture': 'blue-tile',
            'model': 'blue-tile',
            'duration': 500,
            }]
        animation_manager.load_animation('tile_animation', 4, frames)
```

| Line | What it does |
|---|---|
| 46 | The job that makes the blinking. |
| 47 | The animation manager looks after all the animations. We give it a short name. |
| 48 | Open the list of pictures. |
| 49 | First comes, or next comes, the orange picture... |
| 50 | ...on the orange tile. |
| 51 | You see it for 500 thousandths of a second. That is half a second. |
| 52 | The next picture: |
| 53 | First comes, or next comes, the purple picture... |
| 54 | ...on the purple tile. |
| 55 | You see it for 500 thousandths of a second. That is half a second. |
| 56 | The next picture: |
| 57 | First comes, or next comes, the green picture... |
| 58 | ...on the green tile. |
| 59 | You see it for 500 thousandths of a second. That is half a second. |
| 60 | The next picture: |
| 61 | First comes, or next comes, the blue picture... |
| 62 | ...on the blue tile. |
| 63 | You see it for 500 thousandths of a second. That is half a second. |
| 64 | Close the list. |
| 65 | Give the list to the manager. It's called `tile_animation`, and it has 4 pictures. |

### Make the floor

The floor has 100 rows, with 100 tiles in each row. We pick every tile with a bit of luck.

```python title="main.py" linenums="67"
    def setup_tile_map(self):
        map_manager = self.gameworld.managers["map_manager"]

        tiles = []
        for i in range(100):
            tiles_i = []
            for j in range(100):
                if randint(0,100) < 10:
                    tiles_i_j = [{'animation':'tile_animation', 'layer':0}]
                else:
                    tile_name = choice(['orange-tile', 'purple-tile', 'green-tile', 'blue-tile'])
                    tiles_i_j = [{'texture':tile_name,
                                 'model':tile_name,
                                 'layer':0}]
                tiles_i.append(tiles_i_j)
            tiles.append(tiles_i)

        map_manager.load_map('my_map', 100, 100, tiles)
        my_map = map_manager.maps['my_map']
        my_map.z_index_map = [0]
        my_map.tile_size = (64, 64)

        map_utils.init_entities_from_map(map_manager.maps['my_map'], self.gameworld.init_entity)
```

| Line | What it does |
|---|---|
| 67 | The job that makes the map. |
| 68 | The map manager looks after all the maps. We give it a short name. |
| 70 | An empty list for the whole floor. |
| 71 | Do the lines below 100 times, once for each row. |
| 72 | An empty list for this row. |
| 73 | Do the lines below 100 times, once for each tile in the row. |
| 74 | Throw dice from 0 to 100. Is it less than 10? That happens about 10 times in every 100. |
| 75 | Then this is a blinking tile. `layer` is the floor number: 0 is the ground. |
| 76 | If not... |
| 77 | ...pick one of the four colors. |
| 78 | This tile gets that picture, |
| 79 | that shape, |
| 80 | and it lies on the ground. |
| 81 | Put the tile at the end of the row. |
| 82 | The row is ready. Put it in the floor. |
| 84 | Give the floor to the manager. It's called `my_map`, and it's 100 by 100. |
| 85 | Get the map back, to tell it two more things: |
| 86 | there is one layer, number 0, |
| 87 | and every tile is 64 by 64. |
| 89 | Make one toy box for every tile. That's 10,000 boxes! |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="91"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
                                 systems_added=['map_layer0'],
                                 systems_unpaused=['map_layer0','map_layer0_animator'])
```

| Line | What it does |
|---|---|
| 91 | A job that describes our states. |
| 92 | Make a new state, and call it `main`. |
| 93 | Which helpers may draw now? The one for the tiles. |
| 94 | Which helpers must be awake? The one that draws, and the one that makes tiles blink. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="96"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 96 | The job that starts the game. |
| 97 | "The game is now in the state `main`." From here on, you see something. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="100"
class YourAppNameApp(App):
    pass
```

| Line | What it does |
|---|---|
| 100 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 101 | Nothing more to do. The kv file does the rest. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="104"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 104 | "Did somebody start this file?" Then do the next line. |
| 105 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
#:import get_asset_path __main__.get_asset_path
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |
| 2 | Get `get_asset_path`. It is the job that we made in the Python file. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="4"
TestGame:
```

| Line | What it does |
|---|---|
| 4 | Make our game, and put it in the window. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="6"
<TestGame>:
    gameworld: gameworld
```

| Line | What it does |
|---|---|
| 6 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 7 | A shortcut. Python can now say `self.gameworld`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="8"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        system_count: 5
        zones: {'general': 100000}
```

| Line | What it does |
|---|---|
| 8 | Make the game world. |
| 9 | Its name in this file. |
| 10 | This is the helper that shows the pages. We make it further down. |
| 11 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 12 | About how many helpers we have. KivEnt keeps places free for them. |
| 13 | A **zone** is a room. We make one room called `general`, with place for 100000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="14"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 14 | Make the helper that knows where things are. |
| 15 | Its name is `position`. Python uses this name too. |
| 16 | It works for our game world. |
| 17 | It looks after the things in the room `general`. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="18"
        Renderer:
            id: map_layer0
            gameworld: gameworld
            system_id: 'map_layer0'
            system_names: ['map_layer0','position']
            zones: ['general']
            frame_count: 2
            gameview: 'camera1'
            shader_source: get_asset_path('positionshader.glsl', 'assets/glsl')
```

| Line | What it does |
|---|---|
| 18 | Make the helper that draws. |
| 19 | Its name in this file. |
| 20 | It works for our game world. |
| 21 | Its name is `map_layer0`. Python uses this name too. |
| 22 | What does it need from the box? The picture and the place. |
| 23 | It looks after the things in the room `general`. |
| 24 | Use 2 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 25 | Look at the world through the camera called `camera1`. |
| 26 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: make tiles blink

```yaml title="yourappname.kv" linenums="27"
        AnimationSystem:
            id: map_layer0_animator
            gameworld: gameworld
            system_id: 'map_layer0_animator'
            system_names: ['map_layer0_animator','map_layer0']
            updateable: True
            zones: ['general']
```

| Line | What it does |
|---|---|
| 27 | Make the helper that swaps the pictures for us. |
| 28 | Its name in this file. |
| 29 | It works for our game world. |
| 30 | Its name is `map_layer0_animator`. Python uses this name too. |
| 31 | What does it need from the box? The animation and the picture. |
| 32 | "Yes, call me again and again!" It does its work many times each second. |
| 33 | It looks after the things in the room `general`. |

### Helper: the map

```yaml title="yourappname.kv" linenums="34"
        MapSystem:
            system_id: 'tile_map'
            id: tile_map
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 34 | Make the helper that knows which tile is where. |
| 35 | Its name is `tile_map`. Python uses this name too. |
| 36 | Its name in this file. |
| 37 | It works for our game world. |
| 38 | It looks after the things in the room `general`. |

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
            id: camera1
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
| 46 | Its name in this file. |
| 47 | "Yes, call me again and again!" It does its work many times each second. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="48"
    GameScreenManager:
        id: gamescreenmanager
```

| Line | What it does |
|---|---|
| 48 | Make the helper that shows the pages. |
| 49 | Its name in this file. The game world used this name above. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make more tiles blink.** In line 74 of `main.py`, change `randint(0,100) < 10` to `randint(0,100) < 50`.

!!! success "What a big floor!"
    Next, you use a map that somebody *drew*.
