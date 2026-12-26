---
title: "Grab it!"
description: Pull and throw things with your finger or the mouse.
---

# 5. Grab it!

**Pick up an asteroid and throw it.**

![Asteroids get pulled around by a finger](../images/tutorial/grabbing.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/5_interacting_with_physics
    python main.py
    ```

2. Press **Draw Some Stuff**. Now hold an asteroid, and pull!

## The idea

This is the game from the last lesson, with **one** more helper. When you touch something, it makes a ball under your finger that you can't see. The ball holds on to what you touch.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/5_interacting_with_physics/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/5_interacting_with_physics/yourappname.kv }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Get a giant finger.** In {{ where examples/5_interacting_with_physics/yourappname.kv touch_radius: 30 }}, change `touch_radius: 30` to `touch_radius: 120`. Now it's easy to catch
one!

!!! success "You can touch your game!"
    It works with a mouse, and with a finger on a phone.
