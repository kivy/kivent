---
title: Stars that fade
description: Change colors a little in every frame, and let stars come and go.
---

# 7. Stars that fade

**Slowly they come, and slowly they go.**

![Stars get brighter and darker](../images/tutorial/fading.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/7_star_fade
    python main.py
    ```

2. Wait a little. It takes about ten seconds before the stars are bright.

## The idea

Every star has a little clock. Our own helper looks at the clock, and makes the star a bit brighter, or a bit darker. When the time is over, it takes the star away and makes a new one.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/7_star_fade/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/7_star_fade/yourappname.kv }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Hurry up!** In {{ where examples/7_star_fade/main.py randrange(10, 15) }}, change both `randrange(10, 15)` to `randrange(1, 3)`.

!!! success "Now you see it, now you don't!"
    Fading is nice for ghosts, smoke and magic.
