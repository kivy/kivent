---
title: Two pictures, one star
description: Swap the picture of an entity while the game runs.
---

# 8. Two pictures, one star

**Swap the picture. Swap it back. It moves!**

![White stars that switch between two shapes](../images/tutorial/blinking.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/8_simple_animation
    python main.py
    ```

2. Look closely. Every second, the stars change.

## The idea

A cartoon is only pictures, one after the other. We have two pictures, and our own helper swaps them every second.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/8_simple_animation/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/8_simple_animation/yourappname.kv }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Go faster.** In {{ where examples/8_simple_animation/yourappname.kv update_time: 1.0 }}, change `update_time: 1.0` to `update_time: .3`.

!!! success "You made a cartoon!"
    In the next lesson, KivEnt swaps the pictures for you.
