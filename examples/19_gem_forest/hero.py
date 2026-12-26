"""The pirate girl. You are her!"""
from character import Character


class Hero(Character):
    __slots__ = ()

    def __init__(self, game, x, y):
        super().__init__(game, 'down1', x, y, speed=260, animation='stand')

    def can_be_at(self, x, y):
        # Her feet are 40 below the middle, and 16 to the left and the right
        is_free = self.game.forest.is_free
        return is_free(x - 16, y - 40) and is_free(x + 16, y - 40)

    def look(self):
        if abs(self.go_x) > abs(self.go_y):
            self.show('right' if self.go_x > 0 else 'left')
        else:
            self.show('up' if self.go_y > 0 else 'down')

    def update(self, dt):
        if self.walk(dt):
            self.look()
            if self.game.forest.take_gem(self.x, self.y - 30):
                self.game.found_gem()
        else:
            self.show('stand')
