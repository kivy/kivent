"""
Ground that fits by itself. You say which squares are ground, and every square
gets the right corners and edges. This also works while the game runs, for
example when somebody digs a hole.

What is inside:

- **Terrain**: The squares of one kind of ground, such as grass or stone.
"""
from kivent_core.managers.resource_managers import texture_manager

# The five pictures, from left to right
ALONE, ROW, TOWER, CROSS, FULL = range(5)
# The four quarters of a square, in the order of their pieces in a model
QUARTERS = (-1, -1), (-1, 1), (1, 1), (1, -1)
AROUND = [(x, y) for x in (-1, 0, 1) for y in (-1, 0, 1)]


class Terrain:
    """
    The squares of one kind of ground, such as grass or stone.

    It needs one picture with five squares side by side. From left to right:

    1. alone: there is nothing around it
    2. in a row: there is ground to the left and to the right
    3. in a tower: there is ground above and below
    4. a cross: there is ground on all four sides, but not at the corners
    5. inside: there is ground everywhere around it

    All others are put together from quarters of these five.

    Args:
        gameworld (GameWorld): Your world.

        picture (str): The name of the picture in the texture_manager.

    Kwargs:
        size (float): How big a square is in the world. Defaults to the height
        of the picture.

        renderer (str): The system_id of the Renderer that draws it. Defaults
        to 'renderer'.
    """

    def __init__(self, gameworld, picture, size=None, renderer='renderer'):
        key = texture_manager.get_texkey_from_name(picture)
        width, height = texture_manager.get_size(key)
        if width != 5 * height:
            raise ValueError(
                f'{picture!r} has to be five squares side by side, so its '
                f'width has to be 5 times its height, not {width} x {height}')
        self.gameworld = gameworld
        self.picture = picture
        self.size = height if size is None else size
        if self.size <= 0:
            raise ValueError('size has to be more than 0')
        self.renderer = renderer
        self.uvs = texture_manager.get_uvs(key)
        # Stay a bit away from the next square in the file, or its colors are
        # seen as thin lines. A smooth picture mixes the dots that are side by
        # side, so there it has to be half a dot.
        smooth = texture_manager.get_texture(key).mag_filter == 'linear'
        self.edge = (.5 if smooth else .05) / height
        self.squares = {}
        self.others = set()

    def __contains__(self, square):
        """If there is ground on this square: (column, row) in terrain"""
        return square in self.squares

    def find(self, x, y):
        """Returns the square (column, row) at this place of the world."""
        return int(x // self.size), int(y // self.size)

    def add(self, column, row):
        """
        Puts ground on one square. The squares around it change too.

        Args:
            column (int): Which square, from left to right. 0 begins at x = 0.

            row (int): Which square, from below to above.

        Return:
            int: The entity_id of the ground on this square.
        """
        self.add_many([(column, row)])
        return self.squares[column, row]

    def add_many(self, squares):
        """
        Puts ground on many squares. This is much faster than **add** for each
        of them, so use it for a whole level.

        Args:
            squares (list): A (column, row) for each of them.
        """
        new = dict.fromkeys(squares)
        for square in self.squares:
            new.pop(square, None)
        old = self.around(new)
        self.squares.update(new)
        for square in new:
            self.squares[square] = self.make(*square)
        self.fit(old)

    def remove(self, column, row):
        """Takes the ground away from one square, if there is any."""
        self.remove_many([(column, row)])

    def remove_many(self, squares):
        """
        Takes the ground away from many squares.

        Args:
            squares (list): A (column, row) for each of them.
        """
        squares = {square for square in squares if square in self.squares}
        for square in squares:
            self.gameworld.remove_entity(self.squares.pop(square))
        self.fit(self.around(squares))

    def clear(self):
        """Takes everything away."""
        for entity_id in self.squares.values():
            self.gameworld.remove_entity(entity_id)
        self.squares.clear()
        self.others.clear()

    def count_as_ground(self, squares):
        """
        These squares have no picture here, but the ground around them should
        look as if there was some. Use it for a slope that you draw yourself,
        or for what is behind the edge of your level.

        Args:
            squares (list): A (column, row) for each of them.
        """
        squares = set(squares)
        self.others |= squares
        self.fit(self.around(squares))

    def around(self, squares):
        """Returns the ground that touches one of these squares."""
        return {(column + x, row + y) for column, row in squares
                for x, y in AROUND if (column + x, row + y) in self.squares}

    def fit(self, squares):
        """Gives these squares the shape that fits to their neighbours."""
        entities = self.gameworld.entities
        for square in squares:
            drawn = getattr(entities[self.squares[square]], self.renderer)
            shape = self.find_shape(*square)
            if drawn.model.name != shape:
                drawn.model = shape

    def make(self, column, row):
        """Makes the entity of one square."""
        return self.gameworld.init_entity({
            'position': ((column + .5) * self.size, (row + .5) * self.size),
            self.renderer: {'texture': self.picture,
                            'model_key': self.find_shape(column, row)},
        }, ['position', self.renderer])

    def is_ground(self, column, row):
        """If this square has ground, or counts as ground."""
        return (column, row) in self.squares or (column, row) in self.others

    def find_shape(self, column, row):
        """Returns the name of the model that fits here."""
        pieces = []
        for x, y in QUARTERS:
            side = self.is_ground(column + x, row)
            above = self.is_ground(column, row + y)
            if side and above:
                corner = self.is_ground(column + x, row + y)
                pieces.append(FULL if corner else CROSS)
            else:
                pieces.append(ROW if side else TOWER if above else ALONE)
        return self.load_shape(pieces)

    def load_shape(self, pieces):
        """
        Makes the model for these four quarters, if it isn't there yet.

        Args:
            pieces (list): For each quarter, which of the five pictures it is
            from.

        Return:
            str: The name of the model.
        """
        models = self.gameworld.model_manager
        layout = self.gameworld.system_manager[self.renderer].model_format
        name = f'terrain_{layout}_{self.picture}_{self.size:g}_' + ''.join(
            map(str, pieces))
        if name in models.models:
            return name
        if len(set(pieces)) == 1:
            # The whole picture, so this needs only one rectangle
            parts = [(pieces[0], (-1, -1), (1, 1))]
        else:
            parts = [(piece, (min(x, 0), min(y, 0)), (max(x, 0), max(y, 0)))
                     for piece, (x, y) in zip(pieces, QUARTERS)]
        u0, v0, u1, v1 = self.uvs
        vertices, indices = {}, []
        for piece, (left, low), (right, high) in parts:
            first = len(vertices)
            for x, y in (left, low), (left, high), (right, high), (right, low):
                # From 0 to 1 inside of the square in the file
                u, v = ((1 + side * (1 - 2 * self.edge)) / 2
                        for side in (x, y))
                vertices[len(vertices)] = {
                    'pos': (x * self.size / 2, y * self.size / 2),
                    'uvs': (u0 + (u1 - u0) * (piece + u) / 5,
                            v0 + (v1 - v0) * v)}
            indices += [first + n for n in (0, 1, 2, 2, 3, 0)]
        return models.load_model(layout, len(vertices), len(indices), name,
                                 vertices=vertices, indices=indices)
