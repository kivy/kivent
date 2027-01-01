---
title: Trails
description: A soft band behind a ship, a bullet or a sword. It gets thin and fades.
---

# Trails

![A ship with a blue trail, two glowing shots and the swing of a sword](../images/guides/trails.gif){ .game }

Fast things look faster with a trail. It's a soft band behind your ship, your bullet or your sword. It gets thin, and
then it's gone.

## Give something a trail

**1.** Put a `TrailSystem` into your `GameWorld`. Put it **above** the renderer, and the trail is behind your ship:

```yaml
TrailSystem:
    gameworld: gameworld
    zones: ['general']
Renderer:
    ...
```

**2.** Add `'trail'` to the names in `init_gameworld`. Put it **after** everything that moves your ship, such as
`'cymunk_physics'`. Also add it to `systems_added` and `systems_unpaused` of your [state](states.md).

**3.** Give the ship a trail. This goes into the [dictionary](init_entity.md) for `init_entity`, and `'trail'` into the
list after it:

```python
'trail': {'color': (60, 150, 255, 255), 'width': 26, 'seconds': .7}
```

That's all. Move the ship, and the trail follows.

| Word | What it says | If you leave it out |
|---|---|---|
| `color` | Red, green, blue and alpha, from 0 to 255. | white |
| `width` | How wide it is where it begins. | `10` |
| `seconds` | After this time, it's gone. So a fast ship has a longer trail. | `.3` |
| `offset` | Where it begins, seen from the middle of the ship. `(-16, 0)` is 16 to the left. | `(0, 0)` |
| `blade` | Two places instead of one. See below. | |

If your ship has a `rotate`, the `offset` turns with it. So the trail always comes out of the engine.

## A sword

A sword is long, so its trail is as wide as the blade. Say where the handle is, and where the tip is:

```python
'trail': {'blade': ((40, 0), (118, 0)), 'seconds': .16}
```

Now turn the sword, and you see the swing: `sword.rotate.r += 10 * dt`

Both places are seen from the middle of the sword. Look at its picture when it isn't turned: this blade begins 40 to the
right of the middle, and ends 118 to the right.

## Glow

Lasers and magic should shine. With `glow`, a trail makes everything behind it brighter:

```yaml
TrailSystem:
    glow: True
```

Do you want both, normal trails and glowing ones? Make two systems. Give the second one its own name, and write this name
in both lines:

```yaml
TrailSystem:
    system_id: 'glowing'
    system_names: ['glowing', 'position']
    glow: True
    gameworld: gameworld
    zones: ['general']
```

## Change it while you play

```python
ship.trail.width = 40
ship.trail.color = 255, 120, 30, 255
```

Here, `ship` is the entity: `self.gameworld.entities[ship_id]`

!!! tip "Good to know"
    - **The ship is gone?** Its trail stays until it has faded. So a bullet can hit something, and it still looks right.
    - **You put the hero somewhere else?** Then there is a line from the old place to the new one. Forget the old
      places: `hero.trail.clear()`
    - **A new level?** Forget all trails: `self.ids.trail.clear()`. For this, your `TrailSystem` needs `id: trail`.
    - **It stands still?** Then it has no trail.
