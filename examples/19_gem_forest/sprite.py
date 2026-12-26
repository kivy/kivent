"""One thing in the game: its box, and what you can do with it."""


class Sprite:
    __slots__ = ('game', 'entity_id', 'place', 'animation', 'showing', 'x', 'y')

    def __init__(self, game, picture, x, y, renderer='renderer', animation=None):
        self.game = game
        self.x, self.y = x, y
        box = {
            'position': (x, y),
            renderer: {'texture': picture, 'model_key': picture},
        }
        order = ['position', renderer]
        if animation:
            box['animation'] = {'name': animation, 'loop': True}
            order.append('animation')
        self.entity_id = game.gameworld.init_entity(box, order)
        entity = game.gameworld.entities[self.entity_id]
        self.place = entity.position  # ask once, and remember it
        self.animation = entity.animation if animation else None
        self.showing = animation

    def move_to(self, x, y):
        self.x, self.y = x, y
        self.place.pos = (x, y)

    def show(self, animation):
        if animation != self.showing:  # only when it is a new one
            self.showing = animation
            self.animation.animation = animation

    def is_near(self, other, distance):
        dx, dy = other.x - self.x, other.y - self.y
        return dx * dx + dy * dy < distance * distance

    def remove(self):
        if self.place:  # never remove the same box twice
            self.game.gameworld.remove_entity(self.entity_id)
            self.place = self.animation = None
