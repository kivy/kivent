---
title: Maps
description: Load a map from Tiled, and find out which tile is where.
---

# Maps

[Tiled](https://www.mapeditor.org) is a free app to draw maps. It saves them as `.tmx` files, and
`kivent_maps` reads them. [Lesson 14](../tutorial/maps.md) shows a whole example.

## Three steps

```python
from kivent_maps import map_utils

# 1. Before init_gameworld: make the systems for 4 layers
renderers, animators = map_utils.load_map_systems(
    4, self.gameworld, renderer_settings, animation_settings, shape_settings)

# 2. After it: read the file
name = map_utils.parse_tmx('assets/maps/orthogonal.tmx', self.gameworld)

# 3. Make the entities
tile_map = self.gameworld.managers['map_manager'].maps[name]
map_utils.init_entities_from_map(tile_map, self.gameworld.init_entity)
```

Look at step 3: it gets **`init_entity`**. For each tile, it packs the
[dictionary](init_entity.md) for you. So a tile is a normal entity, too.

## What comes from where

| In Tiled | In KivEnt |
|---|---|
| a layer | a renderer: `map_layer0`, `map_layer1`, ... |
| shapes that you draw | a renderer: `map_layer0_polygons`, ... |
| tiles that move | an animation system: `map_layer0_animator`, ... |
| a tile | an entity with `position`, `tile_map` and the renderer of its layer |

You get two lists of names. Put all of them in `init_gameworld`, and in your [state](states.md).

## More than one map

Most games have many maps. Load each of them with `parse_tmx`:

```python
for level in ('forest', 'cave'):
    map_utils.parse_tmx(f'assets/maps/{level}.tmx', self.gameworld)
```

- The maps can use the same picture. KivEnt loads it only one time.
- Every map has a tile 1. So the names start with the file: `assets/maps/forest.tmx/tile_1`
- Two maps need two file names. With `forest/map.tmx` and `cave/map.tmx`, `maps['map']` is the one
  you loaded last.

## Which tile is here?

```python
column, row = tile_map.get_tile_index(x, y)      # from a place to a tile
x, y = tile_map.get_tile_position(column, row)   # and back
```

KivEnt knows four kinds of maps: normal squares, isometric, staggered and hexagons. Tiled writes the
kind in the file, so you don't have to say it.

!!! note "Many tiles need much memory"
    A map with 100 × 100 tiles and 3 layers can be 30,000 entities. Make your
    [zone](memory.md) big enough.

    Do you only need the picture of the ground? Then save it from Tiled as one big picture. That's
    just one entity.

All details: [Maps](../reference/maps.md).

## Ground that fits by itself

![Ground with grass on all its edges, and a ring of stone](../images/guides/terrain.png)

You don't need Tiled for this. You say where the ground is, and KivEnt finds the right corners and edges. You draw only
**one picture with five squares** side by side:

![The five squares: alone, in a row, in a tower, a cross, inside](../images/guides/terrain-five.png)

| Square | Where is more ground? |
|---|---|
| 1. alone | nowhere |
| 2. in a row | left and right |
| 3. in a tower | above and below |
| 4. a cross | on all four sides, but not at the corners |
| 5. inside | everywhere around it |

KivEnt cuts them into quarters, and puts all other shapes together from them. Now make a level:

```python
from kivent_core.managers.resource_managers import texture_manager
from kivent_maps.terrain import Terrain

LEVEL = '''
..##....
..##..#.
########
'''.split()

texture_manager.load_image('assets/grass.png')

# After init_gameworld:
self.grass = Terrain(self.gameworld, 'grass', size=48)
self.grass.add_many(
    (column, row) for row, line in enumerate(reversed(LEVEL))
    for column, letter in enumerate(line) if letter == '#')
```

- `load_image` loads the picture. Its name is `grass`, the file name without `.png`.
- `Terrain` is one kind of ground. `size=48` says how big a square is in your world.
- `add_many` gets the `(column, row)` of every square. Row 0 is at the bottom, but the first line of `LEVEL` is at the
  top. That's why we need `reversed`.

Your world needs the `position` system and a renderer with the name `renderer`. Is yours called differently? Say it:
`Terrain(..., renderer='ground')`

**Dig a hole** while the game runs. The ground around it gets new edges at once:

```python
column, row = self.grass.find(x, y)     # from a place to a square
self.grass.remove(column, row)          # dig
self.grass.add(column, row)             # build
if (column, row) in self.grass:         # is there ground?
    ...
```

!!! tip "Good to know"
    - **Two kinds of ground?** Make two `Terrain`. They don't see each other, so each of them has its own edges.
    - **A slope that you draw yourself?** Say where it is, and the ground next to it has no edge there:
      `self.grass.count_as_ground([(5, 1)])`. This also helps at the end of your level.
    - **Pixel art?** Load it with `load_image('assets/grass.png', mag_filter='nearest')`, and it stays sharp.
    - **It's only a picture.** It doesn't stop your hero. Use `in` to find out if she stands on ground.
