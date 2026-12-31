from math import atan2, hypot
from os.path import abspath, dirname, join
from random import choice, uniform

import kivent_core
import kivent_paths
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.factory import Factory
from kivy.properties import BooleanProperty, NumericProperty
from kivy.uix.widget import Widget

HERE = dirname(abspath(__file__))
FOREST = join(dirname(HERE), '19_gem_forest', 'assets', 'forest.atlas')
SIGN = join(HERE, 'assets', 'sign.png')

# x is a hedge, and G is where the girl starts
GARDEN = '''
xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
x............xx..............x
x..xxxx..xx......xx..xxxxx...x
x..x......x..xx..x.......x...x
x..x..xx..x...x..x..xxx..x...x
x.....x...xx..x.....x........x
xxx..xx.......x..xx.x..xx.xx.x
x.......xxx......x.....x...x.x
x..xx.....x..xx..x..xx.x.x.x.x
x...x.xx.....x......x....x...x
x.x.x..x..x....G..x...xxxx.x.x
x.x.xx.x..x..xx..xx.x......x.x
x.x........x..x.....x..xx..x.x
x.xxx..xx..x..x..xx.x...x....x
x......x.........x..xx..x.xx.x
x..xx..x..xxx..x.....x....x..x
x...x.......x..xx..x.x.xx.x..x
x.x.xxxx.x..x......x....x....x
x........x.....xx....x.......x
xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
'''.split()
ROWS, COLUMNS = len(GARDEN), len(GARDEN[0])
SQUARE = 48
WIDTH, HEIGHT = COLUMNS * SQUARE, ROWS * SQUARE

GIRL = {'speed': 170, 'radius': 14, 'foot': -44}
GHOST = {'radius': 13, 'foot': -16}


class Rules(GameSystem):
    def update(self, dt):
        self.gameworld.parent.play(dt)


Factory.register('Rules', cls=Rules)


class Garden(Widget):
    time = NumericProperty(0)
    best = NumericProperty(0)
    count = NumericProperty(0)
    planting = BooleanProperty(False)
    show_signs = BooleanProperty(False)
    girl = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'rotate', 'animation', 'girl_path', 'ghost_path',
             'rules', 'camera', 'ground', 'signs', 'renderer'],
            callback=self.start)

    def start(self):
        self.girl_path = self.ids.girl_path
        self.ghost_path = self.ids.ghost_path
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'signs', 'renderer'])
        self.gameworld.state = 'main'
        self.load_pictures()
        self.build_garden()
        self.ids.camera.fbind('camera_scale', self.look_at_garden)
        self.look_at_garden()

    def load_pictures(self):
        world = self.gameworld
        texture_manager.load_image(SIGN)
        pictures = texture_manager.load_atlas(FOREST, mag_filter='nearest')
        for name in [*pictures, 'sign']:
            width, height = texture_manager.get_size_by_name(name)
            if name.startswith('ghost'):
                width, height = width / 2, height / 2
            elif name == 'bush':
                width, height = width * 1.2, height * 1.2
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, picture, count in (
                ('stand', 'down', 1), ('down', 'down', 4), ('up', 'up', 4),
                ('side', 'side', 4), ('float', 'ghost', 4)):
            world.animation_manager.load_animation(name, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}',
                 'duration': 120} for n in range(1, count + 1)])

    def make(self, picture, x, y, renderer='renderer', **more):
        box = {'position': (x, y), **more,
               renderer: {'texture': picture, 'model_key': picture}}
        # An animation needs a picture that is already there
        order = sorted(box, key=lambda name: name == 'animation')
        entity_id = self.gameworld.init_entity(box, order)
        return self.gameworld.entities[entity_id]

    def build_garden(self):
        for x in range(240, WIDTH + 240, 480):
            for y in range(240, HEIGHT + 240, 480):
                self.make('grass', x, y, 'ground')
        self.hedges, self.free, self.signs, self.ghosts = {}, set(), [], []
        for row, line in enumerate(reversed(GARDEN)):
            for column, letter in enumerate(line):
                x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
                self.signs.append(self.make('sign', x, y, 'signs', rotate=0))
                self.free.add((column, row))
                if letter == 'x':
                    self.plant(column, row)
                elif letter == 'G':
                    self.girl_path.goal = x, y
        x, y = self.girl_path.goal
        self.girl = self.make(
            'down1', x, y - GIRL['foot'], girl_path=GIRL,
            animation={'name': 'stand', 'loop': True})
        self.ghost_path.target = self.girl.entity_id
        self.ghost_path.target_foot = GIRL['foot']
        self.ghost_path.fbind('written', self.turn_signs)
        self.add_ghosts(20)
        self.turn_signs()

    def plant(self, column, row):
        x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
        wall = (column, row) in self.free
        if wall:
            self.free.remove((column, row))
            self.hedges[column, row] = self.make('bush', x, y).entity_id
        else:
            self.free.add((column, row))
            self.gameworld.remove_entity(self.hedges.pop((column, row)))
        for path in self.girl_path, self.ghost_path:
            path.set_wall(x, y, wall)

    def far_away(self):
        girl_x, girl_y = self.girl_path.goal
        far = []
        for column, row in self.free:
            x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
            if hypot(x - girl_x, y - girl_y) > 9 * SQUARE:
                far.append((x, y - GHOST['foot']))
        return far

    def add_ghosts(self, count):
        places = self.far_away()
        for _ in range(count):
            ghost = self.make(
                'ghost1', *choice(places),
                ghost_path={'speed': uniform(55, 95), **GHOST},
                animation={'name': 'float', 'loop': True})
            self.ghosts.append(ghost.entity_id)
        self.count = len(self.ghosts)

    def remove_ghosts(self, count):
        for _ in range(min(count, len(self.ghosts))):
            self.gameworld.remove_entity(self.ghosts.pop())
        self.count = len(self.ghosts)

    def play(self, dt):
        if self.girl is None:
            return
        self.time += dt
        if self.ghost_path.arrived and self.time > 1:
            self.caught()
        right, up = self.girl.girl_path.velocity
        if hypot(right, up) < 20:
            name = 'stand'
        elif abs(up) > abs(right):
            name = 'up' if up > 0 else 'down'
        else:
            name = 'side'
        if name != self.girl.animation.animation:
            self.girl.animation.animation = name

    def caught(self):
        self.best = max(self.best, self.time)
        self.time = 0
        places = self.far_away()
        for ghost in self.ghosts:
            self.gameworld.entities[ghost].position.pos = choice(places)

    def on_show_signs(self, instance, value):
        self.turn_signs()

    def turn_signs(self, *args):
        for sign in self.signs:
            way = self.ghost_path.sign_at(*sign.position.pos)
            sign.signs.render = self.show_signs and way not in (None, (0, 0))
            if way is not None:
                sign.rotate.r = atan2(way[1], way[0])

    def look_at_garden(self, *args):
        camera = self.ids.camera
        lower = (self.ids.buttons.height - self.ids.score.height) / 2
        camera.look_at((WIDTH / 2, HEIGHT / 2 - lower * camera.camera_scale))

    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        x, y = self.ids.camera.convert_from_screen_to_world(touch.pos)
        column, row = int(x // SQUARE), int(y // SQUARE)
        inside = 0 < column < COLUMNS - 1 and 0 < row < ROWS - 1
        if self.planting and inside:
            self.plant(column, row)
        elif (column, row) in self.free:
            self.girl_path.goal = x, y
        return True

    def on_touch_move(self, touch):
        return False if self.planting else self.on_touch_down(touch)


class YourAppNameApp(App):
    def build(self):
        return Garden()


if __name__ == '__main__':
    YourAppNameApp().run()
