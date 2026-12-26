---
title: "The gem forest, part 3: the forest"
description: Fill a forest with trees and gems, and find out quickly what is on a square.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/objects/forest.md instead. -->

# 3. The forest

**How do you find a tree without looking for it?**

We cut the ground into squares, like a chess board. Each square is 48 big.

| Where we remember it | What it is |
|---|---|
| `full` | The squares with a tree or a stone. You can't walk there. |
| `used` | The squares with any picture. We don't put another one there. |
| `gems` | Which gem is on which square? |

"Is there a tree at 500, 300?" That's square 10, 6. Is `(10, 6)` in `full`? Done! We don't ask any tree. So it
doesn't matter if there are 10 trees or 10,000.

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code

### The forest

This file makes the whole world. Think of a big sheet of squared paper, 40 squares wide and 30 high.

```python title="forest.py" linenums="1"
"""The forest: grass, trees, stones and gems."""
from os.path import abspath, dirname, join
from random import choice, randrange

from ghost import Ghost
from sprite import Sprite

ASSETS = join(dirname(abspath(__file__)), 'assets')
CELL = 48  # how big one square is
WIDTH, HEIGHT = 40, 30  # how many squares there are
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | Three tools to find files on your computer. |
| 3 | Two tools for luck. `choice` picks one thing from a list, and `randrange` picks a number. |
| 5 | Get our `Ghost` from the file `ghost.py`. |
| 6 | Get our `Sprite` from the file `sprite.py`. |
| 8 | Where are the pictures? In the folder `assets`, next to this file. |
| 9 | One square of our paper is 48 wide and 48 high. |
| 10 | 40 squares from left to right, and 30 from bottom to top. |

### Make the forest

```python title="forest.py" linenums="13"
class Forest:

    def __init__(self, game, trees=60, gems=20, ghosts=14):
        self.game = game
        self.full = set()  # squares that you bump into
        self.used = set()  # squares with a picture on them
        self.gems = {}  # square: gem
        for x in range(240, WIDTH * CELL, 480):
            for y in range(240, HEIGHT * CELL, 480):
                Sprite(game, 'grass', x, y, renderer='ground')
```

| Line | What it does |
|---|---|
| 13 | The plan of our forest. |
| 15 | This job runs when you make a forest. If you don't say anything, you get 60 trees, 20 gems and 14 ghosts. |
| 16 | Remember the game. |
| 17 | An empty **set**. That is a bag of things, and it can tell you very fast if something is in it. We put the squares with a tree or a stone in it. |
| 18 | A second bag, so we never put two things on the same square. |
| 19 | An empty list with names. You ask for a square, and get the gem that is there. |
| 20 | The grass is made of big pictures, 480 wide. So we start at 240 (the middle of the first one), and go on in steps of 480. |
| 21 | And the same from bottom to top. |
| 22 | Put a piece of grass there. The helper called `ground` draws it, at the very back. |

### A fence of trees

You can't walk out of the forest, because there are trees all around it.

```python title="forest.py" linenums="23"
        for column in range(-1, WIDTH + 2, 3):
            self.plant(column, 0)
            self.plant(column, HEIGHT - 1)
        for row in range(2, HEIGHT - 1, 2):
            self.plant(-1, row)
            self.plant(WIDTH, row)
```

| Line | What it does |
|---|---|
| 23 | From left to right, in steps of 3. A tree is three squares wide. |
| 24 | A tree at the bottom... |
| 25 | ...and one at the top. |
| 26 | From bottom to top, in steps of 2. |
| 27 | A tree on the left... |
| 28 | ...and one on the right. |

### Trees, stones and gems

```python title="forest.py" linenums="29"
        for _ in range(trees):
            self.plant(*self.free_square())
        for _ in range(trees // 2):
            column, row = self.free_square()
            self.full.add((column, row))
            self.used.add((column, row))
            self.put(choice(('stone', 'bush')), column, row)
        for _ in range(gems):
            square = self.free_square()
            self.used.add(square)
            self.gems[square] = self.put('gem1', *square, animation='gem')
        self.ghosts = [Ghost(game, column * CELL, row * CELL)
                       for column, row in (self.free_square() for _ in range(ghosts))]
```

| Line | What it does |
|---|---|
| 29 | Do the next line for every tree. We don't need the number, so it's called `_`. |
| 30 | Find a free square, and plant a tree there. The star `*` hands over the two numbers one by one. |
| 31 | Half as many stones and bushes. |
| 32 | Find a free square. |
| 33 | You bump into it. |
| 34 | And there's a picture on it. |
| 35 | Put a stone or a bush there. |
| 36 | Now the gems. |
| 37 | Find a free square. |
| 38 | There's a picture on it now. But you don't bump into it! |
| 39 | Put a gem there, and remember which square it is on. |
| 40 | And make a list of ghosts... |
| 41 | ...each one on a free square. |

### Put a picture on a square

```python title="forest.py" linenums="43"
    def put(self, picture, column, row, **more):
        """Put a picture in the middle of a square"""
        return Sprite(self.game, picture, (column + .5) * CELL, (row + .5) * CELL, **more)
```

| Line | What it does |
|---|---|
| 43 | A small job, so we don't have to do this sum again and again. `**more` catches everything else, like the animation. |
| 44 | A note for people. |
| 45 | Make a sprite, and give it back. `+ .5` is the middle of the square. |

### Plant a tree

```python title="forest.py" linenums="47"
    def plant(self, column, row):
        """A tree is three squares wide, and you bump into its lower two rows"""
        for x in (column - 1, column, column + 1):
            self.full.update(((x, row - 1), (x, row)))
            self.used.update(((x, row - 1), (x, row), (x, row + 1)))
        self.put(choice(('tree1', 'tree2')), column, row)
```

| Line | What it does |
|---|---|
| 47 | A tree covers more than one square. |
| 48 | A note for people. |
| 49 | The square on the left, the middle one, and the one on the right. |
| 50 | You bump into the lower two. `update` puts more than one thing in the bag. |
| 51 | But the picture covers three. |
| 52 | Put a round tree or a pointed tree there. |

### Find a free square

```python title="forest.py" linenums="54"
    def free_square(self):
        """Find a square that is empty, and not too close to the hero"""
        while True:
            column, row = randrange(2, WIDTH - 2), randrange(2, HEIGHT - 2)
            far = abs(column - WIDTH // 2) > 4 or abs(row - HEIGHT // 2) > 4
            if far and (column, row) not in self.used:
                return column, row
```

| Line | What it does |
|---|---|
| 54 | This job looks for an empty square. |
| 55 | A note for people. |
| 56 | Try again and again, until it works. |
| 57 | Throw the dice. Stay 2 away from the edge. |
| 58 | Is it more than 4 squares away from the middle? That's where the hero starts. |
| 59 | Is it far enough, and is nothing there? |
| 60 | Then we have found one! |

### Is there a tree?

This is the best trick of the whole game. There are more than 700 full squares. But we don't look at 700 squares. We only work out which square you are on, and ask the bag: "is this one in it?"

```python title="forest.py" linenums="62"
    def is_free(self, x, y):
        return (x // CELL, y // CELL) not in self.full
```

| Line | What it does |
|---|---|
| 62 | Can you stand at this place? |
| 63 | `//` shares, and throws away the rest. So 100 `//` 48 is 2: that's square 2. Is it in the bag? |

### Take a gem

```python title="forest.py" linenums="65"
    def take_gem(self, x, y):
        gem = self.gems.pop((x // CELL, y // CELL), None)
        if gem:
            gem.remove()
        return gem
```

| Line | What it does |
|---|---|
| 65 | The same trick for the gems. |
| 66 | Is there a gem on this square? `pop` takes it out of the list. If there is none, we get `None`. |
| 67 | Is there one? |
| 68 | Take its picture away. |
| 69 | Give it back, so the hero knows that she found one. |


## Now play with it!

**A hundred gems.** In line 15 of `forest.py`, change `gems=20` to `gems=100`.

**Don't add too many trees.** With `trees=150`, there may be no free square left. Then `free_square` looks and looks,
and the game never starts.

!!! success "It grows!"
    Now we need somebody who tells everybody what to do. [This is the game.](game.md)
