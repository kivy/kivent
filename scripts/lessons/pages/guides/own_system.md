---
title: Make your own system
description: Write a KivEnt game system in Python, and choose what its message in init_entity looks like.
---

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

{{ explain docs/code/own_system.py own_system }}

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
