---
title: Sparkles
description: Make smoke, fire and magic with particles.
---

# 10. Sparkles

**A thousand sparkles from one box.**

![A cloud of small gray sparkles](../images/tutorial/sparkles.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/10_particles_demo
    python main.py
    ```

2. Look at the cloud of sparkles.

## The idea

Smoke, fire and magic are many little pictures. They are called **particles**. You don't make them one by one. You make an **emitter**, and it throws them out.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/10_particles_demo/main.py lesson_10 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/10_particles_demo/yourappname.kv lesson_10 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make fire colors.** Go to line 24 of `main.py`, and add a new line under it. The sparkles start orange, and turn into
nothing:

```text
            'start_color': (255, 120, 0, 255), 'end_color': (255, 0, 0, 0),
```

!!! success "Magic!"
    One emitter, a thousand sparkles.
