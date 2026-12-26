---
title: Twinkle, twinkle
description: Play animations with the AnimationSystem of KivEnt.
---

# 9. Twinkle, twinkle

**Red, white and blue. And KivEnt does the work.**

![Small red, white and blue stars that twinkle](../images/tutorial/twinkling.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/9_twinkling_stars
    python main.py
    ```

2. Watch the stars twinkle. :sparkles:

## The idea

In the last lesson, we swapped the pictures ourselves. KivEnt has a helper for that! We only write a list: this picture, then this one, then this one.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/9_twinkling_stars/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/9_twinkling_stars/yourappname.kv }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make them big.** In {{ where examples/9_twinkling_stars/main.py 8., 8. }}, change every `8., 8.` to `30., 30.` Wow!

!!! success "Again, again!"
    Running, jumping, swinging a sword: it all works like this. You will see it in the haunted forest.
