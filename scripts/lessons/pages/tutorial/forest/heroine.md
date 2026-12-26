---
title: "The haunted forest, step 3: the heroine"
description: Add a heroine who runs and jumps.
---

# 3. The heroine

**Run, run, run... and jump!**

![The heroine runs and jumps through the forest](../../images/tutorial/forest_3.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_3.py
    ```

2. Tap the window, or press ++space++. She jumps!

## The idea

She has a set of pictures for running, and one for jumping. We play them like a cartoon. For the jump, we give her one big push up. Then our own helper pulls her down again.

## The code: `step_3.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

{{ changes examples/18_haunted_forest/step_3.py }}

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Jump like a frog.** In {{ where examples/18_haunted_forest/step_3.py entity.heroine.up = 950 }}, change `entity.heroine.up = 950` to `entity.heroine.up = 1100`.

!!! success "She can jump!"
    Good, because now it gets scary. [Here come the monsters!](monsters.md)
