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
