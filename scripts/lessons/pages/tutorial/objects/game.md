---
title: "The gem forest, part 4: the game"
description: Put all the objects together with one game system.
---

# 4. The game

**One helper wakes up all our objects.**

Look at the class `Team`. It's a [system of our own](../../guides/own_system.md), but it has no components. It has
only one job: in every frame, it tells the hero and the ghosts to do something.

Why is that better than a clock for every ghost? When the game is over, we pause **one** system, and
everybody stops.

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code: `main.py`

{{ explain examples/19_gem_forest/main.py gem_forest_main }}

## The code: `yourappname.kv`

{{ explain examples/19_gem_forest/yourappname.kv gem_forest_kv }}


## Now play with it!

**Fly like a bird.** In {{ where examples/19_gem_forest/yourappname.kv 600 }}, change `600` to `1400`. Now you see nearly the whole forest.

!!! success "You made a game with classes!"
    It runs well. But why? [Let's measure it.](fast.md)
