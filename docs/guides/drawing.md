---
title: Drawing
description: Pick the right renderer, understand shared models, and draw many things quickly.
---

# Drawing

A thing that you can see needs three parts:

| Part | What it is |
|---|---|
| **Texture** | The picture |
| **Model** | The shape that the picture sits on. For pictures, that's a rectangle. |
| **Renderer** | The system that draws it |

## Pick a renderer

Take the smallest one that can do what you need. It sends less data to the graphics card.

| Your things... | Renderer | Shader in `examples/assets/glsl` |
|---|---|---|
| only move | `Renderer` | `positionshader.glsl` |
| also turn | `RotateRenderer` | `positionrotateshader.glsl` |
| move and change color | `ColorRenderer` | `positioncolorshader.glsl` |
| turn and change color | `RotateColorRenderer` | `positioncolorrotateshader.glsl` |
| can do everything | `RotateColorScaleRenderer` | `positioncolorrotatescaleshader.glsl` |
| have no picture, only colors | the ones with `Poly` in their name | `poscolorshader.glsl`, in `examples/12_drawing_shapes` |

!!! warning "The shader must fit"
    A **shader** is a small program for the graphics card. Each kind of renderer sends other data,
    so each needs its own shader. If you see nothing, or only garbage, look at `shader_source`
    first.

## Models are shared

When you write `'size': (45, 45)`, KivEnt makes a model for this picture. The next entity with the
same picture gets the **same** model. That saves memory, but:

```python
rock = self.gameworld.entities[rock_id]
rock.rotate_renderer.width = 90    # ALL rocks with this picture are bigger now!
```

What to do:

| You want | Do this |
|---|---|
| all the same size | nothing, it's perfect |
| a few sizes | give each size a name: `'size': (90, 90), 'copy_name': 'big_rock'` |
| every one has its own size | a renderer with `scale` in its name |
| only this one is different | `'copy': True` in the dictionary |

You can also make the models yourself, one time, when the game starts. The gem forest does that:

```python
models = self.gameworld.model_manager
models.load_textured_rectangle('vertex_format_4f', 45, 45, 'asteroid1', 'small_rock')
models.load_textured_rectangle('vertex_format_4f', 90, 90, 'asteroid1', 'big_rock')
```

```python
'rotate_renderer': {'texture': 'asteroid1', 'model_key': 'big_rock'}
```

With `model_key`, the model must already be there, and the size comes from the model. A `'size'` next to
it does nothing.

You say the format, the width, the height, the picture, and then a name that you choose. The
format is in `model_format` of [your renderer](../reference/renderers.md). For all renderers with
pictures, it's `vertex_format_4f`.

## Look the other way

A hero who can look right can also look left. You don't need a second picture:

```python
models.load_textured_rectangle('vertex_format_4f', 96, 96, 'hero', 'hero_left')
models.models['hero_left'].flip_textured_rectangle_horizontally()
```

## What is in front?

**Two renderers:** the camera has a list, `render_system_order`. The **first** in it is in front. It
doesn't matter where things stand.

**Inside one renderer,** it depends on your picture files, and on `y_sort`:

| | Who is on top? |
|---|---|
| [1. Separate picture files](#1-separate-picture-files) | everything from the group that was made last |
| [2. One atlas](#2-one-atlas) | usually whoever was made last |
| [3. With `y_sort`](#3-with-y_sort) | whoever stands lower on the screen |

Let's look at all three. You can run this program:

```bash
cd examples
python ../docs/code/in_front.py
```

It makes the same little forest three times, always in this order:

```python title="in_front.py" linenums="68"
    def draw_forest(self, renderer, prefix, x):
        y = self.height / 2
        self.draw(renderer, prefix + 'monster', x - 45, y - 70)
        self.draw(renderer, prefix + 'tree', x, y)
        self.draw(renderer, prefix + 'hero', x + 40, y - 60)
        self.draw(renderer, prefix + 'monster', x + 10, y + 65)
```

| Line | What it does |
|---|---|
| 68 | Make one forest. `renderer` says who draws it, `prefix` is the start of the picture names, and `x` is the place from left to right. |
| 69 | The middle of the window, from bottom to top. |
| 70 | **First, a monster.** It stands lower than the tree, so it should be **in front** of it. |
| 71 | **Second, the tree.** |
| 72 | **Third, the hero.** She also stands lower than the tree, so she should be in front of it too. |
| 73 | **Last, another monster.** It stands higher than the tree, so it should be **behind** it. |

### 1. Separate picture files

![Both monsters are under the tree, and the hero is in front of it](../images/guides/in_front_files.png){ width="210" }

Every picture is its own file:

```python title="in_front.py" linenums="8"
texture_manager.load_image('assets/in_front/tree.png')
texture_manager.load_image('assets/in_front/hero.png')
texture_manager.load_image('assets/in_front/monster.png')
```

| Line | What it does |
|---|---|
| 8 | Load the picture of the tree. Its name is now `tree`. |
| 9 | Load the hero. |
| 10 | Load the monster. |

```yaml title="in_front.py" linenums="24"
        Renderer:
            system_id: 'files'
            system_names: ['files', 'position']
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 24 | A helper that draws. |
| 25 | Its name is `files`. |
| 26 | What it works with: itself first, and then the positions. |
| 27 | It belongs to our world. |
| 28 | It uses the memory with the name `general`. |
| 29 | The small program for the graphics card that fits this renderer. |

```python title="in_front.py" linenums="64"
        self.draw_forest('files', '', left)
```

| Line | What it does |
|---|---|
| 64 | Make the left forest with this renderer. Nothing comes before the picture names, so the prefix is empty. |

The renderer makes one **group** for each picture file, and draws one group after the other. The
group that was made first is drawn first, so everything from a later group covers it. Here:

1. The monsters, because a monster was made first.
2. The tree.
3. The hero.

So **both** monsters are under the tree. The first one should be in front of it! The other two are
right, but only by luck.

- The order of *loading* the pictures doesn't matter. A group is made together with its **first
  sprite**.
- When the last sprite of a group is removed, the group is gone. Make such a sprite again, and it gets
  a new group, **on top** of all the others.

### 2. One atlas

![The first monster is under the tree, and the last monster is on top of it](../images/guides/in_front_atlas.png){ width="210" }

All pictures are in one file:

```python title="in_front.py" linenums="12"
texture_manager.load_atlas('assets/in_front/forest.atlas')
```

| Line | What it does |
|---|---|
| 12 | Load one sheet with all three pictures. Their names are `forest_tree`, `forest_hero` and `forest_monster`. |

```yaml title="in_front.py" linenums="30"
        Renderer:
            system_id: 'atlas'
            system_names: ['atlas', 'position']
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 30 | A helper that draws. |
| 31 | Its name is `atlas`. |
| 32 | What it works with: itself first, and then the positions. |
| 33 | It belongs to our world. |
| 34 | It uses the memory with the name `general`. |
| 35 | The small program for the graphics card that fits this renderer. |

```python title="in_front.py" linenums="65"
        self.draw_forest('atlas', 'forest_', middle)
```

| Line | What it does |
|---|---|
| 65 | Make the middle forest. Its picture names start with `forest_`. |

One file normally means one group. Inside a group, a sprite that was made later is usually on top. So
the last monster now covers the tree, although it stands behind it. And the first monster is still
under the tree. Now both are wrong!

!!! warning "Don't count on the order"
    When you remove a sprite, its place in the group becomes free, and a new sprite can take it. Then
    the new one is *under* sprites that are older. And when a group is full, KivEnt makes another one
    for the same file, on top of the others.

### 3. With y_sort

![The first monster and the hero are in front of the tree, and the last monster is behind it](../images/guides/in_front_sorted.png){ width="210" }

The same atlas, and one more line:

```yaml title="in_front.py" linenums="36"
        Renderer:
            system_id: 'sorted'
            system_names: ['sorted', 'position']
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
            y_sort: True
```

| Line | What it does |
|---|---|
| 36 | A helper that draws. |
| 37 | Its name is `sorted`. |
| 38 | What it works with: itself first, and then the positions. |
| 39 | It belongs to our world. |
| 40 | It uses the memory with the name `general`. |
| 41 | The small program for the graphics card that fits this renderer. |
| 42 | **Whoever stands lower on the screen is in front.** |

```python title="in_front.py" linenums="66"
        self.draw_forest('sorted', 'forest_', right)
```

| Line | What it does |
|---|---|
| 66 | Make the right forest, with the same pictures as the middle one. |

Now everybody is right, and it doesn't matter who was made first. That's what you want in a game seen
from above, where the hero can walk around a tree.

It works with separate files too, but one atlas needs fewer **draw calls**. That's how often the
renderer has to ask the graphics card. This whole forest needs only one. With separate files, KivEnt
has to change between them again and again.

!!! warning "Only inside one renderer"
    `y_sort` doesn't compare things from two renderers. Put everything that can cover each other into
    the **same** one: the hero, the trees and the monsters. The ground stays in its own renderer.

**Where are the feet?** KivEnt looks at the lowest point of the picture. Are the feet higher than that?
Then say how much, with `sort_offset`. Here the tree has long roots, and the hero may stand on them:

```python
'sorted': {'texture': 'forest_tree', 'sort_offset': 24}
```

A negative number brings something to the front. That's good for smoke, or for a bird in the air. You
can change it later too: `entity.sorted.sort_offset = -50`. It doesn't move the picture. (With
[`upright`](camera.md#keep-everybody-standing), a picture turns around this place.)

!!! tip "Three things to know"
    - **Set `y_sort` in the kv file.** After `init_gameworld` it's too late.
    - **More than 1000 things?** Make `size_of_batches` bigger, so that they fit in one group.
    - **Is one drawing made of several entities on top of each other?** Then don't sort it, because
      its parts could change places.

### The rest of the program

```python title="in_front.py" linenums="1"
import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.core.window import Window
from kivy.lang import Builder
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 2 | `texture_manager` looks after all the pictures. |
| 3 | `App` is an empty app. We build ours on top of it. |
| 4 | The window. We want to change its color. |
| 5 | `Builder` reads the kv words, which describe how things look. |
| 6 | A `Widget` is an empty thing on the screen. Our game will be one. |

```yaml title="in_front.py" linenums="14"
Builder.load_string('''
<Game>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 100}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 14 | Read these kv words. |
| 15 | This is what our `Game` looks like. |
| 16 | The world. It looks after all entities. |
| 17 | Its name in this file. |
| 18 | It changes the screens with the helper called `screens`. |
| 19 | How much memory the world gets, in KiB. |
| 20 | One kind of memory, with the name `general` and room for 100 entities. |
| 21 | A helper that knows where everything is. |
| 22 | It belongs to our world. |
| 23 | It uses the memory with the name `general`. |

```yaml title="in_front.py" linenums="43"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
''')
```

| Line | What it does |
|---|---|
| 43 | The helper that shows the screens. |
| 44 | Its name in this file. |
| 45 | As big as the game. |
| 46 | It belongs to our world. |
| 47 | One empty screen. |
| 48 | Its name is `main`. |

```python title="in_front.py" linenums="52"
class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'files', 'atlas', 'sorted'], callback=self.start_game)
```

| Line | What it does |
|---|---|
| 52 | Our game is a widget. |
| 53 | Kivy calls this when the kv words are ready. |
| 54 | Get the world from the kv words, and remember it. |
| 55 | Start the world. |
| 56 | These are the names of all helpers in it. When they are ready, call `start_game`. |

```python title="in_front.py" linenums="58"
    def start_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['files', 'atlas', 'sorted'])
        self.gameworld.state = 'main'
        left, middle, right = self.width / 6, self.width / 2, self.width * 5 / 6
```

| Line | What it does |
|---|---|
| 58 | The world is ready. |
| 59 | Describe a *state*, which says what is switched on. |
| 60 | Its name is `main`, and it shows the screen `main`. |
| 61 | It shows our three renderers. |
| 62 | Use this state now. |
| 63 | Three places from left to right, one for each forest. |

```python title="in_front.py" linenums="75"
    def draw(self, renderer, picture, x, y):
        self.gameworld.init_entity(
            {'position': (x, y), renderer: {'texture': picture}},
            ['position', renderer])
```

| Line | What it does |
|---|---|
| 75 | Draw one picture. `renderer` says who draws it. |
| 76 | Make an entity. |
| 77 | It has a place and a picture. `renderer` has no quotes here, because the name is in the variable. |
| 78 | Which part is made first? The position, because the renderer needs it. |

```python title="in_front.py" linenums="81"
class InFrontApp(App):
    def build(self):
        Window.clearcolor = (.1, .48, .33, 1)
        return Game()
```

| Line | What it does |
|---|---|
| 81 | Our app. |
| 82 | Kivy calls this when the app starts. |
| 83 | A dark green window, like a forest. The numbers are red, green, blue, and how solid it is. |
| 84 | Show our game. |

```python title="in_front.py" linenums="87"
if __name__ == '__main__':
    InFrontApp().run()
```

| Line | What it does |
|---|---|
| 87 | Only when you start this file yourself... |
| 88 | ...run the app. |

## How it works inside

Asking the graphics card to draw something takes time. Asking 1000 times takes 1000 times as
long. So the renderer collects everything with the same picture file in one **batch**, and asks
only one time.

!!! tip "The best trick for speed"
    Put all your pictures in one **atlas**. One atlas is one picture file, so everything fits in one
    batch.

Each renderer reserves memory for its batches when the game starts:

| Name | What it is |
|---|---|
| `size_of_batches` | How big is one batch, in KiB? |
| `max_batches` | How many batches can there be? |
| `frame_count` | How many copies of each? With 2, the graphics card can read one while KivEnt writes the other. |

Together: `max_batches × size_of_batches × frame_count × 2` KiB. If you have many renderers, this
is most of your memory. Give the small ones a small `max_batches`.

**Things that never move**, like the ground, don't have to be written again in every frame:

```yaml
Renderer:
    static_rendering: True
    force_update: True
```

All classes: [Renderers](../reference/renderers.md), [Inside the drawing](../reference/drawing.md).
