---
title: "The gem forest, part 2: the hero and the ghosts"
description: Build a hero and ghosts on top of each other with classes.
---

# 2. The hero and the ghosts

**Write it once, and use it two times.**

The hero walks. The ghosts fly. For the computer, that's the same: "a bit to the left, a bit up". So we
write it one time in `Character`, and build both on it.

Look at `can_be_at`. A character says "yes, I can be everywhere". A ghost doesn't change that, so it flies
through trees. The hero has her **own** `can_be_at`, and that one looks for trees.

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code: `character.py`

{{ explain examples/19_gem_forest/character.py gem_forest_character }}

## The code: `hero.py`

{{ explain examples/19_gem_forest/hero.py gem_forest_hero }}

## The code: `ghost.py`

{{ explain examples/19_gem_forest/ghost.py gem_forest_ghost }}


## Now play with it!

**Fast ghosts!** In {{ where examples/19_gem_forest/ghost.py speed=130 }}, change `speed=130` to `speed=400`. Now they are faster than you. Good luck!

!!! success "They are alive!"
    But they need a place to live. [Let's plant a forest.](forest.md)
