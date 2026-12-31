from math import cos, hypot, pi, sin
from os.path import abspath, dirname, join
from random import Random

import kivent_core
import kivent_lighting
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.animation import Animation
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import ListProperty, NumericProperty
from kivy.uix.widget import Widget

EXAMPLES = dirname(dirname(abspath(__file__)))
PICTURES = join(EXAMPLES, '19_gem_forest', 'assets', 'forest.atlas')
WALL = join(dirname(abspath(__file__)), 'assets', 'wall.png')
NIGHT = (.15, .17, .32)
# The color of the sky at each hour. Between two hours, it slowly changes.
SKY = ((0, NIGHT), (5, NIGHT), (6.5, (1, .74, .66)), (9, (1, 1, 1)),
       (15, (1, 1, 1)), (17.5, (1, .66, .4)), (19.5, NIGHT), (24, NIGHT))
NOON, EVENING, MORNING = 12, 20, 5

LANTERN = {'radius': 260, 'color': (255, 190, 110), 'strength': 1.3,
           'flicker': .12, 'glow': .1, 'shadows': True, 'height': 70}
GHOST_LIGHT = {'radius': 120, 'color': (150, 255, 190), 'strength': .8,
               'flicker': .3, 'glow': .12, 'shadows': True}
FIREFLY = {'radius': 26, 'color': (255, 240, 120), 'strength': 1.2,
           'flicker': .9, 'glow': 1}

# Where a thing stands on the ground, seen from the middle of its picture, and
# how wide it is there
SHADOWS = {
    'tree1': {'foot': -56, 'base': .15}, 'tree2': {'foot': -56, 'base': .15},
    'bush': {'foot': -18, 'base': .6}, 'stone': {'foot': -14, 'base': .8},
    'down1': {'foot': -44, 'base': .5}, 'wall': {}}

# Two pieces of an old wall, with a gate between them
WALLS = ((830, 880), (1090, 880))


class Walker(GameSystem):
    def update(self, dt):
        self.gameworld.parent.move(dt)


Factory.register('Walker', cls=Walker)


class Night(Widget):
    hour = NumericProperty(EVENING)
    sky = ListProperty(NIGHT)
    sun = ListProperty([1, 1])
    sun_length = NumericProperty(2)
    hero = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'walker', 'camera', 'ground',
             'renderer', 'shadow', 'blocker', 'light'], callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'shadow', 'renderer', 'light'])
        self.gameworld.state = 'main'
        self.make_forest()

    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(PICTURES, mag_filter='nearest')
        pictures['wall'] = texture_manager.load_image(WALL, 'nearest')
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, picture, count in (
                ('stand', 'down', 1), ('walk', 'down', 4),
                ('ghost', 'ghost', 4)):
            world.animation_manager.load_animation(name, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}',
                 'duration': 120} for n in range(1, count + 1)])

    def make(self, picture, x, y, animation=None, light=None):
        box = {'position': (x, y),
               'renderer': {'texture': picture, 'model_key': picture}}
        if animation:
            box['animation'] = {'name': animation, 'loop': True}
        if light:
            box['light'] = light
        if picture == 'wall':
            box['blocker'] = {'width': 192, 'height': 90, 'front': 66}
        if picture in SHADOWS:
            box['shadow'] = SHADOWS[picture]
        entity_id = self.gameworld.init_entity(box, list(box))
        return self.gameworld.entities[entity_id]

    def make_forest(self):
        lucky = Random(5)
        for x in range(240, 1920, 480):
            for y in range(240, 1440, 480):
                self.gameworld.init_entity({
                    'position': (x, y),
                    'ground': {'texture': 'grass', 'model_key': 'grass'},
                }, ['position', 'ground'])
        for x in range(100, 1900, 190):
            for y in range(100, 1400, 210):
                x2, y2 = x + lucky.randrange(90), y + lucky.randrange(90)
                by_the_wall = abs(x2 - 960) < 300 and abs(y2 - 860) < 110
                if hypot(x2 - 960, y2 - 700) > 170 and not by_the_wall:
                    self.make(lucky.choice((
                        'tree1', 'tree2', 'bush', 'stone')), x2, y2)
        for x, y in WALLS:
            self.make('wall', x, y)
        self.flying = []
        for _ in range(70):
            x, y = lucky.randrange(100, 1800), lucky.randrange(100, 1350)
            firefly = self.gameworld.init_entity(
                {'position': (x, y), 'light': FIREFLY}, ['position', 'light'])
            self.flying.append(
                (self.gameworld.entities[firefly].position, x, y, .9, 45))
        for _ in range(7):
            x, y = lucky.randrange(200, 1700), lucky.randrange(200, 1250)
            ghost = self.make('ghost1', x, y, 'ghost', GHOST_LIGHT)
            self.flying.append((ghost.position, x, y, .5, 150))
        self.hero = self.make('down1', 960, 700, 'stand', LANTERN)
        self.goal = (960, 700)
        self.time = 0
        self.ids.camera.entity_to_focus = self.hero.entity_id
        self.ids.camera.look_at((960, 700))

    def move(self, dt):
        if self.hero is None:
            return
        self.time += dt
        for number, (place, x, y, speed, far) in enumerate(self.flying):
            turn = self.time * speed + number
            place.pos = (x + far * cos(turn), y + far * .6 * sin(turn))
        place = self.hero.position
        far_x, far_y = self.goal[0] - place.x, self.goal[1] - place.y
        far = hypot(far_x, far_y)
        name = 'walk' if far > 5 else 'stand'
        if name != self.hero.animation.animation:
            self.hero.animation.animation = name
        if far > 5:
            step = 220 * dt / far
            place.pos = (place.x + far_x * step, place.y + far_y * step)

    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        self.goal = self.ids.camera.convert_from_screen_to_world(touch.pos)
        return True

    def switch_lantern(self):
        self.hero.light.on = not self.hero.light.on

    def change_time(self):
        """Goes on to the next noon, or to the evening. Never backwards."""
        Animation.cancel_all(self, 'hour')
        if self.hour == EVENING:
            # The rest of the night looks the same, so nobody has to wait
            self.hour = MORNING
        goal = NOON if self.hour < NOON else EVENING
        Animation(hour=goal, d=goal - self.hour).start(self)

    def on_hour(self, instance, hour):
        for (start, old), (end, new) in zip(SKY, SKY[1:]):
            if start <= hour <= end:
                part = (hour - start) / (end - start)
                self.sky = [a + (b - a) * part for a, b in zip(old, new)]
        # It rises at 6 on the right, and it sets at 18 on the left
        turn = pi * (min(18, max(6, hour)) - 6) / 12
        self.sun = -cos(turn), 1 - 2 * sin(turn)
        self.sun_length = 2 - 1.5 * sin(turn)


class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.09, .31, .27, 1)
        return Night()


if __name__ == '__main__':
    YourAppNameApp().run()
