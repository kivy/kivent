---
title: Start from nothing
description: "Two empty games to copy: one with only Kivy, and one with KivEnt."
---

# Start from nothing

**Two empty examples. You see a black window, and that's right!**

Copy one of them when you start your own game.

## An empty Kivy app

```bash
cd examples/0_empty_kivy_app
python main.py
```

This is the smallest app there is. It has two files.

{{ explain examples/0_empty_kivy_app/main.py empty_kivy }}

{{ explain examples/0_empty_kivy_app/yourappname.kv empty_kivy }}

## An empty KivEnt game

```bash
cd examples/1_empty_kivent_app
python main.py
```

This one already has a game world. There is nothing in it, so you still see a black window.

{{ explain examples/1_empty_kivent_app/main.py }}

{{ explain examples/1_empty_kivent_app/yourappname.kv }}

!!! success "Now it's your turn!"
    Go to [lesson 2](stars.md), and fill the empty game with stars.
