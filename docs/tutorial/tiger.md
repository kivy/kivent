---
title: "Hello, tiger!"
description: Show an SVG drawing that stays sharp when it is big.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/tiger.md instead. -->

# 11. Hello, tiger!

**A drawing you can carry around.**

![A tiger drawing gets pulled around the window](../images/tutorial/tiger.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/11_svg_demo
    python main.py
    ```

2. Hold the window and pull. The tiger comes along. :tiger:

## The idea

A photo is made of dots. An **SVG** is made of lines, like a drawing. Make it big, and it stays sharp! We cut the drawing into triangles, and move all of them with your finger.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
import kivy
from kivy.app import App
from kivy.logger import Logger
from kivy.uix.widget import Widget
import kivent_core
from kivent_core.rendering.svg_loader import SVG
from kivy.properties import NumericProperty
```

| Line | What it does |
|---|---|
| 1 | Get **Kivy**. It opens the window, and it feels your fingers and your mouse. |
| 2 | `App` is an empty app. We build our game on top of it. |
| 3 | `Logger` writes messages in the window where you typed `python main.py`. |
| 4 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 5 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 6 | A tool to read SVG drawings. We don't use it here, because the model manager does it for us. |
| 7 | `NumericProperty` holds a number. When it changes, the screen changes too. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="10"
class TestGame(Widget):
    entity_id = NumericProperty(None)

    def on_kv_post(self, *args):
        self.uuids = {}
        self.gameworld.init_gameworld(
            ['position', 'poly_renderer'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 10 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 11 | A place for the number of the tiger. It's empty at first. |
| 13 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 14 | An empty list with names. Nobody uses it, so you can delete it. |
| 15 | Wake up the helpers. In the next line, we tell which ones. |
| 16 | The names of the helpers. `poly_renderer` draws shapes that are made of triangles. |
| 17 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="20"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.load_svg()
```

| Line | What it does |
|---|---|
| 20 | The job that starts when all the helpers are awake. |
| 21 | Tell the game what "playing" means. |
| 22 | Start playing! |
| 23 | Get the tiger. |

### Move it with your finger

```python title="main.py" linenums="25"
    def on_touch_move(self, touch):
        if self.entity_id is not None:
            entity = self.gameworld.entities[self.entity_id]
            position = entity.position
            position.x += touch.dx
            position.y += touch.dy
```

| Line | What it does |
|---|---|
| 25 | Kivy calls this job each time your finger moves. |
| 26 | Do we have a tiger already? |
| 27 | Then get its box. |
| 28 | Take its place out of the box. |
| 29 | Move it sideways, as far as your finger went. |
| 30 | Move it up or down, as far as your finger went. |

### Get the tiger

The drawing is made of many shapes: an eye, an ear, a stripe... We turn them all into triangles, because the graphics card can only draw triangles.

```python title="main.py" linenums="33"
    def load_svg(self):
        model_manager = self.gameworld.model_manager
        data = model_manager.get_model_info_for_svg("tiger.svg")
        load_model_from_model_info = model_manager.load_model_from_model_info
        init_entity = self.gameworld.init_entity
        model_data = data['model_info']
        svg_name = data['svg_name']
        model_infos = []
        entity_to_copy = None
        final_infos = model_manager.combine_model_infos(model_data)
        svg_bounds = model_manager.get_center_and_bbox_from_infos(final_infos)
        center = svg_bounds['center']
        neg_center = [-center[0], -center[1]]
        for model_info in final_infos:
            model_name = load_model_from_model_info(model_info, svg_name)
            model = model_manager.models[model_name]
            Logger.info(model.vertex_count)
            model.add_all_vertex_attribute('pos', neg_center)
            create_dict = {
                'position': (300, 300),
                'poly_renderer': {'model_key': model_name},
            }
            if entity_to_copy is not None:
                create_dict['position'] = entity_to_copy
            ent = init_entity(create_dict, ['position', 'poly_renderer'])
            if entity_to_copy is None:
                entity_to_copy = self.gameworld.entities[ent]
                self.entity_id = ent
```

| Line | What it does |
|---|---|
| 33 | The job that reads the drawing, and shows it. |
| 34 | The model manager looks after all the shapes. We give it a short name. |
| 35 | Read the drawing. We get a big pile of shapes. |
| 36 | A short name for the job that makes one real shape. |
| 37 | `init_entity` makes a new entity. We give it a short name, because we use it a lot. |
| 38 | Take the shapes out of the pile. |
| 39 | Take the name of the drawing. |
| 40 | An empty list. Nobody uses it, so you can delete it. |
| 41 | Here we remember the first piece of the tiger. It's empty at first. |
| 42 | Put many little shapes together, so there are only a few big ones. That's faster. |
| 43 | Measure the tiger. How big is it, and where is its middle? |
| 44 | This is its middle. |
| 45 | The same numbers, but less than zero. We need them to push the tiger back. |
| 46 | Do the lines below for each piece of the tiger. |
| 47 | Make the real shape. We get its name back. |
| 48 | Get that shape. |
| 49 | Write down how many corners it has. You can read it in the window where you typed `python main.py`. |
| 50 | Push all the corners back, so the middle of the tiger is at 0, 0. |
| 51 | Open the toy box. Now we put the components in: |
| 52 | its place: 300 to the right, and 300 up, |
| 53–54 | and its shape. |
| 55 | Is this *not* the first piece? |
| 56 | Then use the place of the first piece. Now all the pieces move together! |
| 57 | Give the box to the game. |
| 58 | Is this the first piece? |
| 59 | Then remember it. |
| 60 | And remember its number. This is the piece that your finger moves. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="65"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=[],
            systems_removed=[], systems_paused=[],
            systems_unpaused=[],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 65 | A job that describes our states. |
| 66 | Make a new state, and call it `main`. |
| 67 | Which helpers may draw now? Nobody yet. |
| 68 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 69 | Which helpers must wake up from their nap? Nobody. |
| 70 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="72"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 72 | The job that starts the game. |
| 73 | "The game is now in the state `main`." From here on, you see something. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="76"
class YourAppNameApp(App):
    def build(self):
        pass
```

| Line | What it does |
|---|---|
| 76 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 77 | Kivy calls this job to build the app. |
| 78 | "Do nothing." The kv file already says that the game must be shown. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="81"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 81 | "Did somebody start this file?" Then do the next line. |
| 82 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="3"
TestGame:
```

| Line | What it does |
|---|---|
| 3 | Make our game, and put it in the window. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="5"
<TestGame>:
    gameworld: gameworld
```

| Line | What it does |
|---|---|
| 5 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 6 | A shortcut. Python can now say `self.gameworld`. |

### Paint the page white

```yaml title="yourappname.kv" linenums="7"
    canvas.before:
        Color:
            rgb: (1., 1., 1.)
        Rectangle:
            size: self.size
            pos: self.pos
```

| Line | What it does |
|---|---|
| 7 | "Paint this first, behind everything else." |
| 8 | Pick a color... |
| 9 | ...white! The numbers are red, green and blue. All of them at 1 is white. |
| 10 | Paint a rectangle... |
| 11 | ...as big as the game... |
| 12 | ...and at the same place. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="13"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 2000*1024
        size_of_entity_block: 128
        system_count: 8
        zones: {'general': 1000000}
        model_format_allocations: {'vertex_format_2f4ub': (100000*1024, 100000*1024)}
```

| Line | What it does |
|---|---|
| 13 | Make the game world. |
| 14 | Its name in this file. |
| 15 | This is the helper that shows the pages. We make it further down. |
| 16 | How much memory the game may use: 2000 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 17 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 18 | About how many helpers we have. KivEnt keeps places free for them. |
| 19 | A **zone** is a room. This one is huge: it has place for a million things. |
| 20 | How much memory the shapes may use, in KiB. Shapes with many corners need more. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="21"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
            size_of_component_block: 512
```

| Line | What it does |
|---|---|
| 21 | Make the helper that knows where things are. |
| 22 | Its name is `position`. Python uses this name too. |
| 23 | It works for our game world. |
| 24 | It looks after the things in the room `general`. |
| 25 | How big its blocks of memory are, in KiB. You can leave it like this. |

### Helper: draw shapes!

```yaml title="yourappname.kv" linenums="26"
        PolyRenderer:
            gameworld: gameworld
            zones: ['general']
            frame_count: 2
            updateable: True
            size_of_batches: 786
            max_batches: 400
            size_of_component_block: 786
            shader_source: 'poscolorshader.glsl'
```

| Line | What it does |
|---|---|
| 26 | Make the helper that draws shapes made of triangles. |
| 27 | It works for our game world. |
| 28 | It looks after the things in the room `general`. |
| 29 | Use 2 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 30 | "Yes, call me again and again!" It does its work many times each second. |
| 31 | It draws things in groups. This is how big a group may be, in KiB. |
| 32 | And this is how many of those groups there may be. |
| 33 | How big its blocks of memory are, in KiB. You can leave it like this. |
| 34 | Use `poscolorshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="35"
    GameScreenManager:
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
        GameScreen:
            name: 'main'
```

| Line | What it does |
|---|---|
| 35–36 | Make the helper that shows the pages. |
| 37 | Its name in this file. The game world used this name above. |
| 38 | As big as the thing it is in. |
| 39 | At the same place as the thing it is in. |
| 40 | A shortcut. Python can now say `self.gameworld`. |
| 41 | One page. |
| 42 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Change the tiger into a space ship.** In line 35 of `main.py`, change `tiger.svg` to `ship.svg`.

!!! success "Good tiger!"
    You can draw your own SVG with [Inkscape](https://inkscape.org).
