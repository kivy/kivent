"""The forest: grass, trees, stones and gems."""
from os.path import abspath, dirname, join
from random import choice, randrange

from ghost import Ghost
from sprite import Sprite

ASSETS = join(dirname(abspath(__file__)), 'assets')
CELL = 48  # how big one square is
WIDTH, HEIGHT = 40, 30  # how many squares there are


class Forest:

    def __init__(self, game, trees=60, gems=20, ghosts=14):
        self.game = game
        self.full = set()  # squares that you bump into
        self.used = set()  # squares with a picture on them
        self.gems = {}  # square: gem
        for x in range(240, WIDTH * CELL, 480):
            for y in range(240, HEIGHT * CELL, 480):
                Sprite(game, 'grass', x, y, renderer='ground')
        for column in range(-1, WIDTH + 2, 3):
            self.plant(column, 0)
            self.plant(column, HEIGHT - 1)
        for row in range(2, HEIGHT - 1, 2):
            self.plant(-1, row)
            self.plant(WIDTH, row)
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

    def put(self, picture, column, row, **more):
        """Put a picture in the middle of a square"""
        return Sprite(self.game, picture, (column + .5) * CELL, (row + .5) * CELL, **more)

    def plant(self, column, row):
        """A tree is three squares wide, and you bump into its lower two rows"""
        for x in (column - 1, column, column + 1):
            self.full.update(((x, row - 1), (x, row)))
            self.used.update(((x, row - 1), (x, row), (x, row + 1)))
        self.put(choice(('tree1', 'tree2')), column, row)

    def free_square(self):
        """Find a square that is empty, and not too close to the hero"""
        while True:
            column, row = randrange(2, WIDTH - 2), randrange(2, HEIGHT - 2)
            far = abs(column - WIDTH // 2) > 4 or abs(row - HEIGHT // 2) > 4
            if far and (column, row) not in self.used:
                return column, row

    def is_free(self, x, y):
        return (x // CELL, y // CELL) not in self.full

    def take_gem(self, x, y):
        gem = self.gems.pop((x // CELL, y // CELL), None)
        if gem:
            gem.remove()
        return gem
