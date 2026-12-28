---
description: Make 2D games with thousands of moving things in Python. KivEnt runs on Kivy, on computers and on phones.
hide: [navigation, toc]
---

# KivEnt { style="display: none" }

<div class="hero" markdown>
![KivEnt](images/logo.png)

**Make fast 2D games with Python.**

[Make your first game](tutorial/first_game.md){ .md-button .md-button--primary }
[Install](install.md){ .md-button style="color: #fff; border-color: #fff" }
</div>

## Install it

=== "pip"

    ```bash
    python -m pip install "kivy>=2.3.1,<3" tmx six
    python -m pip install --index-url https://kengoon.github.io/kivent/simple/ kivent-core kivent-cymunk kivent-maps kivent-particles kivent-projectiles
    ```

=== "uv"

    ```bash
    uv add --index test-builds=https://kengoon.github.io/kivent/simple/ "kivent-core[kivy2]" kivent-cymunk kivent-maps kivent-particles kivent-projectiles
    ```

These are ready-made [test builds](install.md#test-builds), so you don't need a compiler or Git.
New to this? The [install page](install.md) explains every step.

![All the KivEnt examples running at the same time](images/examples.gif){ .game }

## What can it do?

| | |
|---|---|
| :material-image-multiple: **Pictures** | Draws thousands of them at once |
| :material-soccer: **Physics** | Things fall, bump and bounce |
| :material-run-fast: **Animation** | Pictures that move |
| :material-fire: **Particles** | Fire, smoke and sparkles |
| :material-map: **Maps** | Big worlds made of little tiles |
| :material-cellphone: **Phones** | Android, and iOS as an experiment |

You write your game in Python. KivEnt does the hard work, using fast code. It is
part of the [Kivy](https://kivy.org) family, and it is free, also for games that
you sell.
