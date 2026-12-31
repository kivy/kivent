# cython: embedsignature=True
# cython: cdivision=True
"""
Many entities find their way to one goal.

- **PathSystem**: Everybody in it walks to the same goal, around the walls.
- **PathComponent**: How fast one of them is, and how much space it needs.

How it works: the floor is cut into squares. From the goal, the system goes
outwards square by square, and writes a sign on each one: "to the goal, go this
way". So the way is only looked for once, however many walk there. Everybody
just reads the signs. This is called a flow field. The signs are only written
again if the goal comes to another square, or if a wall changes.
"""
from cpython.mem cimport PyMem_Free, PyMem_Malloc
from kivy.factory import Factory
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)
from libc.math cimport fabs, floor, sqrtf
from libc.string cimport memset

from kivent_core.entity cimport Entity
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

cdef enum:
    # A step to the side, and one across a corner
    STRAIGHT = 10
    ACROSS = 14
    # One more than the longest step
    HEAPS = 15

cdef int* STEP_X = [1, 0, -1, 0, 1, -1, -1, 1]
cdef int* STEP_Y = [0, 1, 0, -1, 1, 1, -1, -1]
# The square itself, its four sides, and then its corners
cdef int* AROUND_X = [0, 1, -1, 0, 0, 1, 1, -1, -1]
cdef int* AROUND_Y = [0, 0, 0, 1, -1, 1, -1, 1, -1]


cdef class PathComponent(MemComponent):
    """Someone who walks to the goal of the PathSystem."""

    @property
    def entity_id(self):
        """unsigned int: The entity it belongs to."""
        return (<PathStruct*>self.pointer).entity_id

    @property
    def on(self):
        """bool: False if it stands still."""
        return bool((<PathStruct*>self.pointer).on)

    @on.setter
    def on(self, bint value):
        (<PathStruct*>self.pointer).on = value

    @property
    def speed(self):
        """float: How far it walks in a second."""
        return (<PathStruct*>self.pointer).speed

    @speed.setter
    def speed(self, float value):
        (<PathStruct*>self.pointer).speed = value

    @property
    def grip(self):
        """float: How quickly it gets to its speed, and back to its way when
        something knocks it away. 9 is quick, and 3 slides like on ice."""
        return (<PathStruct*>self.pointer).grip

    @grip.setter
    def grip(self, float value):
        (<PathStruct*>self.pointer).grip = value

    @property
    def radius(self):
        """float: How much space it needs, from its middle to its side."""
        return (<PathStruct*>self.pointer).radius

    @radius.setter
    def radius(self, float value):
        (<PathStruct*>self.pointer).radius = value

    @property
    def foot(self):
        """float: Where it stands on the ground, seen from its position."""
        return (<PathStruct*>self.pointer).foot

    @foot.setter
    def foot(self, float value):
        (<PathStruct*>self.pointer).foot = value

    @property
    def velocity(self):
        """tuple: How far it moves in a second: to the right, and up. Read
        only."""
        cdef PathStruct* data = <PathStruct*>self.pointer
        return data.vx, data.vy

    @property
    def arrived(self):
        """bool: If it is at the goal. Read only."""
        return bool((<PathStruct*>self.pointer).arrived)

    @property
    def lost(self):
        """bool: If there is no way to the goal. Then it waits. Read only."""
        return bool((<PathStruct*>self.pointer).lost)


cdef class Signs:
    """The floor, cut into squares"""

    def __cinit__(self, int columns, int rows, float size):
        cdef int count = columns * rows
        self.columns, self.rows, self.size = columns, rows, size
        self.wall = <unsigned char*>PyMem_Malloc(count)
        self.far = <int*>PyMem_Malloc(count * sizeof(int))
        self.signs = <float*>PyMem_Malloc(2 * count * sizeof(float))
        # A square can wait more than once, but only once from each side
        self.waiting = <int*>PyMem_Malloc((8 * count + 1) * sizeof(int))
        self.after = <int*>PyMem_Malloc((8 * count + 1) * sizeof(int))
        if (self.wall == NULL or self.far == NULL or self.signs == NULL
                or self.waiting == NULL or self.after == NULL):
            raise MemoryError()
        memset(self.wall, 0, count)
        memset(self.signs, 0, 2 * count * sizeof(float))
        memset(self.far, 255, count * sizeof(int))

    def __dealloc__(self):
        PyMem_Free(self.wall)
        PyMem_Free(self.far)
        PyMem_Free(self.signs)
        PyMem_Free(self.waiting)
        PyMem_Free(self.after)

    cdef int column(self, float x) noexcept:
        """In which column this place is"""
        return min(self.columns - 1, max(0, <int>floor(x / self.size)))

    cdef int row(self, float y) noexcept:
        """In which row this place is"""
        return min(self.rows - 1, max(0, <int>floor(y / self.size)))

    cdef bint closed(self, int column, int row) noexcept:
        """If nobody can be there"""
        return (column < 0 or row < 0 or column >= self.columns
                or row >= self.rows or self.wall[row * self.columns + column])

    cdef void write(self, int column, int row) noexcept:
        """Writes all signs to this square"""
        cdef int[HEAPS] heaps
        cdef int count = self.columns * self.rows
        cdef int far = 0, left = 1, used = 1, here, there, one, k, i, way, best
        cdef int x, y
        cdef float length
        memset(self.far, 255, count * sizeof(int))
        memset(self.signs, 0, 2 * count * sizeof(float))
        for k in range(HEAPS):
            heaps[k] = -1
        here = row * self.columns + column
        self.far[here] = 0
        self.waiting[0], self.after[0], heaps[0] = here, -1, 0
        # The nearest squares are always first
        while left:
            one = heaps[far % HEAPS]
            if one == -1:
                far += 1
                continue
            heaps[far % HEAPS] = self.after[one]
            left -= 1
            here = self.waiting[one]
            if self.far[here] != far:
                continue        # We found a shorter way to it
            x, y = here % self.columns, here / self.columns
            for k in range(8):
                if not self.is_open(x, y, k):
                    continue
                there = here + STEP_Y[k] * self.columns + STEP_X[k]
                way = far + (STRAIGHT if k < 4 else ACROSS)
                if self.far[there] != -1 and self.far[there] <= way:
                    continue
                self.far[there] = way
                self.waiting[used] = there
                self.after[used] = heaps[way % HEAPS]
                heaps[way % HEAPS] = used
                used += 1
                left += 1
        for here in range(count):
            if self.far[here] <= 0:
                continue
            x, y = here % self.columns, here / self.columns
            best, i = self.far[here], -1
            for k in range(8):
                if not self.is_open(x, y, k):
                    continue
                there = here + STEP_Y[k] * self.columns + STEP_X[k]
                if self.far[there] == -1:
                    continue
                # The step to get there counts too
                way = self.far[there] + (STRAIGHT if k < 4 else ACROSS)
                if way <= best:
                    best, i = way, k
            if i != -1:
                length = 1. if i < 4 else .70710678
                self.signs[2 * here] = STEP_X[i] * length
                self.signs[2 * here + 1] = STEP_Y[i] * length

    cdef bint is_open(self, int x, int y, int k) noexcept:
        """If someone can take this step. Nobody goes across the corner of a
        wall."""
        cdef int dx = STEP_X[k], dy = STEP_Y[k]
        if self.closed(x + dx, y + dy):
            return False
        return k < 4 or not (self.closed(x + dx, y) or self.closed(x, y + dy))

    cdef void read(self, float x, float y, float* sign) noexcept:
        """The way to go at this place. It mixes the signs around it, so nobody
        turns suddenly."""
        cdef float across = x / self.size - .5, up = y / self.size - .5
        cdef int left = <int>floor(across), low = <int>floor(up)
        cdef int i, j, here
        cdef float part, length
        cdef float* own = self.signs + 2 * (
            self.row(y) * self.columns + self.column(x))
        sign[0] = sign[1] = 0
        across -= left
        up -= low
        for i in range(2):
            for j in range(2):
                if self.closed(left + i, low + j):
                    continue
                here = (low + j) * self.columns + left + i
                part = ((across if i else 1 - across)
                        * (up if j else 1 - up))
                sign[0] += part * self.signs[2 * here]
                sign[1] += part * self.signs[2 * here + 1]
        length = sqrtf(sign[0] * sign[0] + sign[1] * sign[1])
        # Signs that point away from each other: only the own one counts
        if length < .3:
            sign[0], sign[1] = own[0], own[1]
            length = sqrtf(own[0] * own[0] + own[1] * own[1])
        if length > 0:
            sign[0] /= length
            sign[1] /= length

    cdef bint sees(self, float x, float y, float to_x, float to_y) noexcept:
        """If no wall is between two places. It goes from square to square."""
        cdef int column = self.column(x), row = self.row(y)
        cdef int last_column = self.column(to_x), last_row = self.row(to_y)
        cdef float dx = to_x - x, dy = to_y - y
        cdef int step_x = 1 if dx > 0 else -1, step_y = 1 if dy > 0 else -1
        cdef float next_x = 1e9, next_y = 1e9, wide = 1e9, high = 1e9
        cdef int left = (abs(last_column - column) + abs(last_row - row))
        if fabs(dx) > 1e-6:
            wide = self.size / fabs(dx)
            next_x = ((column + (dx > 0)) * self.size - x) / dx
        if fabs(dy) > 1e-6:
            high = self.size / fabs(dy)
            next_y = ((row + (dy > 0)) * self.size - y) / dy
        while left > 0:
            if next_x < next_y:
                column += step_x
                next_x += wide
            else:
                row += step_y
                next_y += high
            if self.closed(column, row):
                return False
            left -= 1
        return True


cdef class PathSystem(StaticMemGameSystem):
    """
    Processing Depends On: PathSystem, PositionSystem2D

    Everybody in it walks to the same **goal**, or follows the same **target**.
    They go around walls, and they don't walk through each other. Use one
    system for each goal.

    It writes the positions by itself. If your entities have physics, set
    **physics_system**.
    """
    system_id = StringProperty('path')
    """The name of this system."""
    updateable = BooleanProperty(True)
    """Everybody takes a step in every update."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions."""
    system_names = ListProperty(['path', 'position'])
    """The components it works with. Keep this order."""
    type_size = NumericProperty(sizeof(PathStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(PathComponent)
    """The class of the components."""
    square = NumericProperty(48.)
    """How big a square of the floor is. A wall fills a whole square."""
    map_size = ListProperty([1000, 1000])
    """How big the floor is. It starts at 0, 0. Nobody gets out of it. A new
    size takes all walls away, and so does a new **square**."""
    goal = ListProperty([0, 0])
    """The place where everybody wants to go."""
    target = NumericProperty(None, allownone=True)
    """The entity_id of someone to follow. Then **goal** changes by itself.
    None if they walk to a fixed place."""
    target_foot = NumericProperty(0.)
    """Where the target stands on the ground, seen from its position."""
    physics_system = StringProperty(None, allownone=True)
    """The name of the physics system, such as 'cymunk_physics', if everybody
    here has physics. Then this system only changes how fast the bodies move,
    and the physics does the rest: they bump into each other, and something can
    knock them away. The walls need bodies too, or they fly through them."""
    near = NumericProperty(0.)
    """How far away from the goal they stop."""
    arrived = NumericProperty(0)
    """How many are at the goal."""
    written = NumericProperty(0)
    """How often the signs were written."""

    def __init__(self, **kwargs):
        self.first = NULL
        self.target_times_used = 0
        super().__init__(**kwargs)
        self.bind(square=self.new_floor, map_size=self.new_floor,
                  target=self.new_target)
        self.new_floor()

    def __dealloc__(self):
        PyMem_Free(self.first)

    def new_floor(self, *args):
        """Starts with a floor without walls"""
        width, height = self.map_size
        if self.square <= 0 or width <= 0 or height <= 0:
            raise ValueError('square and map_size have to be more than 0')
        columns = max(1, int(-(-width // self.square)))
        rows = max(1, int(-(-height // self.square)))
        self.signs = Signs(columns, rows, self.square)
        self.goal_square = -1
        PyMem_Free(self.first)
        self.first = <int*>PyMem_Malloc(columns * rows * sizeof(int))
        if self.first == NULL:
            raise MemoryError()

    def set_wall(self, float x, float y, bint wall=True):
        """
        Puts a wall on the square at this place, or takes it away.

        Args:
            x (float): A place in this square.

            y (float): The same from below to above.

            wall (bool): False takes the wall away.
        """
        if not (0 <= x < self.signs.columns * self.signs.size
                and 0 <= y < self.signs.rows * self.signs.size):
            raise ValueError(f'{x}, {y} is not on the floor, see map_size')
        cdef int here = (self.signs.row(y) * self.signs.columns
                         + self.signs.column(x))
        if self.signs.wall[here] != wall:
            self.signs.wall[here] = wall
            self.goal_square = -1

    def set_walls(self, float x, float y, float width, float height,
                  bint wall=True):
        """
        Puts walls on all squares that a box touches, or takes them away.

        Args:
            x (float): The middle of the box, like the position of an entity.

            y (float): The same from below to above.

            width (float): How wide the box is.

            height (float): How high it is.

            wall (bool): False takes the walls away.
        """
        cdef float size = self.signs.size
        # A box that ends right at a square doesn't touch it
        cdef int left = <int>floor((x - width / 2) / size + .001)
        cdef int right = <int>floor((x + width / 2) / size - .001)
        cdef int low = <int>floor((y - height / 2) / size + .001)
        cdef int high = <int>floor((y + height / 2) / size - .001)
        cdef int column, row, here
        for row in range(max(0, low), min(self.signs.rows - 1, high) + 1):
            for column in range(max(0, left),
                                min(self.signs.columns - 1, right) + 1):
                here = row * self.signs.columns + column
                if self.signs.wall[here] != wall:
                    self.signs.wall[here] = wall
                    self.goal_square = -1

    def walls_from_map(self, tile_map, layers):
        """
        Makes the floor as big as a map, and puts a wall on every tile of these
        layers. All other walls are taken away.

        Args:
            tile_map (TileMap): A map from the map_manager. Its tiles have to
            be squares, in straight rows.

            layers (list): The numbers of the layers with walls. The lowest
            layer is 0.
        """
        cdef int column, row
        columns, rows = tile_map.size
        width, height = tile_map.tile_size
        if width != height or any(
                tuple(tile_map.get_tile_position(i, j))
                != ((i + .5) * width, (rows - j - .5) * height)
                for i, j in ((0, 0), (0, rows - 1), (columns - 1, 0))):
            raise ValueError('walls_from_map needs a map with square tiles in '
                             'straight rows')
        layers = set(layers)
        self.square = width
        self.map_size = columns * width, rows * height
        self.new_floor()
        for column in range(columns):
            for row in range(rows):
                tile = tile_map.get_tile(column, row)
                if tile is not None and any(
                        part.layer in layers for part in tile.layers):
                    self.set_wall(*tile_map.get_tile_position(column, row))

    def is_wall(self, float x, float y):
        """If nobody can be at this place: a wall, or outside of the floor."""
        return bool(self.signs.closed(<int>floor(x / self.signs.size),
                                      <int>floor(y / self.signs.size)))

    def sign_at(self, float x, float y):
        """
        Which way to go at this place: a part to the right, and a part up. 0, 0
        at the goal, and None if there is no way.
        """
        cdef int here = (self.signs.row(y) * self.signs.columns
                         + self.signs.column(x))
        self.look()
        if self.signs.wall[here] or self.signs.far[here] == -1:
            return None
        return self.signs.signs[2 * here], self.signs.signs[2 * here + 1]

    def new_target(self, instance, value):
        """Remembers who has this entity_id now. Someone else can get it after
        the target was removed."""
        cdef IndexedMemoryZone entities
        cdef Entity target
        if value is not None:
            entities = self.gameworld.entities
            target = entities[value]
            self.target_times_used = target._times_used

    cdef int follow(self) except -1:
        """The goal is where the target is"""
        cdef IndexedMemoryZone entities
        cdef Entity target
        if self.target is None:
            return 0
        entities = self.gameworld.entities
        target = entities[self.target]
        if (target._times_used != self.target_times_used
                or target.system_manager is None
                or target.get_component_index('position') == <unsigned int>-1):
            # It was removed. Everybody goes to the place where it was.
            self.target = None
            return 0
        position = target.position
        self.goal = position.x, position.y + self.target_foot
        return 0

    def look(self):
        """Writes the signs, if something has changed. The update does this by
        itself."""
        cdef int column = self.signs.column(self.goal[0])
        cdef int row = self.signs.row(self.goal[1])
        if row * self.signs.columns + column != self.goal_square:
            self.goal_square = row * self.signs.columns + column
            self.signs.write(column, row)
            self.written += 1

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'speed' is needed. 'radius', 'foot', 'grip' and 'on'
            are optional, see PathComponent. Without a radius, it takes a bit
            more than half a **square**.
        """
        cdef PathStruct* data = <PathStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {'speed', 'radius', 'foot', 'grip', 'on'}
        if unknown:
            raise ValueError(f'A path has no {sorted(unknown)}')
        cdef float speed = args['speed']
        cdef float radius = args.get('radius', self.square * .3)
        if not 0 < radius <= self.square * .5:
            raise ValueError(
                f'With a radius of {radius:g}, it does not fit through a gap '
                f'of one square ({self.square:g})')
        memset(data, 0, sizeof(PathStruct))
        data.entity_id = -1
        data.speed = speed
        data.radius = radius
        data.grip = args.get('grip', 9.)
        data.foot = args.get('foot', 0.)
        data.on = args.get('on', True)
        data.entity_id = entity_id
        self.entity_components.add_entity(entity_id, zone)

    def remove_component(self, unsigned int component_index):
        """Takes someone out of the crowd."""
        cdef PathStruct* data = <PathStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef PathStruct* data = <PathStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(PathStruct))
        data.entity_id = -1

    cdef int push_body(self, PathStruct* one, float want_x, float want_y,
                       float dt) except -1:
        """The physics moves this one. Changes how fast it goes, bit by bit, so
        that it flies away first if something knocks it."""
        cdef IndexedMemoryZone entities = self.gameworld.entities
        cdef Entity entity = entities[one.entity_id]
        cdef float turn = min(1., one.grip * dt)
        cdef float x = one.x, y = one.y, far
        if entity.get_component_index(self.physics_system) \
                == <unsigned int>-1:
            raise ValueError(f'Entity {one.entity_id} has a {self.system_id}, '
                             f'but no {self.physics_system}')
        body = getattr(entity, self.physics_system).body
        if self.is_closed_at(x, y) and one.on and not one.arrived:
            # It was knocked into a wall: back to the nearest open place
            self.walls(one)
            far = sqrtf((one.x - x) * (one.x - x) + (one.y - y) * (one.y - y))
            if far > 0:
                want_x = (one.x - x) / far * one.speed
                want_y = (one.y - y) / far * one.speed
        velocity = body.velocity
        one.vx = velocity.x + (want_x - velocity.x) * turn
        one.vy = velocity.y + (want_y - velocity.y) * turn
        if want_x == 0 and want_y == 0 and fabs(one.vx) + fabs(one.vy) < .5:
            # Stop, and then leave it alone, so that it can fall asleep
            one.vx = one.vy = 0
            if velocity.x == 0 and velocity.y == 0:
                return 0
        elif body.is_sleeping:
            body.activate()
        body.velocity = one.vx, one.vy
        return 0

    cdef void stay_out(self, PathStruct* one, float x, float y,
                       float dt) noexcept:
        """However hard a crowd pushes: nobody gets into a wall, or through
        it. x, y is where they were before."""
        cdef float dx = one.x - x, dy = one.y - y
        cdef float far = sqrtf(dx * dx + dy * dy)
        # Not more than half a square, so nobody jumps over a wall
        cdef float most = min(self.signs.size * .5,
                              max(one.radius * .6, one.speed * dt * 1.2))
        cdef bint was_out = not self.is_closed_at(x, y)
        if was_out and far > most:
            one.x = x + dx / far * most
            one.y = y + dy / far * most
        self.walls(one)
        # Not into a wall, and not between two that touch at their corners
        if was_out and (self.is_closed_at(one.x, one.y) or (
                self.signs.column(one.x) != self.signs.column(x)
                and self.signs.row(one.y) != self.signs.row(y)
                and self.is_closed_at(one.x, y)
                and self.is_closed_at(x, one.y))):
            one.x, one.y = x, y

    cdef bint is_closed_at(self, float x, float y) noexcept:
        """If nobody can stand here"""
        return self.signs.closed(<int>floor(x / self.signs.size),
                                 <int>floor(y / self.signs.size))

    cdef void walls(self, PathStruct* one) noexcept:
        """Keeps someone out of the walls"""
        cdef Signs signs = self.signs
        cdef int column, row, i, j, k
        cdef float size = signs.size, r = one.radius
        cdef float near_x, near_y, dx, dy, far
        cdef float right = signs.columns * size, top = signs.rows * size
        one.x = min(right - r, max(r, one.x))
        one.y = min(top - r, max(r, one.y))
        column, row = signs.column(one.x), signs.row(one.y)
        for k in range(9):
            i, j = AROUND_X[k], AROUND_Y[k]
            if (column + i < 0 or row + j < 0 or column + i >= signs.columns
                    or row + j >= signs.rows
                    or not signs.closed(column + i, row + j)):
                continue
            near_x = min((column + i + 1) * size,
                         max((column + i) * size, one.x))
            near_y = min((row + j + 1) * size, max((row + j) * size, one.y))
            dx, dy = one.x - near_x, one.y - near_y
            far = sqrtf(dx * dx + dy * dy)
            if far >= r:
                continue
            if far > 1e-4:
                one.x += dx / far * (r - far)
                one.y += dy / far * (r - far)
            else:
                # A wall was built on them: out to the nearest open side
                self.squeeze_out(one, column, row)
                return

    cdef void squeeze_out(self, PathStruct* one, int column,
                          int row) noexcept:
        """Out to the nearest open side of this square"""
        cdef Signs signs = self.signs
        cdef float size = signs.size, best = 1e9, way, x = one.x, y = one.y
        cdef int k
        for k in range(4):
            if signs.closed(column + STEP_X[k], row + STEP_Y[k]):
                continue
            if k == 0:
                way = (column + 1) * size - one.x
            elif k == 1:
                way = (row + 1) * size - one.y
            elif k == 2:
                way = one.x - column * size
            else:
                way = one.y - row * size
            if way < best:
                best = way
                x = one.x + STEP_X[k] * (way + one.radius)
                y = one.y + STEP_Y[k] * (way + one.radius)
        one.x, one.y = x, y

    def update(self, float dt):
        """
        Everybody takes a step.

        Args:
            dt (float): Time since the last update in seconds.
        """
        cdef void** data = <void**>self.entity_components.memory_block.data
        cdef unsigned int width = self.entity_components.count
        cdef int count = self.entity_components.memory_block.count
        self.follow()
        cdef Signs signs = self.signs
        cdef float goal_x = self.goal[0], goal_y = self.goal[1]
        cdef float stop = self.near, turn
        cdef float x, y, dx, dy, far, side_x, side_y, push, room
        cdef float[2] sign
        cdef PathStruct* one
        cdef PathStruct* other
        cdef PositionStruct2D* position
        cdef int i, j, k, column, row, here, arrived = 0
        cdef bint has_physics = bool(self.physics_system)
        self.look()
        for i in range(count):
            one = <PathStruct*>data[i * width]
            if one == NULL:
                continue
            position = <PositionStruct2D*>data[i * width + 1]
            x, y = position.x, position.y + one.foot
            one.x, one.y = x, y
            dx, dy = goal_x - x, goal_y - y
            far = sqrtf(dx * dx + dy * dy)
            sign[0] = sign[1] = 0
            one.arrived = far <= stop + one.radius + 1
            one.lost = signs.far[signs.row(y) * signs.columns
                                 + signs.column(x)] == -1
            if one.arrived:
                arrived += 1
            elif one.on:
                # Straight, if the whole body fits
                side_x = -dy / far * one.radius * .95
                side_y = dx / far * one.radius * .95
                if (signs.sees(x + side_x, y + side_y,
                               goal_x + side_x, goal_y + side_y)
                        and signs.sees(x - side_x, y - side_y,
                                       goal_x - side_x, goal_y - side_y)):
                    # Slower at the end, so nobody runs past it
                    push = min(1., far / (one.speed * .1 + .001))
                    sign[0], sign[1] = dx / far * push, dy / far * push
                else:
                    signs.read(x, y, sign)
            if has_physics:
                self.push_body(one, sign[0] * one.speed, sign[1] * one.speed,
                               dt)
                continue
            turn = min(1., one.grip * dt)
            one.vx += (sign[0] * one.speed - one.vx) * turn
            one.vy += (sign[1] * one.speed - one.vy) * turn
            one.x += one.vx * dt
            one.y += one.vy * dt
        self.arrived = arrived
        if has_physics:
            # The physics moves them, and lets them bump into each other
            return
        # Who is on which square?
        memset(self.first, 255, signs.columns * signs.rows * sizeof(int))
        for i in range(count):
            one = <PathStruct*>data[i * width]
            if one == NULL:
                continue
            here = (signs.row(one.y) * signs.columns + signs.column(one.x))
            one.next = self.first[here]
            self.first[here] = i
        # Nobody stands on somebody else
        for i in range(count):
            one = <PathStruct*>data[i * width]
            if one == NULL:
                continue
            column, row = signs.column(one.x), signs.row(one.y)
            for k in range(9):
                if (column + k % 3 - 1 < 0 or column + k % 3 > signs.columns
                        or row + k / 3 - 1 < 0 or row + k / 3 > signs.rows):
                    continue
                j = self.first[(row + k / 3 - 1) * signs.columns
                               + column + k % 3 - 1]
                while j != -1:
                    other = <PathStruct*>data[j * width]
                    if j > i:
                        dx, dy = other.x - one.x, other.y - one.y
                        room = one.radius + other.radius
                        far = dx * dx + dy * dy
                        if far < room * room:
                            far = sqrtf(far)
                            if far < .01:
                                # On the same place: everybody goes somewhere
                                # else
                                dx, dy = (i % 7) - 3.1, (j % 5) - 2.1
                                far = sqrtf(dx * dx + dy * dy)
                                push = room * .1 / far
                            else:
                                push = (room - far) * .3 / far
                            one.x -= dx * push
                            one.y -= dy * push
                            other.x += dx * push
                            other.y += dy * push
                    j = other.next
        for i in range(count):
            one = <PathStruct*>data[i * width]
            if one == NULL:
                continue
            position = <PositionStruct2D*>data[i * width + 1]
            self.stay_out(one, position.x, position.y + one.foot, dt)
            position.x, position.y = one.x, one.y - one.foot


Factory.register('PathSystem', cls=PathSystem)
