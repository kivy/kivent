---
title: init_entity explained
description: What the big dictionary of init_entity means, who reads it, and how to fix every error.
---

# init_entity

`init_entity` puts one new thing in your game. You give it a **dictionary** and a **list**, and
you get a **number**:

```python
entity_id = gameworld.init_entity(components, order)
```

The dictionary looks scary at first. But there is only one rule:

!!! tip "The one rule"
    Each **name** in the dictionary is the name of a **system**.<br>
    Each **value** is a message to that system. KivEnt doesn't read it. It just hands it over.

So "what may I write there?" always has the same answer: *ask the system with that name.*

## Think of a school bag

You pack a bag for a new child. In it are letters: one for the sports teacher, one for the art
teacher. `init_entity` walks to each teacher, in the order of your list, and hands over the
letter. Only the art teacher understands the letter for the art teacher.

<figure class="drawing" markdown="0">
<svg viewBox="0 0 760 350" role="img" aria-label="init_entity gives each value of the dictionary to the system with the same name, in the order of the list.">
<g class="t"><text x="10" y="24" class="b">Your dictionary</text><text x="300" y="24" class="b">Your order</text><text x="500" y="24" class="b">The systems</text></g>
<g class="cell"><rect x="10" y="40" width="250" height="44"/><rect x="10" y="94" width="250" height="44"/><rect x="10" y="148" width="250" height="44"/><rect x="10" y="202" width="250" height="44"/></g>
<g class="t c"><text x="22" y="67">'position': (300, 200)</text><text x="22" y="121">'rotate': 0</text><text x="22" y="175">'rotate_renderer': {...}</text><text x="22" y="229">'cymunk_physics': {...}</text></g>
<g class="dot"><circle cx="340" cy="62" r="15"/><circle cx="340" cy="116" r="15"/><circle cx="340" cy="170" r="15"/><circle cx="340" cy="224" r="15"/></g>
<g class="t m b w"><text x="340" y="67">1</text><text x="340" y="121">2</text><text x="340" y="175">3</text><text x="340" y="229">4</text></g>
<g class="line"><path d="M262 62H322M358 62H492"/><path d="M262 116H322M358 116H492"/><path d="M262 170H322M358 170H492"/><path d="M262 224H322M358 224H492"/></g>
<g class="sys"><rect x="500" y="40" width="250" height="44" rx="8"/><rect x="500" y="94" width="250" height="44" rx="8"/><rect x="500" y="148" width="250" height="44" rx="8"/><rect x="500" y="202" width="250" height="44" rx="8"/></g>
<g class="t"><text x="512" y="67">PositionSystem2D: slot 1</text><text x="512" y="121">RotateSystem2D: slot 0</text><text x="512" y="175">RotateRenderer: slot 2</text><text x="512" y="229">CymunkPhysics: slot 1</text></g>
<g class="t"><text x="10" y="284" class="b">What is left at the end: one row of numbers</text></g>
<g class="cell"><rect x="10" y="296" width="110" height="44"/><rect x="120" y="296" width="110" height="44" class="hot"/><rect x="230" y="296" width="110" height="44" class="hot"/><rect x="340" y="296" width="110" height="44" class="hot"/><rect x="450" y="296" width="110" height="44" class="hot"/></g>
<g class="t m"><text x="65" y="323">entity 7</text><text x="175" y="323">1</text><text x="285" y="323">0</text><text x="395" y="323">2</text><text x="505" y="323">1</text></g>
</svg>
</figure>

After that, the dictionary is not needed any more. KivEnt doesn't keep it.

## A real one, piece by piece

This function makes an asteroid. You find it in many of the
[examples](../examples.md). Let's read it slowly.

### 1. Some numbers

```python
def create_asteroid(self, pos):
    x_vel = randint(-500, 500)
    y_vel = randint(-500, 500)
    angle = radians(randint(-360, 360))
    angular_velocity = radians(randint(-150, -150))
```

This is plain Python. `x_vel` and `y_vel` say how fast it flies: to the side, and up. `angle`
is which way it points, and `angular_velocity` is how fast it spins. `radians` turns degrees
into the numbers that KivEnt wants.

(`randint(-150, -150)` is always -150. So all asteroids spin the same way!)

### 2. The shape, from the inside out

The message for the physics system is the longest one. It has boxes in boxes, so we start with
the smallest box:

```python
    shape_dict = {
        'inner_radius': 0, 'outer_radius': 22,
        'mass': 50, 'offset': (0, 0)
    }
```

| Name | What it means |
|---|---|
| `inner_radius` | How big is the hole in the middle? 0 is no hole. |
| `outer_radius` | How big is the circle? The picture is 45 wide, so the circle is 22. |
| `mass` | How heavy is it? |
| `offset` | How far is the circle from the middle of the entity? |

Now this box goes into the next one:

```python
    col_shape = {
        'shape_type': 'circle', 'elasticity': .5,
        'collision_type': 1, 'shape_info': shape_dict, 'friction': 1.0
    }
    col_shapes = [col_shape]
```

| Name | What it means |
|---|---|
| `shape_type` | A circle. It could also be `'box'`, `'poly'` or `'segment'`. |
| `elasticity` | How bouncy? 0 is a sandbag, and 1 is a rubber ball. |
| `collision_type` | A number that *you* choose. "1 means asteroid." You need it when something should happen on a bump. |
| `shape_info` | The box from above. What must be in it depends on `shape_type`. |
| `friction` | How rough? 0 is ice. |

And `col_shapes` is a **list**, because one thing can have many shapes: a snowman is three
circles.

### 3. The message for the physics system

```python
    physics_component = {
        'main_shape': 'circle',
        'velocity': (x_vel, y_vel),
        'position': pos,
        'angle': angle,
        'angular_velocity': angular_velocity,
        'vel_limit': 250,
        'ang_vel_limit': radians(200),
        'mass': 50,
        'col_shapes': col_shapes
    }
```

`vel_limit` and `ang_vel_limit` say how fast it may ever fly and spin. You can leave these two
out. All the others must be there.

### 4. The dictionary

Now look how simple it really is. Four systems, four messages:

```python
    create_component_dict = {
        'cymunk_physics': physics_component,
        'rotate_renderer': {
            'texture': 'asteroid1',
            'size': (45, 45),
            'render': True
        },
        'position': pos,
        'rotate': 0,
    }
```

| Name: for which system? | Message: what does this system want? |
|---|---|
| `'position'` → `PositionSystem2D` | Two numbers, `(x, y)` |
| `'rotate'` → `RotateSystem2D` | One number, in radians |
| `'rotate_renderer'` → `RotateRenderer` | A dictionary: which picture, how big, and may you see it? |
| `'cymunk_physics'` → `CymunkPhysics` | The big dictionary from step 3 |

See? One wants two numbers, one wants one number, and two want a dictionary. **There is no
rule for the value**, because each system reads it in its own way.
[Here is what every system wants.](game_systems.md#all-systems)

### 5. The order

```python
    component_order = [
        'position', 'rotate', 'rotate_renderer', 'cymunk_physics'
    ]
    return self.gameworld.init_entity(create_component_dict, component_order)
```

A dictionary says **what**. The list says **in which order**. That matters, because some systems
look at what is already there:

- The renderer needs to know the position, so `position` comes first.
- The physics writes into `position` and `rotate`, so both must already be there.

!!! tip "An order that always works"
    `position`, `rotate`, `scale`, `color`, then the renderer, then `animation`, then physics,
    then your own systems.

### 6. What do you get back?

A number. That's the name of your new entity. Keep it, if you want to do something with it
later:

```python
asteroid_id = self.create_asteroid((300, 200))
```

## What happens inside

In simple Python, `init_entity` is only this:

```python
def init_entity(self, components_to_use, component_order, zone='general'):
    entity_id = self.get_entity(zone)              # 1. a free number
    for name in component_order:                   # 2. in your order:
        system = self.system_manager[name]         #    find the system,
        message = components_to_use[name]          #    take its message,
        system.create_component(entity_id, zone, message)   # hand it over
    return entity_id
```

And `create_component` of the system does three things: it takes a **free slot**, it writes the
number of this slot in the row of the entity, and it calls its own `init_component` with your
message. That last one is where the message is read.

## Use it later

```python
asteroid = self.gameworld.entities[asteroid_id]

asteroid.position.x                          # read
asteroid.rotate.r = radians(90)              # write
asteroid.rotate_renderer.texture_key = 'asteroid1'
asteroid.cymunk_physics.body.velocity = (0, 100)

self.gameworld.remove_entity(asteroid_id)    # throw it away
```

The names after the dot are the same names as in the dictionary. `remove_entity` goes through
your order backwards, and every system cleans up its own part.

??? question "Can I add or remove one component later?"
    Yes:

    ```python
    health = self.gameworld.system_manager['health']

    # Add. The second line makes sure that remove_entity cleans it up, too
    health.create_component(asteroid_id, 'general', {'points': 3})
    asteroid.load_order = asteroid.load_order + ['health']

    # Remove
    health.remove_component(asteroid.get_component_index('health'))
    asteroid.load_order = [n for n in asteroid.load_order if n != 'health']
    ```

## Help, I get an error!

These are the real messages. They don't always say what is wrong, so look here:

| You see | It means |
|---|---|
| `KeyError: 'rotate'` | `rotate` is in your list, but not in your dictionary. |
| `IndexError: list index out of range` | There is no system with this name. Look for a typing mistake, and look if it is in the kv file. **Or:** the physics comes before `position` and `rotate`. |
| `KeyError: 'asteroid9'` | There is no picture with this name. Did you load it? |
| `KeyError: 'friction'` | Something is missing in the dictionary for the physics. |
| `ValueError: ... is not in list` | This zone doesn't exist, or one of the systems doesn't have it in its `zones`. |
| `TypeError: 'int' object is not subscriptable` | The position must be two numbers: `(x, y)`. |
| `TypeError: 'int' object is not iterable` | Your own system wants a dictionary, but got a number. |
| `MemoryError` | The zone is full. [Make it bigger.](memory.md) |
| `NoComponentActiveError` | The entity doesn't have this component. **Did you forget it in the list?** |

The last one is sneaky. If a name is in the dictionary but **not in the list**, you get no error.
KivEnt just doesn't look at it.

## Six traps

??? warning "All my pictures have the same size!"
    Entities with the same picture share **one** shape (a *model*). When you give another
    `size`, it changes for all of them. The last one wins!

    ```python
    # Both asteroids are 200 big now
    'rotate_renderer': {'texture': 'asteroid1', 'size': (45, 45)}
    'rotate_renderer': {'texture': 'asteroid1', 'size': (200, 200)}

    ```

    There are two ways out. **Give the shape a name.** Everything with the same name shares it, so
    this is best for "small rocks and big rocks":

    ```python
    'rotate_renderer': {'texture': 'asteroid1', 'size': (45, 45), 'copy_name': 'small_rock'}
    'rotate_renderer': {'texture': 'asteroid1', 'size': (200, 200), 'copy_name': 'big_rock'}
    ```

    **Or make a copy.** Then this entity has a shape that nobody else has. Only do it for a few
    entities, because every copy needs memory:

    ```python
    'rotate_renderer': {'texture': 'asteroid1', 'size': (200, 200), 'copy': True}
    ```

    Did you already load a model yourself? Then use its name with `'model_key': 'big_rock'`. Now the
    size comes from the model, and KivEnt doesn't look at `'size'`.

    [More about this in Drawing.](drawing.md#models-are-shared)

??? warning "I move it, but it jumps back!"
    The physics is the boss. It writes the position and the angle again in every step. For the
    same reason, `'position'` and `'rotate'` in your dictionary don't matter if the message
    for the physics says something else. Move the body:

    ```python
    asteroid.cymunk_physics.body.position = (100, 100)
    ```

??? warning "Forget the number of a removed entity"
    The numbers of old entities are used again. If you remove number 3 twice, nothing happens the
    second time. But if a new entity got number 3 in between, you remove the new one! So remember
    that the old one is gone. The [gem forest](../tutorial/objects/sprite.md) shows how.

??? warning "Don't keep parts of a removed entity"
    ```python
    place = asteroid.position
    self.gameworld.remove_entity(asteroid_id)
    ```

    `place` doesn't know about it. When a new entity gets the same slot, `place` is the position
    of the *new* one. Forget `place` too: `place = None`.

??? warning "hasattr doesn't work"
    `hasattr(asteroid, 'health')` doesn't say `False`. It raises `NoComponentActiveError`. Do it
    like this:

    ```python
    if 'health' in asteroid.load_order:
        ...
    ```

??? warning "An error leaves half an entity"
    If the third message is wrong, the first two components are already made. For a mistake
    that you fix right away, that doesn't matter. But don't hide errors of `init_entity` with
    `try` and `except`.

## A shorter way to write it

You rarely want to see this dictionary again. So write a small function for each kind of thing,
like `create_asteroid`. Or go one step further, and make a **class** that does it for you. The
[gem forest](../tutorial/objects/index.md) is a whole game with only one `init_entity` in it.

**Next:** [Which systems are there?](game_systems.md) Or right away:
[make your own system](own_system.md), and choose what its message looks like!
