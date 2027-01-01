from os.path import abspath, dirname, join

import kivent_core
import kivent_platformer
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import NumericProperty, StringProperty
from kivy.uix.widget import Widget

HERE = dirname(abspath(__file__))
FOREST = join(dirname(HERE), '18_haunted_forest', 'assets')
GEMS = join(dirname(HERE), '19_gem_forest', 'assets')

# The first line of the file is the sky, so we turn the lines around
with open(join(HERE, 'assets', 'level.txt')) as file:
    LEVEL = file.read().split()[::-1]
SQUARE = 48
WIDTH, HEIGHT = len(LEVEL[0]) * SQUARE, len(LEVEL) * SQUARE
KINDS = {'#': 'wall', '/': 'up', '\\': 'down', '=': 'plank'}
VIEW = 576

GIRL = {'speed': 270, 'jump_height': 152, 'width': 26, 'height': 66,
        'foot': -55}
KEYS = {276: 'left', 275: 'right', 274: 'down', 273: 'jump', 32: 'jump'}


class Rules(GameSystem):
    def update(self, dt):
        self.gameworld.parent.play(dt)


Factory.register('Rules', cls=Rules)


class Game(Widget):
    gems = NumericProperty(0)
    all_gems = NumericProperty(0)
    message = StringProperty('')
    girl = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'hero', 'rules', 'camera', 'scenery',
             'ground', 'renderer'], callback=self.start)

    def start(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery', 'ground', 'renderer'])
        self.gameworld.state = 'main'
        self.keys = set()
        Window.bind(on_key_down=self.on_key_down, on_key_up=self.on_key_up)
        self.load_pictures()
        for name, folder in ('jump', FOREST), ('ouch', FOREST), ('gem', GEMS):
            self.gameworld.sound_manager.load_sound(
                name, join(folder, f'{name}.wav'))
        self.build_level()

    def load_pictures(self):
        models = self.gameworld.model_manager
        for atlas in (join(FOREST, 'scenery.atlas'),
                      join(FOREST, 'actors.atlas'),
                      join(HERE, 'assets', 'tiles.atlas')):
            for name in texture_manager.load_atlas(
                    atlas, mag_filter='nearest'):
                width, height = texture_manager.get_size_by_name(name)
                if name in ('back', 'middle'):
                    width, height = width * 1.25, height * 1.25
                models.load_textured_rectangle(
                    'vertex_format_4f', width, height, name, name)
                models.load_textured_rectangle(
                    'vertex_format_4f', -width, height, name, f'{name}_left')
        for side in '', '_left':
            self.load_animation(f'stand{side}', ['attack1'], side)
            self.load_animation(
                f'run{side}', [f'run{n}' for n in range(1, 8)], side)
            self.load_animation(f'rise{side}', ['jump2'], side)
            self.load_animation(f'fall{side}', ['jump4'], side)
        self.load_animation('gem', [f'jewel{n}' for n in range(1, 5)])

    def load_animation(self, name, pictures, side=''):
        self.gameworld.animation_manager.load_animation(name, len(pictures), [
            {'texture': picture, 'model': f'{picture}{side}', 'duration': 80}
            for picture in pictures])

    def make(self, picture, x, y, renderer='renderer', **more):
        box = {'position': (x, y), **more,
               renderer: {'texture': picture, 'model_key': picture}}
        # An animation needs a picture that is already there
        order = sorted(box, key=lambda name: name == 'animation')
        entity_id = self.gameworld.init_entity(box, order)
        return self.gameworld.entities[entity_id]

    def build_level(self):
        self.scenery = [
            (self.make(name, 0, 0, 'scenery'), n, slow)
            for name, slow in (('back', .8), ('middle', .55))
            for n in range(4)]
        self.gem_places, self.gem_ids = [], {}
        for row, line in enumerate(LEVEL):
            for column, letter in enumerate(line):
                x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
                if letter in KINDS:
                    self.ids.hero.set_square(x, y, KINDS[letter])
                    picture = KINDS[letter]
                    if letter == '#':
                        above = LEVEL[row + 1][column]
                        picture = 'earth' if above in '#/\\' else 'turf'
                    self.make(picture, x, y, 'ground')
                elif letter == '*':
                    self.gem_places.append((x, y))
                elif letter == 'F':
                    self.flag = x
                    self.make('flag', x, y + SQUARE / 2, 'ground')
        self.all_gems = len(self.gem_places)
        self.girl = self.make(
            'attack1', 0, 0, hero=GIRL,
            animation={'name': 'stand', 'loop': True})
        self.jumps = 0
        self.eye = [0, VIEW / 2]
        self.again()

    def again(self):
        for gem in self.gem_ids:
            self.gameworld.remove_entity(gem)
        self.gem_ids = {}
        for place in self.gem_places:
            gem = self.make(
                'jewel1', *place, animation={'name': 'gem', 'loop': True})
            self.gem_ids[gem.entity_id] = place
        self.gems, self.message = 0, ''
        self.safe = 2.5 * SQUARE, 2 * SQUARE - GIRL['foot']
        self.back_to_safe()

    def back_to_safe(self):
        self.girl.position.pos = self.safe
        self.girl.hero.velocity = 0, 0

    def on_key_down(self, window, key, *more):
        self.keys.add(KEYS.get(key))

    def on_key_up(self, window, key, *more):
        self.keys.discard(KEYS.get(key))

    def wants(self, name):
        return name in self.keys or self.ids[name].state == 'down'

    def play(self, dt):
        if self.girl is None:
            return
        hero = self.girl.hero
        hero.go = self.wants('right') - self.wants('left')
        hero.jump = self.wants('jump')
        hero.down = self.wants('down')
        if hero.jumps != self.jumps:
            self.jumps = hero.jumps
            self.gameworld.sound_manager.play('jump', volume=.3)
        x, y = self.girl.position.pos
        self.remember_safe_place(x, y)
        if y < -150:
            self.gameworld.sound_manager.play('ouch', volume=.3)
            self.back_to_safe()
        self.take_gems(x, y)
        if abs(x - self.flag) < 30:
            self.message = f'You made it, with {self.gems} gems!'
        self.show(hero)
        self.look(x + hero.look * 90, y, dt)

    def remember_safe_place(self, x, y):
        hero, level = self.girl.hero, self.ids.hero
        below = y + GIRL['foot'] - 5
        if hero.on_ground and not hero.on_slope and all(
                level.is_wall(x + side, below) for side in (-40, 0, 40)):
            self.safe = x, y

    def take_gems(self, x, y):
        for gem, (gem_x, gem_y) in list(self.gem_ids.items()):
            if abs(gem_x - x) < 34 and abs(gem_y - y + 20) < 50:
                self.gameworld.remove_entity(gem)
                del self.gem_ids[gem]
                self.gems += 1
                self.gameworld.sound_manager.play('gem', volume=.3)

    def show(self, hero):
        right, up = hero.velocity
        if not hero.on_ground:
            name = 'rise' if up > 0 else 'fall'
        else:
            name = 'run' if abs(right) > 40 else 'stand'
        if hero.look < 0:
            name += '_left'
        if name != self.girl.animation.animation:
            self.girl.animation.animation = name

    def look(self, x, y, dt):
        wide = VIEW * self.width / self.height
        turn = min(1, 4 * dt)
        self.eye[0] += (x - self.eye[0]) * turn
        self.eye[1] += (max(VIEW / 2, y - 40) - self.eye[1]) * turn
        eye_x = max(wide / 2, min(WIDTH - wide / 2, self.eye[0]))
        eye_y = min(HEIGHT - VIEW / 2 + 60, self.eye[1])
        self.ids.camera.look_at((eye_x, eye_y))
        for thing, n, slow in self.scenery:
            begin = eye_x * slow
            first = (eye_x - wide / 2 - begin) // 880
            thing.position.pos = begin + (first + n + .5) * 880, eye_y + 10


class YourAppNameApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    YourAppNameApp().run()
