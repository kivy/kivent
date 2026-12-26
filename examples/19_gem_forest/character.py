"""Somebody who can walk."""
from math import hypot

from sprite import Sprite


class Character(Sprite):
    __slots__ = ('go_x', 'go_y', 'speed')

    def __init__(self, game, picture, x, y, speed, animation):
        super().__init__(game, picture, x, y, animation=animation)
        self.go_x = self.go_y = 0
        self.speed = speed

    def go(self, x, y):
        """Walk this way. How long the arrow is does not matter."""
        length = hypot(x, y) or 1
        self.go_x, self.go_y = x / length, y / length

    def can_be_at(self, x, y):
        return True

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
