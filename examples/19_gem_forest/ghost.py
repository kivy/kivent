"""Ghosts sleep, until you come too close."""
from random import random

from character import Character


class Ghost(Character):
    __slots__ = ('awake', 'wait')

    def __init__(self, game, x, y):
        super().__init__(game, 'ghost1', x, y, speed=130, animation='ghost_right')
        self.awake = False
        self.wait = random() * .3  # so they do not all think at the same time

    def think(self):
        hero = self.game.hero
        self.awake = self.is_near(hero, 300)
        if self.awake:
            self.go(hero.x - self.x, hero.y - self.y)
            self.show('ghost_right' if self.go_x > 0 else 'ghost_left')

    def update(self, dt):
        self.wait -= dt
        if self.wait < 0:
            self.wait = .3
            self.think()
        if self.awake:
            self.walk(dt)
            if self.is_near(self.game.hero, 45):
                self.game.caught_by(self)
