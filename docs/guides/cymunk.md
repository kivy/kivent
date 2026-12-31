---
title: Bumping with Cymunk
description: How KivEnt, Cymunk and Chipmunk2D work together, with shapes, pushes and collisions.
---

# Bumping with Cymunk

KivEnt itself doesn't know what a bump is. It asks somebody who does.

| Name | What it is |
|---|---|
| **Chipmunk2D** | A physics engine, written in C. Many games use it. |
| **[Cymunk](https://github.com/kivy/cymunk)** | Lets Python and Cython talk to Chipmunk2D. It doesn't need KivEnt: you can use it with plain Kivy too. |
| **`kivent_cymunk`** | Connects Cymunk with your entities. This is what you use in KivEnt. |

Cymunk has its own documentation. This page is about how the two fit together.

## The words of Cymunk

| Word | What it is |
|---|---|
| **Space** | The world of the physics. Everything in it can bump. |
| **Body** | One thing: where it is, how fast, how heavy. You can't see it. |
| **Shape** | What it bumps *with*: a circle, a box, a polygon or a line. A body can have many. |
| **Joint** | Holds two bodies together. |
| **Arbiter** | Tells you about one bump: who, and where. |

`CymunkPhysics` has one space. Every entity with a `'cymunk_physics'` component gets a body and its
shapes in there.

## What happens in every step

1. `CymunkPhysics` tells the space: "a bit of time is over".
2. Chipmunk moves all bodies, and lets them bump.
3. `CymunkPhysics` **copies** the place and the angle of each body into the `position` and `rotate`
   components of the entity.
4. The renderer reads `position` and `rotate`, as always.

So the data goes only one way: **from the body to the entity**. That's why this doesn't work:

```python
entity.position.x = 100                          # the next step writes over it
entity.cymunk_physics.body.position = (100, 50)  # this works
```

## The dictionary

The page about [`init_entity`](init_entity.md#a-real-one-piece-by-piece) explains it line by line, for
a circle. For the other shapes, only `shape_type` and `shape_info` are different:

=== "Circle"
    ```python
    'shape_type': 'circle',
    'shape_info': {'inner_radius': 0, 'outer_radius': 22, 'mass': 50, 'offset': (0, 0)}
    ```
=== "Box"
    ```python
    'shape_type': 'box',
    'shape_info': {'width': 60, 'height': 40, 'mass': 50}
    ```
=== "Polygon"
    ```python
    'shape_type': 'poly',
    'shape_info': {'vertices': [(-20, -20), (0, 30), (20, -20)],
                   'offset': (0, 0), 'mass': 50}
    ```
=== "Line"
    ```python
    'shape_type': 'segment',
    'shape_info': {'a': (0, 0), 'b': (400, 0), 'radius': 5, 'mass': 0}
    ```

**A wall that never moves** has `'mass': 0` for the body and for the shape.

## Push it

```python
body = self.gameworld.entities[ship].cymunk_physics.body
body.velocity = (200, 0)               # go this fast
body.apply_impulse((500, 0), (0, 0))   # one kick
body.angular_velocity = 2              # spin
```

And for the whole world, in the kv file:

```yaml
CymunkPhysics:
    id: physics
    gameworld: gameworld
    zones: ['general']
    gravity: 0, -900
    damping: .8
```

`gravity` pulls everything down. With `damping` 1 things fly forever, and with .8 they get slower.

## Do something on a bump

First give each kind of thing a number. Then say which function to call:

```python
physics = self.gameworld.system_manager['cymunk_physics']
SHIP = physics.register_collision_type('ship')
ROCK = physics.register_collision_type('rock')
physics.add_collision_handler(SHIP, ROCK, begin_func=self.crash)
```

`SHIP` and `ROCK` go in `'collision_type'` in the dictionary. And this is the function:

```python
def crash(self, space, arbiter):
    ship_id = arbiter.shapes[0].body.data
    rock_id = arbiter.shapes[1].body.data
    self.gameworld.entities_to_remove.append(rock_id)
    return True
```

- `body.data` is the number of the entity.
- Return `True` for "yes, bump", or `False` for "fly right through". That's how you make coins and
  ghosts.
- Don't call `remove_entity` here, because the space is still busy. Put the number in
  `entities_to_remove`, and only one time.

| Function | When is it called? |
|---|---|
| `begin_func` | They start to touch. |
| `pre_solve_func` | In every step while they touch, before Chipmunk pushes them apart. |
| `post_solve_func` | The same, but after it. |
| `separate_func` | They let go. |

## Look for things

```python
physics.query_bb([x1, y1, x2, y2])         # who is in this box? A list of entity numbers
physics.query_segment((x1, y1), (x2, y2))  # what does this line hit? A list, too
```

This is fast even with thousands of bodies. It's much better than asking each entity yourself.

## Grab, steer and follow

| System | What it does |
|---|---|
| [CymunkTouchSystem](../reference/cymunk.md#CymunkTouchSystem) | You can pull things with your finger. [Lesson 5](../tutorial/grabbing.md) |
| [SteeringSystem](../reference/cymunk.md#SteeringSystem) | Things drive to a place by themselves. |
| [SteeringAISystem](../reference/cymunk.md#SteeringAISystem) | Things follow another entity, and steer around what is in their way. |

**Walls stay where they are.** You can't drag or steer something with a mass of 0. If your finger touches a
wall and a ball, you get the ball.

`SteeringAISystem` needs to know the physics system. In the kv file, write it with `__self__`:

```yaml
SteeringAISystem:
    gameworld: gameworld
    zones: ['general']
    physics_system: physics.__self__
```

!!! tip "Nobody to follow?"
    Then leave out `'target'` in the dictionary. You can choose somebody later:
    `entity.steering_ai.target_id = hero_id`. Write `None` to stop following. When you remove the
    entity that somebody follows, the follower forgets it by itself, and drives to the last place
    that it was going to.

!!! tip "How early do they turn?"
    `'query_radius'` says how far they look, from their middle. With 150, a ship sees a wall when it is 150 away. It has
    to be bigger than the ship itself. They only see what is near. So they don't find their way out of a maze or a dead
    end.

## Do you need physics at all?

Physics is great for things that fly, fall and roll. But a hero who walks between trees doesn't need
it. A [set of full squares](../tutorial/objects/forest.md) is simpler, and very fast.
