---
title: Drawings that bump
description: Use the shapes of an SVG drawing for the physics, too.
---

# 16. Drawings that bump

**The tiger lesson and the bump lesson, together.**

![Red and green shapes get pushed around](../images/tutorial/bumpy_drawings.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/16_svg_phys_objects
    python main.py
    ```

2. Hold a shape, and push the others with it.

## The idea

This is the tiger lesson and the bump lesson together. We use every shape of the drawing two times: once to **draw** it, and once to **bump** with it.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/16_svg_phys_objects/main.py lesson_16 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/16_svg_phys_objects/yourappname.kv lesson_16 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Give them a push.** In {{ where examples/16_svg_phys_objects/main.py 'velocity': (0, 0) }}, change `'velocity': (0, 0)` to `'velocity': (40, 80)`.

!!! success "Any shape can bump!"
    Draw a rock, a car or a banana. It will bump like one.
