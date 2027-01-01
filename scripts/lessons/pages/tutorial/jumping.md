---
title: "The jumping hero"
description: Run, jump, walk up hills and climb planks. How to make a platform game with a level that you draw with letters.
---

# 22. The jumping hero

**A forest full of gems. Can you get them all, and find the flag?**

![A girl runs over a hill, jumps over a hole, climbs planks, and takes blue gems](../images/tutorial/jumping.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/24_jumping_hero
    python main.py
    ```

2. Run with the **arrow keys**. Jump with the **space bar**. Or use the buttons.
3. Tap the space bar for a small jump. **Hold** it for a high one.
4. Jump through a plank from below. Then press **down** and the space bar together, and you fall through it.

## The idea

The level is a **text file**! Open `assets/level.txt` in your editor. You see the whole level, drawn with letters:

```
................===.....
...../##\........==.....
..../####\..............
#############...########
```

| Letter | What it is |
|---|---|
| `#` | The ground, or a wall |
| `/` and `\` | A slope |
| `=` | A plank: jump through it from below, and stand on it |
| `*` | A gem |
| `F` | The flag |
| `.` | Nothing |

We give this to the **hero system**, and it does the hard part: it moves the girl, and stops her where the ground is. We only say what **you** want: left, right, or jump.

Open the file `main.py` in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/24_jumping_hero/main.py lesson_22 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/24_jumping_hero/yourappname.kv lesson_22 }}

The guide [Running and jumping](../guides/platformer.md) explains every word that a hero knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Your own level.** Open `assets/level.txt`, and draw a bridge, a tower or more gems. All lines need the same length. Leave the first line empty, with only dots.

**Jump like a frog.** In {{ where examples/24_jumping_hero/main.py GIRL = {'speed': 270, 'jump_height': 152, 'width': 26, 'height': 66, }}, change `152` to `300`.

**On the moon.** In {{ where examples/24_jumping_hero/yourappname.kv square: 48 }}, press Enter after it, and write `gravity: 500` in the new line. It needs the same space in front. Now a jump takes much longer.

**A trampoline.** In {{ where examples/24_jumping_hero/main.py hero.down = self.wants('down') }}, press Enter after it, and write `if hero.on_plank and not hero.down: hero.velocity = hero.velocity[0], 1000`. Now every plank throws her up.
