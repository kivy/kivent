---
title: Finding the way
description: Ghosts, zombies or soldiers that find their way around walls to your hero. Path finding for one or a thousand.
---

# Finding the way

A ghost wants to go to your hero, but there's a wall between them. How does it know the way around?

![A girl runs through a garden of hedges, and many ghosts find their way to her. Then small arrows on the floor show how they do it](../images/tutorial/garden.gif){ .game }

You can play with these ghosts in [The garden of the ghosts](../tutorial/garden.md). This page explains every word that
a path finder knows.

## What you need

```bash
python -m pip install kivent-paths
```

Until KivEnt 3 is on PyPI, add the address of the [test builds](../install.md). Is it not there yet?
Then [build it yourself](../install.md#build-it-yourself).

## The idea

The floor is cut into squares. Every square gets a **sign**: "to the hero, go this way". Everybody reads the sign below
their feet, and takes a step.

The signs are written **once for everybody**. That's why a thousand ghosts are no problem. They are only written again
when the hero comes to another square, or when a wall comes or goes.

## Make a path finder

Write this at the top of your `main.py`:

```python
import kivent_paths
```

Loading it is enough: now the kv file knows `PathSystem`. Put one into your `GameWorld`:

```yaml
PathSystem:
    id: path
    system_id: 'path'
    gameworld: gameworld
    zones: ['general']
    square: 48
    map_size: 1440, 960
```

| Line | What it says |
|---|---|
| `id: path` | A name, so you can find it from Python. |
| `system_id: 'path'` | Its name in the game. |
| `gameworld: gameworld` | The world it belongs to. |
| `zones: ['general']` | Where its [memory](memory.md) is. Use the zone of your things. |
| `square: 48` | How big a square of the floor is. |
| `map_size: 1440, 960` | How big the floor is. It starts at `0, 0`, and nobody gets out of it. |

Add `'path'` to the names in `init_gameworld`, after `'position'`.

!!! tip "How big should a square be?"
    As big as your walls. If a wall is 48 wide, take 48. Everybody has to fit through a gap of one square, so nobody can
    be bigger than that.

## Say where the walls are

A picture of a wall stops nobody. You have to **tell** the path finder:

```python
path = self.ids.path
path.set_wall(100, 200)                 # The square at this place is a wall
path.set_wall(100, 200, False)          # Now it's free again
path.set_walls(300, 200, 200, 40)       # A long wall. 300, 200 is its middle
```

You can do this while the game runs. When a door opens, or a tree falls, everybody finds the new way.

**You have a [map from Tiled](maps.md)?** Then one line is enough. It makes the floor as big as the map, and puts a wall
on every tile of layer 1:

```python
path.walls_from_map(tile_map, [1])
```

The lowest layer is 0. This works with maps whose tiles are squares in straight rows.

## Let them walk

Give your things a `path`:

```python
'path': {'speed': 80, 'radius': 14, 'foot': -20}
```

| Word | What it says | If you leave it out |
|---|---|---|
| `speed` | How far it goes in a second. | You need this one. |
| `radius` | How much space it needs, from its middle to its side. | About a third of a square |
| `foot` | How far its feet are away from the middle of its picture. Below is minus. | `0` |
| `grip` | How quickly it gets to its speed. 9 is quick, and 3 slides like on ice. | `9` |
| `on` | `False`: it waits. | `True` |

They keep their distance from each other, so they don't all stand on one spot.

## Say where to go

**Follow someone.** They always run after your hero:

```python
path.target = hero.entity_id
path.target_foot = -44      # To the feet, and not to the belly
```

When you remove the hero, they go to the place where the hero was.

**Go to a place.** This is good for a hero who walks to your click:

```python
path.goal = 700, 300
```

**Two goals?** Then you need two path finders. In the garden, the girl has one, and the ghosts have another one. Give the
second one its own `system_id`, and write it into `system_names` too:

```yaml
PathSystem:
    id: ghost_path
    system_id: 'ghost_path'
    system_names: ['ghost_path', 'position']
```

Each one has its own walls, so tell both.

## Are they there?

| Ask | What it tells you |
|---|---|
| `path.arrived` | How many are at the goal. |
| `ghost.path.arrived` | Is this one there? |
| `ghost.path.lost` | Is there **no way** for this one? Then it waits. |
| `ghost.path.velocity` | How fast it goes to the right, and how fast up. Good for choosing its picture. |
| `path.sign_at(x, y)` | What the sign at this place says. `None` means there is no way. |
| `path.is_wall(x, y)` | Can nobody be here? |

`path.near = 60` lets them stop 60 before the goal. This is good for archers.

## Path finder or `SteeringAISystem`?

| | `PathSystem` | [SteeringAISystem](cymunk.md) |
|---|---|---|
| **Knows the way around walls** | Yes | No |
| **Needs physics** | No | Yes |
| **Good for** | Ghosts, zombies, soldiers | Space ships in open space |

## Zombies that you can knock away

Do your zombies have [physics](cymunk.md), so that a bullet or a bang can knock them away? Then the path finder must not
move them by itself, or both would pull at them. One line tells it to share:

```yaml
PathSystem:
    id: path
    gameworld: gameworld
    zones: ['general']
    square: 48
    map_size: 1440, 960
    physics_system: 'cymunk_physics'
```

Now Cymunk moves them, and the path finder only says how fast and which way. Everybody in this path finder needs
`cymunk_physics` then.

Knock one away like this:

```python
zombie.cymunk_physics.body.activate()
zombie.cymunk_physics.body.velocity = 800, 0
```

It flies away first. Then it finds its feet again, and comes back. `grip` says how quickly: with 9 it stops soon, and
with 3 it flies about three times as far.

!!! warning "The walls need a body too"
    `set_wall` only tells them which way to **walk**. A zombie that flies doesn't look at signs. So make a
    [box with a mass of 0](cymunk.md) for each wall, or it flies right through.

!!! tip "They get stuck at corners?"
    Give the zombies and the walls a `friction` of 0, so they slide along.

## Is it fast?

Yes. This is how long one step takes on a Mac with an M chip, in milliseconds. A game with 60 pictures in a second has 16
of them for everything.

| What | Milliseconds |
|---|---|
| 100 walkers | 0.03 |
| 1000 walkers | 0.7 |
| 5000 walkers, all in one small garden | 18 |
| 1000 walkers with physics, and the physics itself | 2 |
| Writing all signs, 30 x 20 squares | 0.05 |
| Writing all signs, 200 x 200 squares | 4.2 |

It gets slow when very many stand close together, because then everybody has to push everybody. And on a very big map, take
bigger squares: there are fewer signs to write.

## What next?

- Play [The garden of the ghosts](../tutorial/garden.md), and look at the signs.
- Look up every word: [PathSystem](../reference/paths.md).
