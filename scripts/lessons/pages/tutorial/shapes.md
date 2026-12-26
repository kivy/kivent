---
title: Draw shapes
description: Draw triangles, boxes and circles without any picture.
---

# 12. Draw shapes

**No pictures. Only corners and colors!**

![Circles, rectangles and triangles appear on a white page](../images/tutorial/shapes.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/12_drawing_shapes
    python main.py
    ```

2. Press a shape on the left. Then tap the white part.

## The idea

Every shape is made of triangles, because that is all a graphics card can draw. A triangle is three corners. For each corner we say where it is, and which color it has. The colors mix in the middle, all by themselves.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/12_drawing_shapes/main.py lesson_12 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/12_drawing_shapes/yourappname.kv lesson_12 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make a giant triangle.** In {{ where examples/12_drawing_shapes/main.py get_triangle_data(150.) }}, change `get_triangle_data(150.)` to `get_triangle_data(300.)`.

!!! success "You are an artist!"
    Every shape in every game is made of triangles.
