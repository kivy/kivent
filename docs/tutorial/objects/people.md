---
title: "The gem forest, part 2: the hero and the ghosts"
description: Build a hero and ghosts on top of each other with classes.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/objects/people.md instead. -->

# 2. The hero and the ghosts

**Write it once, and use it two times.**

The hero walks. The ghosts fly. For the computer, that's the same: "a bit to the left, a bit up". So we
write it one time in `Character`, and build both on it.

Look at `can_be_at`. A character says "yes, I can be everywhere". A ghost doesn't change that, so it flies
through trees. The hero has her **own** `can_be_at`, and that one looks for trees.

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code: `character.py`

### Somebody who can walk

The hero walks, and the ghosts walk too. So we write walking only one time, here.

```python title="character.py" linenums="1"
"""Somebody who can walk."""
from math import hypot

from sprite import Sprite


class Character(Sprite):
    __slots__ = ('go_x', 'go_y', 'speed')

    def __init__(self, game, picture, x, y, speed, animation):
        super().__init__(game, picture, x, y, animation=animation)
        self.go_x = self.go_y = 0
        self.speed = speed
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | `hypot` tells how long an arrow is. |
| 4 | Get our `Sprite` from the file `sprite.py`. |
| 7 | The plan of a character. `Sprite` in the brackets means: "I can do everything that a sprite can do, and more". |
| 8 | It remembers three more things: which way it goes, and how fast. |
| 10 | This job runs when you make a character. |
| 11 | First do everything that a `Sprite` does. `super()` means "the plan that I'm built on". |
| 12 | It stands still. |
| 13 | How far does it walk in one second? |

### Which way?

```python title="character.py" linenums="15"
    def go(self, x, y):
        """Walk this way. How long the arrow is does not matter."""
        length = hypot(x, y) or 1
        self.go_x, self.go_y = x / length, y / length
```

| Line | What it does |
|---|---|
| 15 | Tell the character which way to go. |
| 16 | A note for people. |
| 17 | How long is the arrow? `or 1` is there for an arrow of 0, because you can't share something among 0 friends. |
| 18 | Make the arrow exactly 1 long. Then you're not faster when you walk to a corner. |

### May I be here?

```python title="character.py" linenums="20"
    def can_be_at(self, x, y):
        return True
```

| Line | What it does |
|---|---|
| 20 | Can it stand at this place? |
| 21 | Yes, always! So ghosts fly right through the trees. The hero has her own answer to this question. |

### Walk!

Trees stop you. But you don't get stuck: you slide along them. That's why we try sideways and up one after the other.

```python title="character.py" linenums="23"
    def walk(self, dt):
        if not (self.go_x or self.go_y):
            return False  # standing still is free
        step = self.speed * dt
        x, y = self.x + self.go_x * step, self.y + self.go_y * step
        if not self.can_be_at(x, self.y):
            x = self.x
        if not self.can_be_at(x, y):
            y = self.y
        self.move_to(x, y)
        return True
```

| Line | What it does |
|---|---|
| 23 | `dt` is the time since the last time, like 0.02 seconds. |
| 24 | Doesn't it go anywhere? |
| 25 | Then stop here, and say "I didn't move". No sums, no questions about trees. |
| 26 | How far does it go in this tiny bit of time? |
| 27 | Where will it be? |
| 28 | Is there a tree sideways? |
| 29 | Then don't go sideways. |
| 30 | Is there a tree above or below? |
| 31 | Then don't go up or down. |
| 32 | Go there. This job comes from `Sprite`. |
| 33 | Say "I moved!". |

## The code: `hero.py`

### The hero

She can do everything that a `Character` can do. So this file is very short.

```python title="hero.py" linenums="1"
"""The pirate girl. You are her!"""
from character import Character


class Hero(Character):
    __slots__ = ()

    def __init__(self, game, x, y):
        super().__init__(game, 'down1', x, y, speed=260, animation='stand')
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | Get our `Character` from the file `character.py`. |
| 5 | The plan of the hero. She is a character. |
| 6 | She doesn't remember anything more. |
| 8 | This job runs when you make a hero. |
| 9 | First do everything that a `Character` does. Her first picture is `down1`, she walks 260 in one second, and she stands. |

### May she be here?

```python title="hero.py" linenums="11"
    def can_be_at(self, x, y):
        # Her feet are 40 below the middle, and 16 to the left and the right
        is_free = self.game.forest.is_free
        return is_free(x - 16, y - 40) and is_free(x + 16, y - 40)
```

| Line | What it does |
|---|---|
| 11 | Her own answer! It takes the place of the one in `Character`. |
| 12 | A note for people. Python skips it. |
| 13 | Get the job that knows where the trees are, and give it a short name. |
| 14 | Both of her feet must be on a free square. |

### Look the right way

```python title="hero.py" linenums="16"
    def look(self):
        if abs(self.go_x) > abs(self.go_y):
            self.show('right' if self.go_x > 0 else 'left')
        else:
            self.show('up' if self.go_y > 0 else 'down')
```

| Line | What it does |
|---|---|
| 16 | Which animation do we need? |
| 17 | Does she go more sideways than up or down? `abs` takes the minus away. |
| 18 | More than 0 is right. If not, it's left. |
| 19 | If not: |
| 20 | more than 0 is up. If not, it's down. |

### What she does

Our helper `Team` asks her to do this, many times each second.

```python title="hero.py" linenums="22"
    def update(self, dt):
        if self.walk(dt):
            self.look()
            if self.game.forest.take_gem(self.x, self.y - 30):
                self.game.found_gem()
        else:
            self.show('stand')
```

| Line | What it does |
|---|---|
| 22 | What does she do in this tiny bit of time? |
| 23 | Walk! Did she really move? |
| 24 | Then look the right way. |
| 25 | Is there a gem at her feet? Take it! We only ask when she moved. |
| 26 | Tell the game. |
| 27 | Didn't she move? |
| 28 | Then show her standing. |

## The code: `ghost.py`

### The ghosts

A ghost is a character too. But it thinks for itself!

```python title="ghost.py" linenums="1"
"""Ghosts sleep, until you come too close."""
from random import random

from character import Character


class Ghost(Character):
    __slots__ = ('awake', 'wait')

    def __init__(self, game, x, y):
        super().__init__(game, 'ghost1', x, y, speed=130, animation='ghost_right')
        self.awake = False
        self.wait = random() * .3  # so they do not all think at the same time
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | `random()` picks a number between 0 and 1. |
| 4 | Get our `Character` from the file `character.py`. |
| 7 | The plan of a ghost. |
| 8 | It remembers two more things: is it awake, and how long until it thinks again? |
| 10 | This job runs when you make a ghost. |
| 11 | First do everything that a `Character` does. It's half as fast as you are. |
| 12 | It sleeps. |
| 13 | Wait a bit before you think. Every ghost gets another number, so they take turns. |

### Think

```python title="ghost.py" linenums="15"
    def think(self):
        hero = self.game.hero
        self.awake = self.is_near(hero, 300)
        if self.awake:
            self.go(hero.x - self.x, hero.y - self.y)
            self.show('ghost_right' if self.go_x > 0 else 'ghost_left')
```

| Line | What it does |
|---|---|
| 15 | Is the hero close, and where is she? |
| 16 | Get the hero, and give her a short name. |
| 17 | Is she closer than 300? Then it's awake. If not, it sleeps. |
| 18 | Is it awake? |
| 19 | Then go to her. |
| 20 | And look at her. |

### What it does

```python title="ghost.py" linenums="22"
    def update(self, dt):
        self.wait -= dt
        if self.wait < 0:
            self.wait = .3
            self.think()
        if self.awake:
            self.walk(dt)
            if self.is_near(self.game.hero, 45):
                self.game.caught_by(self)
```

| Line | What it does |
|---|---|
| 22 | What does it do in this tiny bit of time? |
| 23 | A bit less time to wait. |
| 24 | Is the waiting over? |
| 25 | Then wait 0.3 seconds until the next time... |
| 26 | ...and think now. A ghost thinks 3 times each second, and not 60 times. You can't see the difference! |
| 27 | Is it awake? A ghost that sleeps does nothing at all. |
| 28 | Fly! |
| 29 | Does it touch her? |
| 30 | Got you! Tell the game which ghost it was. |


## Now play with it!

**Fast ghosts!** In line 11 of `ghost.py`, change `speed=130` to `speed=400`. Now they are faster than you. Good luck!

!!! success "They are alive!"
    But they need a place to live. [Let's plant a forest.](forest.md)
