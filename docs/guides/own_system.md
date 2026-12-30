---
title: Make your own system
description: Write a KivEnt game system in Python, and choose what its message in init_entity looks like.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/guides/own_system.md instead. -->

# Make your own system

Does something in your game need data **and** work? "Every monster has health." "Every coin
goes up and down." Then make a system.

You decide everything: the **name**, what the **message** in the dictionary looks like, and what
happens in every frame.

![Asteroids go up and down, each with its own speed](../images/guides/own_system.gif){ .game }

## The smallest one

```python
from kivent_core.systems.gamesystem import GameSystem
from kivy.factory import Factory


class HealthSystem(GameSystem):
    pass


Factory.register('HealthSystem', cls=HealthSystem)
```

```yaml
HealthSystem:
    system_id: 'health'
    gameworld: gameworld
```

That already works! Put `'health'` in `init_gameworld`, and then:

```python
monster = self.gameworld.init_entity(
    {'position': (300, 200), 'health': {'points': 3, 'name': 'Bob'}},
    ['position', 'health'])

self.gameworld.entities[monster].health.points -= 1
```

Why does it work? The message of a Python system is a dictionary. **Every name in it becomes a
variable of the component**: `points` and `name`. You didn't have to tell anybody about them.

## The three jobs you can write

| Job | When does KivEnt call it? | Write it when... |
|---|---|---|
| `init_component` | an entity is made | you want values to start with, or another kind of message |
| `update` | 60 times each second | it should do something |
| `clear_component` | an entity is removed | something must be cleaned up |

You don't need all of them. The health system above has none!

## A whole one

This one moves things up and down. You can run it:

```bash
cd examples
python ../docs/code/own_system.py
```

### Get the tools

```python title="own_system.py" linenums="1"
from math import sin
from random import randint, uniform

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.uix.widget import Widget

texture_manager.load_atlas('assets/background_objects.atlas')
```

| Line | What it does |
|---|---|
| 1 | `sin` makes a wave: a number that goes up and down between -1 and 1. |
| 2 | Two tools for luck. `randint` picks a whole number, and `uniform` also picks numbers like 2.7. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 7 | `App` is an empty app. We build our game on top of it. |
| 8 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 9 | `Builder` reads the kv words, which describe how things look. |
| 10 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 12 | Load a sheet of pictures. |

### The system

```python title="own_system.py" linenums="15"
class BounceSystem(GameSystem):
    """Moves things up and down."""

    def init_component(self, component_index, entity_id, zone, args):
        box = {'speed': 3, 'height': 60, 'time': 0}
        box.update(args)
        super().init_component(component_index, entity_id, zone, box)
        component = self.components[component_index]
        component.place = self.gameworld.entities[entity_id].position
        component.middle = component.place.y
```

| Line | What it does |
|---|---|
| 15 | Our own system. It starts as an empty `GameSystem`. |
| 16 | A note for people. |
| 18 | KivEnt calls this when an entity with `'bounce'` is made. `args` is what you wrote in the dictionary, like `{'speed': 2}`. |
| 19 | What if somebody forgets the speed? These are the values to start with. |
| 20 | Now put the values from `args` over them. |
| 21 | The normal work of a `GameSystem`: every name in `box` becomes a variable of the component. |
| 22 | Get the new component. |
| 23 | Remember the *position component* of the same entity. This works because `position` comes before `bounce` in the order! We ask one time here, and not in every frame. |
| 24 | Remember where it started. |

### Its work

```python title="own_system.py" linenums="26"
    def update(self, dt):
        for component in self.components:
            if component is None:
                continue
            component.time += dt
            wave = sin(component.time * component.speed)
            component.place.y = component.middle + wave * component.height
```

| Line | What it does |
|---|---|
| 26 | KivEnt calls this again and again, 60 times each second. `dt` is the time in seconds. |
| 27 | Go through all components of this system. |
| 28 | When an entity is removed, it leaves a hole in the list. The hole is `None`. |
| 29 | Skip it. |
| 30 | A bit more time is over. |
| 31 | Where are we in the wave? A number between -1 and 1. |
| 32 | Change the position. The renderer reads it, and draws the asteroid there. The two systems don't know each other! |

### Use it in the kv file

```python title="own_system.py" linenums="35"
Factory.register('BounceSystem', cls=BounceSystem)

Builder.load_string('''
<Game>:
```

| Line | What it does |
|---|---|
| 35 | Tell Kivy the name, so the kv words below can use it. |
| 37 | Read these kv words. |
| 38 | The rule for our game: "every `Game` looks like this". |

### The game world

This is the big box. All the helpers live in it.

```python title="own_system.py" linenums="39"
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 1000}
```

| Line | What it does |
|---|---|
| 39 | Make the game world. |
| 40 | Its name in this file. |
| 41 | The helper that shows the pages. |
| 42 | How much memory the game may use, in KiB. |
| 43 | A **zone** is a room. We make one room called `general`, with place for 1000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```python title="own_system.py" linenums="44"
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        BounceSystem:
            system_id: 'bounce'
            gameworld: gameworld
            updateable: True
```

| Line | What it does |
|---|---|
| 44 | Make the helper that knows where things are. |
| 45 | It works for our game world. |
| 46 | It looks after the things in the room `general`. |
| 47 | Our own system! |
| 48 | Its name. This is the word you write in the dictionary. |
| 49 | A shortcut. Python can now say `self.gameworld`. |
| 50 | "Please call my `update`!" Without this line, nothing moves. |

### Helper: draw it!

This one puts the pictures on the screen.

```python title="own_system.py" linenums="51"
        Renderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 51 | Make the helper that draws. |
| 52 | It works for our game world. |
| 53 | It looks after the things in the room `general`. |
| 54 | A little program for the graphics card. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```python title="own_system.py" linenums="55"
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
| 55 | Make the helper that shows the pages. |
| 56 | Its name in this file. |
| 57 | As big as the game. |
| 58 | It works for our game world. |
| 59 | One page. |
| 60–61 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |

### The game

```python title="own_system.py" linenums="64"
class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'bounce', 'renderer'], callback=self.start)

    def start(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['renderer'], systems_unpaused=['bounce'])
        self.gameworld.state = 'main'
        for x in range(50, int(self.width), 50):
            self.gameworld.init_entity(
                {
                    'position': (x, self.height / 2),
                    'bounce': {'speed': uniform(1, 5), 'height': randint(20, 200)},
                    'renderer': {'texture': 'asteroid1', 'size': (45, 45)},
                },
                ['position', 'bounce', 'renderer'])


class OwnSystemApp(App):
    def build(self):
        return Game()
```

| Line | What it does |
|---|---|
| 64 | The plan of our game. |
| 65 | Kivy calls this when the kv words have been read. |
| 66 | Find the game world. |
| 67 | Wake up the systems. They are updated in this order, too. |
| 68 | Our own one is in the list. When all are awake, do the job `start`. |
| 70 | When all is ready. |
| 71 | Make a state: |
| 72 | its name is `main`, and it shows the page `main`. |
| 73 | The renderer may draw, and our system may work. |
| 74 | Start! |
| 75 | One asteroid every 50 steps, from the left side to the right side of the window. |
| 76 | Make an entity: |
| 77 | the dictionary, |
| 78 | where it is: in the middle, between the bottom and the top, |
| 79 | how it bounces: this is the `args` of our system! |
| 80–81 | and how it looks. |
| 82 | And the order. `position` must come before `bounce`. |
| 85 | The app. |
| 86 | Kivy calls this when the app starts. |
| 87 | Make our game. |

### Go!

These lines are in almost every Python program.

```python title="own_system.py" linenums="90"
if __name__ == '__main__':
    OwnSystemApp().run()
```

| Line | What it does |
|---|---|
| 90 | "Did somebody start this file?" Then do the next line. |
| 91 | Go! |

## Your own message

Here the message is only a number, not a dictionary. You choose!

```python
class HealthSystem(GameSystem):
    def init_component(self, component_index, entity_id, zone, points):
        super().init_component(
            component_index, entity_id, zone, {'points': points})
```

```python
{'position': (300, 200), 'health': 3}
```

This is what `PositionSystem2D` does too. It wants two numbers, because somebody wrote its
`init_component` like that. Now you know the secret of the
[big dictionary](init_entity.md).

## Good to know

- **Skip `None`.** `self.components` has holes where entities were removed. This is also so for the
  systems of KivEnt, such as `position`. `memrange` skips the holes for you:

    ```python
    from kivent_core.memory_handlers.utils import memrange

    for place in memrange(self.gameworld.system_manager['position'].components):
        print(place.pos)
    ```

- **Order.** If your `init_component` looks at the position, `position` must come first in the
  list of `init_entity`.
- **Remove entities safely.** Don't call `remove_entity` for the entity that your loop is
  looking at. Tell the `GameWorld` to do it at the end of the frame:

    ```python
    self.gameworld.entities_to_remove.append(component.entity_id)
    ```

    Do it only one time for each entity!

- **Pause.** A system can take a nap: `systems_paused` in a [state](states.md), or
  `system.paused = True`.
- **Slower is OK.** Does it have to think 60 times each second? In the kv file,
  `update_time: 1 / 10.` makes it 10 times.
- **One system, no components.** A system can also just call `update` of your own objects. The
  [gem forest](../tutorial/objects/game.md) does that. Then write `do_components: False`.

## When Python is too slow

A Python system is fine for some hundred components. For thousands, write the same system in
Cython. Then a component is a C struct, and the loop runs without Python. The steps are the
same:

| Python | Cython |
|---|---|
| `GameSystem` | `StaticMemGameSystem` |
| put in what you like | write a `struct`. Its first field must be `entity_id`. |
| `component.time` | a class built on `MemComponent` that reads the struct |
| `init_component` | the same, and it fills the struct |
| you may skip `clear_component` | you **must** write it, because memory is used again |
| no zones | `zones: ['general']` |

[A faster helper](../tutorial/cython.md) makes one, and explains every line. But first read
[Fast Python](fast_python.md). Often you don't need Cython at all.
