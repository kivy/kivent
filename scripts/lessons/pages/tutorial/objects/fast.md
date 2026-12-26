---
title: "The gem forest, part 5: is it fast?"
description: Measure slow and fast ways to write Python for a KivEnt game.
---

# 5. Is it fast?

**Don't guess. Measure!**

This file starts the real game, and then stops the time of a slow way and a fast way:

```bash
python speed_test.py
```

On a Mac, it said this. The numbers are millionths of a second:

| Question | Slow way | | Fast way | | |
|---|---|---:|---|---:|---|
| Where is she? | `entity.position.x` | 0.49 | `hero.x` | 0.03 | **14 times** faster |
| Is there a tree? | ask 720 squares | 39.84 | ask the `set` | 0.15 | **268 times** faster |
| Is the ghost close? | `Vector` | 1.31 | plain numbers | 0.15 | **9 times** faster |
| What do 13 ghosts do? | all think | 2.34 | wait and sleep | 1.10 | **2 times** faster |

Your numbers will be different, but the fast way will still win.

Is 0.49 much? No! But a game asks thousands of such questions in every frame, 60 times each second. Then the
small numbers get big.

**All the tricks, and why they work:** [Fast Python](../../guides/fast_python.md).

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code

{{ explain examples/19_gem_forest/speed_test.py gem_forest_speed_test }}


## Now play with it!

**Bigger forest, same speed?** In {{ where examples/19_gem_forest/forest.py trees=60 }}, change `trees=60` to `trees=100`, and run the test again. Asking every tree
takes longer now. Asking the `set` doesn't.

!!! success "You finished the gem forest!"
    Now make your own: a new class, a new picture, a new idea. [Here is how everything works inside.](../../guides/index.md)
