# cython: embedsignature=True
# cython: cdivision=True
"""
Heroes that run, jump, walk up slopes and stand on planks.

- **HeroSystem**: Knows the level, and moves everybody in it.
- **HeroComponent**: What the player wants, and what the hero does.

How it works: the level is cut into squares. Each one is empty, a wall, a slope
or a plank. The hero is a box. It moves in steps that are much smaller than a
square, first to the side and then up or down, and stops at what it hits. So
nobody gets through a wall, however fast they fall. It needs no physics.
"""
from cpython.mem cimport PyMem_Calloc, PyMem_Free
from libc.math cimport ceil, fabs, floor, sqrt
from libc.string cimport memset

from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)
from kivy.factory import Factory
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)

cdef enum:
    EMPTY, WALL, UP, DOWN, PLANK

KINDS = {None: EMPTY, 'wall': WALL, 'up': UP, 'down': DOWN, 'plank': PLANK}


cdef class HeroComponent(MemComponent):
    """What the player wants, and what the hero does."""

    @property
    def entity_id(self):
        """int: The entity of this component. Read only."""
        return (<HeroStruct*>self.pointer).entity_id

    @property
    def go(self):
        """float: Where to run. -1 is left, 1 is right, and 0 is stop. .5 is
        half as fast, which is good for a joystick."""
        return (<HeroStruct*>self.pointer).go

    @go.setter
    def go(self, double value):
        (<HeroStruct*>self.pointer).go = max(-1., min(1., value))

    @property
    def jump(self):
        """bool: If the jump button is down. The hero jumps when this gets
        True, and jumps higher the longer it stays True."""
        return bool((<HeroStruct*>self.pointer).jump)

    @jump.setter
    def jump(self, bint value):
        (<HeroStruct*>self.pointer).jump = value

    @property
    def down(self):
        """bool: If this is True, a jump goes down through a plank."""
        return bool((<HeroStruct*>self.pointer).down)

    @down.setter
    def down(self, bint value):
        (<HeroStruct*>self.pointer).down = value

    @property
    def speed(self):
        """float: How far it runs in a second."""
        return (<HeroStruct*>self.pointer).speed

    @speed.setter
    def speed(self, double value):
        (<HeroStruct*>self.pointer).speed = value

    @property
    def jump_height(self):
        """float: How high the highest jump is."""
        return (<HeroStruct*>self.pointer).jump_height

    @jump_height.setter
    def jump_height(self, double value):
        (<HeroStruct*>self.pointer).jump_height = value

    @property
    def velocity(self):
        """tuple: How far it moves in a second: to the right, and up. Set it
        to throw the hero, for example from a trampoline."""
        cdef HeroStruct* one = <HeroStruct*>self.pointer
        return one.vx, one.vy

    @velocity.setter
    def velocity(self, value):
        cdef HeroStruct* one = <HeroStruct*>self.pointer
        one.vx, one.vy = value
        if one.vy > 0:
            one.on_ground = one.on_slope = one.on_plank = False
            one.late = 0

    @property
    def on_ground(self):
        """bool: If it stands on something. Read only."""
        return bool((<HeroStruct*>self.pointer).on_ground)

    @property
    def on_slope(self):
        """bool: If it stands on a slope. Read only."""
        return bool((<HeroStruct*>self.pointer).on_slope)

    @property
    def on_plank(self):
        """bool: If it stands on a plank. Read only."""
        return bool((<HeroStruct*>self.pointer).on_plank)

    @property
    def jumps(self):
        """int: How often it has jumped. If it changes, play a sound. Read
        only."""
        return (<HeroStruct*>self.pointer).jumps

    @property
    def landed(self):
        """float: How fast it hit the ground the last time. Read only."""
        return (<HeroStruct*>self.pointer).landed

    @property
    def look(self):
        """int: 1 if it looks to the right, and -1 to the left. Read only."""
        return (<HeroStruct*>self.pointer).look


cdef class HeroSystem(StaticMemGameSystem):
    """
    Processing Depends On: HeroSystem, PositionSystem2D

    Moves everybody in it through a level of squares. They run to where **go**
    of their component says, and jump when **jump** gets True. This can be a
    player with buttons, or your code for an enemy.

    It writes the positions by itself, so its entities can't have physics.
    """
    system_id = StringProperty('hero')
    """The name of this system."""
    updateable = BooleanProperty(True)
    """Everybody moves in every update."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions."""
    system_names = ListProperty(['hero', 'position'])
    """The components it works with. Keep this order."""
    type_size = NumericProperty(sizeof(HeroStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(HeroComponent)
    """The class of the components."""
    square = NumericProperty(48.)
    """How big a square of the level is."""
    map_size = ListProperty([1000, 1000])
    """How big the level is. It starts at 0, 0. The left and the right side are
    walls. The hero can fall out below. A new size takes all squares away, and
    so does a new **square**."""
    gravity = NumericProperty(2100.)
    """How strong everybody is pulled down. More makes a jump shorter, but not
    lower."""
    forgiving = BooleanProperty(True)
    """Helps the player a bit. A jump still works a tiny moment after the edge,
    or if it came a bit too early. The hero slips around a corner that hits
    only a bit of the head, and gets pulled up if it misses an edge by a
    hair."""

    def __cinit__(self):
        self.tiles = NULL

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.bind(square=self.new_level, map_size=self.new_level)
        self.new_level()

    def __dealloc__(self):
        PyMem_Free(self.tiles)

    def new_level(self, *args):
        """Takes all squares away."""
        width, height = self.map_size
        if self.square <= 0 or width <= 0 or height <= 0:
            raise ValueError('square and map_size have to be more than 0')
        PyMem_Free(self.tiles)
        self.size = self.square
        self.columns = <int>ceil(width / self.size)
        self.rows = <int>ceil(height / self.size)
        self.tiles = <unsigned char*>PyMem_Calloc(self.columns * self.rows, 1)
        if self.tiles == NULL:
            self.columns = self.rows = 0
            raise MemoryError()

    def set_square(self, double x, double y, kind='wall'):
        """
        Says what is on the square at this place.

        Args:
            x (float): A place in this square.

            y (float): The same from below to above.

            kind (str): 'wall', 'up' for a slope that is higher at its right
            side, 'down' for one that is higher at its left side, 'plank' for
            something to stand on that you can jump through from below, or None
            for nothing.
        """
        if kind not in KINDS:
            raise ValueError(f'There is no {kind!r}, use one of {[*KINDS]}')
        cdef int column = <int>floor(x / self.size)
        cdef int row = <int>floor(y / self.size)
        if not (0 <= column < self.columns and 0 <= row < self.rows):
            raise ValueError(f'{x}, {y} is not in the level, see map_size')
        self.tiles[row * self.columns + column] = KINDS[kind]

    def walls_from_map(self, tile_map, layers, planks=()):
        """
        Makes the level as big as a map, and puts a wall on every tile of these
        layers. Everything else is taken away. Set slopes after this.

        Args:
            tile_map (TileMap): A map from the map_manager. Its tiles have to
            be squares, in straight rows.

            layers (list): The numbers of the layers with walls. The lowest
            layer is 0.

            planks (list): The numbers of the layers with planks.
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
        layers, planks = set(layers), set(planks)
        self.square = width
        self.map_size = columns * width, rows * height
        self.new_level()
        for column in range(columns):
            for row in range(rows):
                tile = tile_map.get_tile(column, row)
                if tile is None:
                    continue
                here = {part.layer for part in tile.layers}
                if here & layers or here & planks:
                    self.set_square(*tile_map.get_tile_position(column, row),
                                    'wall' if here & layers else 'plank')

    def is_wall(self, double x, double y):
        """If this place is inside of a wall or a slope. A plank is no
        wall."""
        cdef int column = <int>floor(x / self.size)
        cdef int row = <int>floor(y / self.size)
        cdef int kind = self.kind(column, row)
        x -= column * self.size
        y -= row * self.size
        return (kind == WALL or kind == UP and y < x
                or kind == DOWN and y < self.size - x)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'width' and 'height' are needed: how big the hero is.
            Take the body, and not the whole picture. The others are optional:

            'speed' (float): How far it runs in a second. Defaults to 260.

            'jump_height' (float): How high it jumps. Defaults to 150.

            'foot' (float): Where its feet are, seen from its position.
            Defaults to half of the height below it.
        """
        cdef HeroStruct* one = <HeroStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {
            'speed', 'jump_height', 'width', 'height', 'foot'}
        if unknown:
            raise ValueError(f'A hero has no {sorted(unknown)}')
        cdef double width = args['width'], height = args['height']
        if not 0 < width <= self.square or height <= 0:
            raise ValueError(f'width has to be more than 0, and not more than '
                             f'one square ({self.square:g})')
        memset(one, 0, sizeof(HeroStruct))
        one.entity_id = entity_id
        one.width = width
        one.height = height
        one.speed = args.get('speed', 260.)
        one.jump_height = args.get('jump_height', 150.)
        one.foot = args.get('foot', -height / 2)
        one.look = 1
        self.entity_components.add_entity(entity_id, zone)

    def remove_component(self, unsigned int component_index):
        """Takes a hero out of the level."""
        cdef HeroStruct* one = <HeroStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        self.entity_components.remove_entity(one.entity_id)
        super().remove_component(component_index)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef HeroStruct* one = <HeroStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        memset(one, 0, sizeof(HeroStruct))
        one.entity_id = -1

    cdef int kind(self, int column, int row) noexcept:
        """What is on this square"""
        if column < 0 or column >= self.columns:
            return WALL
        if row < 0 or row >= self.rows:
            return EMPTY
        return self.tiles[row * self.columns + column]

    def update(self, double dt):
        """
        Moves everybody.

        Args:
            dt (float): Time since the last update in seconds.
        """
        cdef void** data = <void**>self.entity_components.memory_block.data
        cdef unsigned int width = self.entity_components.count
        cdef int count = self.entity_components.memory_block.count
        cdef HeroStruct* one
        cdef PositionStruct2D* position
        cdef double gravity = self.gravity, pull, rate, up
        cdef bint forgiving = self.forgiving
        cdef int i, k, steps
        for i in range(count):
            one = <HeroStruct*>data[i * width]
            if one == NULL:
                continue
            position = <PositionStruct2D*>data[i * width + 1]
            one.x, one.feet = position.x, position.y + one.foot
            # It takes a moment to get fast, and longer in the air
            rate = one.speed / (.09 if one.on_ground else .16) * dt
            if one.go == 0 and one.on_ground:
                rate *= 1.6
            one.vx += max(-rate, min(rate, one.go * one.speed - one.vx))
            if one.go != 0:
                one.look = 1 if one.go > 0 else -1
            one.early -= dt
            one.drop -= dt
            if one.on_ground:
                one.late = .1 if forgiving else .001
            else:
                one.late -= dt
            if one.jump and not one.held:
                if one.down and one.on_plank:
                    one.drop = .18
                    one.on_ground = one.on_plank = False
                    one.late = 0
                else:
                    one.early = .12 if forgiving else .001
            one.held = one.jump
            if one.early > 0 and one.late > 0:
                one.vy = sqrt(2 * gravity * one.jump_height)
                one.on_ground = one.on_slope = one.on_plank = False
                one.late = one.early = 0
                one.jumps += 1
            # Falling is faster than rising, and a short tap is a small jump
            pull = gravity
            if one.vy < 0:
                pull *= 1.5
            elif one.vy > 0 and not one.jump:
                pull *= 2.6
            up = one.vy
            one.vy = max(-950., one.vy - pull * dt)
            up = (up + one.vy) / 2
            steps = max(1, <int>ceil(max(fabs(one.vx), fabs(up)) * dt / 8))
            for k in range(steps):
                self.across(one, one.vx * dt / steps)
                # Did the ground come up below the feet?
                one.feet = max(one.feet, self.line(one))
                if up > 0:
                    if not self.rise(one, up * dt / steps):
                        up = 0
                elif self.fall(one, up * dt / steps,
                               fabs(one.vx) * dt / steps):
                    up = 0
            position.x, position.y = one.x, one.feet - one.foot

    cdef double line(self, HeroStruct* one) noexcept:
        """How high the slope below the middle is, or very low if there is
        none"""
        cdef double size = self.size
        cdef int middle = <int>floor(one.x / size)
        cdef int row = <int>floor(one.feet / size), kind
        if (self.kind(middle, row) == WALL
                and (row + 1) * size - one.feet <= one.width / 2 + 4):
            row += 1
            kind = self.kind(middle, row)
            if kind == EMPTY or kind == PLANK:
                return row * size
        kind = self.kind(middle, row)
        if kind == UP:
            return row * size + one.x - middle * size
        if kind == DOWN:
            return (row + 1) * size - (one.x - middle * size)
        return -1e9

    cdef void across(self, HeroStruct* one, double dx) noexcept:
        """To the side, until a wall stops it"""
        if dx == 0:
            return
        cdef double half = one.width / 2, size = self.size
        cdef int side = 1 if dx > 0 else -1
        cdef double edge = one.x + side * half
        cdef int before = <int>floor(edge / size)
        cdef int column = <int>floor((edge + dx) / size)
        cdef int row, kind
        # On a slope, the ground at its top is no wall
        cdef double tolerance = half + 4
        if not one.on_slope and one.feet >= self.line(one) + 6:
            # Missed an edge by a hair? Then the hero gets pulled up.
            tolerance = 6 if self.forgiving and one.vy <= 0 else 1.5
        if column != before:
            for row in range(
                    <int>floor((one.feet + tolerance) / size),
                    <int>floor((one.feet + one.height - .005) / size) + 1):
                kind = self.kind(column, row)
                if (kind == WALL or kind == UP and side < 0
                        or kind == DOWN and side > 0):
                    one.vx = 0
                    if side > 0:
                        one.x = column * size - half - .01
                    else:
                        one.x = (column + 1) * size + half + .01
                    return
            row = <int>floor(one.feet / size)
            if tolerance < half and self.kind(column, row) == WALL:
                one.feet = (row + 1) * size
        one.x += dx

    cdef bint rise(self, HeroStruct* one, double dy) noexcept:
        """Up, until the head hits something. False if it did."""
        cdef double half = one.width / 2, size = self.size
        cdef double head = one.feet + one.height
        cdef int row = <int>floor((head + dy) / size), column, kind
        cdef int left = <int>floor((one.x - half) / size)
        cdef int right = <int>floor((one.x + half) / size)
        cdef bint hit = False
        if row > <int>floor((head - .005) / size):
            for column in range(left, right + 1):
                kind = self.kind(column, row)
                if kind != EMPTY and kind != PLANK:
                    hit = True
            if hit and self.forgiving and left != right:
                # Only a corner? Then slip around it.
                if (self.kind(left, row) == EMPTY
                        and one.x + half - right * size < 12):
                    one.x = right * size - half - .01
                    hit = False
                elif (self.kind(right, row) == EMPTY
                        and right * size - (one.x - half) < 12):
                    one.x = right * size + half + .01
                    hit = False
            if hit:
                one.feet = row * size - one.height - .01
                one.vy = 0
                return False
        one.feet += dy
        return True

    cdef bint fall(self, HeroStruct* one, double dy, double dx) noexcept:
        """Down, or along the ground. True if it stands."""
        cdef double half = one.width / 2, size = self.size
        cdef double after = one.feet + dy, best = -1e9, top, above, below
        # Whoever walks follows the ground, down a slope and up again
        cdef double snap = half + 4 if one.on_ground else 0
        cdef double climb = dx + 4
        cdef int middle = <int>floor(one.x / size)
        cdef int column, row, kind
        cdef bint slope = False, plank = False
        cdef int high = <int>floor((one.feet + climb) / size)
        cdef int low = <int>floor((after - snap) / size) - 1
        for row in range(high, low - 1, -1):
            kind = self.kind(middle, row)
            if kind != UP and kind != DOWN:
                continue
            top = one.x - middle * size
            top = row * size + (top if kind == UP else size - top)
            if one.feet >= top - climb and top >= after - snap:
                best, slope = top, True
                break
        if not slope:
            for row in range(high, low - 1, -1):
                top = (row + 1) * size
                for column in range(<int>floor((one.x - half) / size),
                                    <int>floor((one.x + half) / size) + 1):
                    kind = self.kind(column, row)
                    if kind != WALL and (kind != PLANK or one.drop > 0):
                        continue
                    above, below = 1.5, 0
                    if column == middle:
                        if one.on_slope:
                            above = climb
                        if one.on_ground:
                            below = dx + 3
                    if (one.feet >= top - above and top >= after - below
                            and top > best):
                        best, plank = top, kind == PLANK
        if best == -1e9:
            one.feet = after
            one.on_ground = one.on_slope = one.on_plank = False
            return False
        if not one.on_ground:
            one.landed = -one.vy
        one.feet = best
        one.vy = 0
        one.on_ground, one.on_slope, one.on_plank = True, slope, plank
        return True


Factory.register('HeroSystem', cls=HeroSystem)
