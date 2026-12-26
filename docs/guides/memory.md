---
title: Memory and zones
description: Which numbers to write in size_of_gameworld and zones, and what they mean.
---

# Memory and zones

KivEnt takes all its memory **one time**, when the game starts. After that, it never has to ask the
computer for more. That makes it fast. But you have to say how much you need.

```yaml
GameWorld:
    size_of_gameworld: 100 * 1024
    zones: {'general': 1000, 'particles': 5000}
```

## Which numbers do I write?

**`size_of_gameworld`** is in KiB. `100 * 1024` is 100 MiB, and that's a good start. When the game
starts, KivEnt tells you what it really needs:

```
[INFO   ] [KivEnt      ] We will need 44381 KiB for game, we have 102400 KiB
```

| What happens | What to do |
|---|---|
| `GameWorldOutOfSpaceError` | Make `size_of_gameworld` bigger. |
| It needs very much | Look at your renderers. [Most memory is for their batches.](drawing.md#how-it-works-inside) |
| `MemoryError` when you make an entity | The zone is full. Write a bigger number in `zones`. |

**`zones`** says how many entities can be there at the same time.

## What is a zone?

Think of parking places: 1000 for cars, and 5000 for bikes. When the bikes are full, there is still
a place for a car.

```python
self.gameworld.init_entity(components, order)                    # zone 'general'
self.gameworld.init_entity(components, order, zone='particles')
```

Why more than one?

- **Safe:** a big explosion can't take the last place away from your hero.
- **Small:** a system only has memory for its own zones. If only bullets have a `lifespan`, then
  write `zones: ['bullets']` there.

!!! warning "Every system must know the zone"
    If you make an entity in the zone `bullets`, then **every** system in its list must have `bullets` in
    its `zones`. Otherwise: `ValueError: ... is not in list`.

    Only your own systems in Python don't need zones.

KivEnt always reserves whole blocks. So there is often a bit more space than you asked for. Don't
count on it.

## More numbers

| Name | What it is | When to change it |
|---|---|---|
| `system_count` | How many systems with components? It starts as 8. | You see `TooManySystemsError`. |
| `size_of_entity_block` | How big is one block for entities, in KiB? | Nearly never. |
| `size_of_component_block` | The same for the components of one system. | Nearly never. |

## How it looks inside

From big to small:

| Class | What it is |
|---|---|
| `Buffer` | One big piece of memory, for everything |
| `MemoryZone` | The part of one system. It has one pool for each zone. |
| `MemoryPool` | Some blocks, and a list of the free slots |
| `MemoryBlock` | Some slots next to each other |
| slot | One component. For a position, that is 12 bytes: `entity_id`, `x` and `y`. |

When you write `entity.position.x`, a small Python object reads these bytes for you. That takes a
moment. A system in [Cython](../tutorial/cython.md) reads them without Python, one after the other.
That's how KivEnt moves thousands of things.

All classes: [Inside the memory](../reference/memory.md).
