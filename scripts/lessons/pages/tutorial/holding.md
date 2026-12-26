---
title: "Hold on tight!"
description: Join two things together with a pin, a spring and other joints.
---

# 17. Hold on tight!

**Two things, and they never let go.**

![Colored balls fall down, and small balls hang on to them](../images/tutorial/holding.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/17_joints
    python main.py
    ```

2. Press **Draw Some Stuff** a few times.

## The idea

See the small red ball under the green one? They hold hands. That is called a **joint**. There are three kinds of things here, and each press on the button makes the next one.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/17_joints/main.py lesson_17 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/17_joints/yourappname.kv lesson_17 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make a small green ball.** In {{ where examples/17_joints/main.py 100, 'greencircle' }}, change `100, 'greencircle'` to `50, 'greencircle'`.

!!! success "You know all the tricks!"
    Now use them. The [haunted forest](forest/index.md) is waiting...
