---
title: Turn the world
description: Turn the camera with the mouse wheel.
---

# 15. Turn the world

**Round and round we go!**

![The whole view turns around](../images/tutorial/spinning.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/15_camera_rotate
    python main.py
    ```

2. Press **Draw Some Stuff**. Then turn the wheel of your mouse.

## The idea

The camera from [lesson 6](looking.md) can turn too. When you turn the mouse wheel, we turn the camera a tiny bit.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/15_camera_rotate/main.py lesson_15 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/15_camera_rotate/yourappname.kv lesson_15 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Get dizzy.** In {{ where examples/15_camera_rotate/main.py radians(3) }}, change both `radians(3)` to `radians(15)`.

!!! success "Are you dizzy?"
    The asteroids don't know that you turned. Only the camera did!
