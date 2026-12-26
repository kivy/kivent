---
title: "The haunted forest, step 1: the forest"
description: Build a dark forest from three long pictures.
---

# 1. The forest

**First, we need a scary place.**

![A dark forest with purple light behind the trees](../../images/tutorial/forest_1.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_1.py
    ```

2. Look at the forest. Nothing moves yet.

## The idea

The forest is three long pictures, one in front of the other: purple light far away, the trees, and the grass. It's like a puppet show! Two helpers are enough: one knows where the pictures are, and one draws them.

## The code: `step_1.py`

Here is all of it, part by part. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

{{ explain examples/18_haunted_forest/step_1.py forest }}

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Take the trees away.** In {{ where examples/18_haunted_forest/step_1.py ('middle', 704, 240),  }}, delete `('middle', 704, 240), `. Now you can see the purple light behind them.

!!! success "You made a forest!"
    It is a bit quiet. [Let's make it move.](move.md)
