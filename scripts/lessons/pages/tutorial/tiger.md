---
title: "Hello, tiger!"
description: Show an SVG drawing that stays sharp when it is big.
---

# 11. Hello, tiger!

**A drawing you can carry around.**

![A tiger drawing gets pulled around the window](../images/tutorial/tiger.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/11_svg_demo
    python main.py
    ```

2. Hold the window and pull. The tiger comes along. :tiger:

## The idea

A photo is made of dots. An **SVG** is made of lines, like a drawing. Make it big, and it stays sharp! We cut the drawing into triangles, and move all of them with your finger.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/11_svg_demo/main.py lesson_11 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/11_svg_demo/yourappname.kv lesson_11 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Change the tiger into a space ship.** In {{ where examples/11_svg_demo/main.py tiger.svg }}, change `tiger.svg` to `ship.svg`.

!!! success "Good tiger!"
    You can draw your own SVG with [Inkscape](https://inkscape.org).
