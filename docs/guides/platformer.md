---
title: Running and jumping
description: A hero for your platform game. Run, jump, walk up slopes and stand on planks, without physics.
---

# Running and jumping

Your hero should run over hills, jump over holes and climb on planks. That sounds easy, but it's hard to do well. Here
it's ready for you.

![A girl runs over a hill, jumps over a hole, climbs planks, and takes blue gems](../images/tutorial/jumping.gif){ .game }

You can play this level in [The jumping hero](../tutorial/jumping.md). This page explains every word that a hero knows.

## What you need

```bash
python -m pip install kivent-platformer
```

Until KivEnt 3 is on PyPI, add the address of the [test builds](../install.md). Is it not there yet?
Then [build it yourself](../install.md#build-it-yourself).

## Make a hero system

Write this at the top of your `main.py`:

```python
import kivent_platformer
```

Loading it is enough: now the kv file knows `HeroSystem`. Put one into your `GameWorld`:

```yaml
HeroSystem:
    id: hero
    gameworld: gameworld
    zones: ['general']
    square: 48
    map_size: 5904, 672
```

| Line | What it says |
|---|---|
| `id: hero` | A name, so you can find it from Python. |
| `gameworld: gameworld` | The world it belongs to. |
| `zones: ['general']` | Where its [memory](memory.md) is. Use the zone of your things. |
| `square: 48` | How big a square of the level is. |
| `map_size: 5904, 672` | How big the level is. It starts at `0, 0`. |

Add `'hero'` to the names in `init_gameworld`, after `'position'`.

The left and the right side of the level are walls. But below there's nothing: the hero can fall out. Look at
`hero.position.y` to find out.

## Say where the ground is

A picture of the ground holds nobody. You have to **tell** the hero system:

```python
level = self.ids.hero
level.set_square(100, 20)               # The square at this place is a wall
level.set_square(148, 20, 'up')         # A slope that goes up to the right
level.set_square(196, 20, 'down')       # A slope that goes down to the right
level.set_square(300, 200, 'plank')     # A plank
level.set_square(100, 20, None)         # Now it's empty
```

| Kind | What it is |
|---|---|
| `'wall'` | Full of stone or earth. The ground is made of these too. |
| `'up'`, `'down'` | Half of a square, cut from corner to corner. Put a wall below it. |
| `'plank'` | You can jump through it from below, and stand on it. |

You can do this while the game runs, for example when a bridge breaks.

**You have a [map from Tiled](maps.md)?** Then one line is enough. This makes a wall of every tile on layer 1, and a
plank of every tile on layer 2:

```python
level.walls_from_map(tile_map, [1], planks=[2])
```

The lowest layer is 0. This works with maps whose tiles are squares in straight rows. Set your slopes after it.

## Make the hero

```python
'hero': {'width': 26, 'height': 66, 'foot': -55}
```

| Word | What it says | If you leave it out |
|---|---|---|
| `width`, `height` | How big the **body** is. Pictures often have a lot of air around them, so don't count that. | You need these. |
| `foot` | How far the feet are away from the middle of the picture. Below is minus. | Half of `height` |
| `speed` | How far the hero runs in a second. | `260` |
| `jump_height` | How high the hero jumps. | `150` |

## Run and jump

Say what the player wants, in every step:

```python
hero = girl.hero
hero.go = 1             # Run to the right. -1 is left, and 0 is stop
hero.jump = True        # The jump button is down
hero.down = False       # With this, a jump goes down through a plank
```

**You don't have to check if the hero can jump.** Only say if the button is down. The hero jumps once for each time you
press it. A short tap is a small jump. If the player holds the button, it's a high one.

**An enemy** can be a hero too. Then your code says where to go, and not the player.

## Choose the picture

| Ask | What it tells you |
|---|---|
| `hero.on_ground` | Does the hero stand? If not, show a jump. |
| `hero.velocity` | How fast to the right, and how fast up. More than 0 is up. |
| `hero.look` | `1` is right, and `-1` is left. |
| `hero.jumps` | How often the hero jumped. When it changes, play a sound. |
| `hero.landed` | How fast the hero hit the ground the last time. Good for some dust. |
| `hero.on_slope`, `hero.on_plank` | What the hero stands on. |

**A trampoline** is one line. It throws the hero up:

```python
hero.velocity = hero.velocity[0], 1000
```

## The small helpers

Good games cheat a bit, to be kind to you. This one does it too:

- You can still jump a **tiny moment after the edge**.
- You can press jump **a bit too early**, before the feet are on the ground.
- If only a **corner** hits the head, the hero slips around it.
- If the hero misses an edge **by a hair**, it gets pulled up.

You don't want this? Write `forgiving: False` into the kv file. Then the game is much harder.

A jump feels too slow, like on the moon? `gravity` is 2100. More makes a jump **shorter**, but not lower.

## No physics

The hero system moves its heroes by itself. So don't give them `cymunk_physics` too: both would pull at them.

| You want | Take |
|---|---|
| A hero who jumps like in a classic game | `HeroSystem` |
| Balls, boxes and cars that bump and roll | [Cymunk](cymunk.md) |
| Many who find their way to a place, seen from above | [PathSystem](paths.md) |

## Is it fast?

Yes. 1000 heroes take about 0.15 milliseconds on a Mac with an M chip. A game with 60 pictures in a second has 16 of them
for everything.

## What next?

- Play [The jumping hero](../tutorial/jumping.md), and draw your own level.
- Look up every word: [HeroSystem](../reference/platformer.md).
