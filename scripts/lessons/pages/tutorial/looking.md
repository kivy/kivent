---
title: Look around
description: Move a camera through a world that is bigger than the window.
---

# 6. Look around

**The world is bigger than your window.**

![The view moves over a field of asteroids](../images/tutorial/looking.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/6_controlling_the_viewing_area
    python main.py
    ```

2. Press **Draw Some Stuff**. Then hold an *empty* place, and pull. The whole world moves!

## The idea

Think of a camera. The world is big, and the camera sees one part of it. You move the camera, not the world.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/6_controlling_the_viewing_area/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/6_controlling_the_viewing_area/yourappname.kv }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Look from close by.** Go to line 40 of `yourappname.kv`, and add a new line under it:

```text hl_lines="3"
        GameView:
            system_id: 'camera1'
            camera_scale: .5
```

Less than 1 is closer. More than 1 is further away.

!!! success "You are the camera now!"
    Big worlds, here we come.
