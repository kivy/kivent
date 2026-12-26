---
title: "The gem forest, part 3: the forest"
description: Fill a forest with trees and gems, and find out quickly what is on a square.
---

# 3. The forest

**How do you find a tree without looking for it?**

We cut the ground into squares, like a chess board. Each square is 48 big.

| Where we remember it | What it is |
|---|---|
| `full` | The squares with a tree or a stone. You can't walk there. |
| `used` | The squares with any picture. We don't put another one there. |
| `gems` | Which gem is on which square? |

"Is there a tree at 500, 300?" That's square 10, 6. Is `(10, 6)` in `full`? Done! We don't ask any tree. So it
doesn't matter if there are 10 trees or 10,000.

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code

{{ explain examples/19_gem_forest/forest.py gem_forest_level }}


## Now play with it!

**A hundred gems.** In {{ where examples/19_gem_forest/forest.py gems=20 }}, change `gems=20` to `gems=100`.

**Don't add too many trees.** With `trees=150`, there may be no free square left. Then `free_square` looks and looks,
and the game never starts.

!!! success "It grows!"
    Now we need somebody who tells everybody what to do. [This is the game.](game.md)
