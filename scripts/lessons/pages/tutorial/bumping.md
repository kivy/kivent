---
title: "Bump!"
description: Give things a shape and a weight, and the physics lets them bump.
---

# 4. Bump!

**A hundred asteroids, and they all bump.**

![Gray asteroids fly around and bounce off each other](../images/tutorial/bumping.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/4_adding_physics_objects
    python main.py
    ```

2. Press **Draw Some Stuff**. Press it again!

## The idea

You don't have to work out how things bump. You only tell the bump helper three things: what shape it is, how heavy it is, and how fast it goes.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/4_adding_physics_objects/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/4_adding_physics_objects/yourappname.kv }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make them all fly up.** In {{ where examples/4_adding_physics_objects/main.py x_vel = randint(-500, 500) }}, change `x_vel = randint(-500, 500)` to `x_vel = 0`. In {{ where examples/4_adding_physics_objects/main.py y_vel = randint(-500, 500) }}, change `y_vel = randint(-500, 500)` to `y_vel = 200`.
Then press the button.

!!! success "Bump, bump, bump!"
    You say what a thing is like. The helper does the hard sums.
