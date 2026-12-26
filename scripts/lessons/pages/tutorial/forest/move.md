---
title: "The haunted forest, step 2: make it move"
description: Let the forest slide by, with near things fast and far things slow.
---

# 2. Make it move

**The secret: she never moves. The forest does!**

![The forest slides by; the grass is faster than the trees](../../images/tutorial/forest_2.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_2.py
    ```

2. Watch the forest slide by.

## The idea

Sit in a car, and look out of the window. The trees fly by, but the moon stays with you. We do the same: the grass goes fast, the trees go slower, and the purple light goes very slowly. When a picture is gone on the left, we put it back on the right. So the forest never ends.

## The code: `step_2.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

{{ changes examples/18_haunted_forest/step_2.py }}

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Run like the wind.** In {{ where examples/18_haunted_forest/step_2.py ('ground', 768, 0, 260) }}, change `('ground', 768, 0, 260)` to `('ground', 768, 0, 600)`.

!!! success "It moves!"
    Now somebody has to run. [Here she comes.](heroine.md)
