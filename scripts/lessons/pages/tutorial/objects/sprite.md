---
title: "The gem forest, part 1: the sprite"
description: Wrap a KivEnt entity in a Python class, with one init_entity for the whole game.
---

# 1. The sprite

**One class that knows about boxes, so nobody else has to.**

A sprite is one thing that you can see. The class does two jobs:

- It **hides** the hard part: the dictionary, the order and the number of the entity.
- It **remembers** what it needs again and again, so it doesn't have to ask KivEnt each time.

Do you want to know more about the dictionary? [Here it is explained.](../../guides/init_entity.md)

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code

{{ explain examples/19_gem_forest/sprite.py gem_forest_sprite }}


## Now play with it!

**Everything is a stone!** In {{ where examples/19_gem_forest/sprite.py 'model_key': picture }}, change `'model_key': picture` to `'model_key': 'stone'`. The
model also knows which piece of the big picture file to show. So now all trees look like stones! Only the
hero, the ghosts and the gems look right, because their animation brings its own models.

!!! success "You have a sprite!"
    Now it learns to walk. [Here come the hero and the ghosts.](people.md)
