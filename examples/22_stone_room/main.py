from math import hypot
from os.path import abspath, dirname, join

import kivent_core
import kivent_lighting
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import NumericProperty
from kivy.uix.widget import Widget

HERE = dirname(abspath(__file__))
ROOM = join(HERE, 'assets', 'room.atlas')
FOREST = join(dirname(HERE), '19_gem_forest', 'assets', 'forest.atlas')

FIRE = {'radius': 430, 'color': (255, 190, 110), 'flicker': .1, 'glow': .12,
        'shadows': True, 'offset': (0, -20)}
TORCH = {'radius': 210, 'color': (255, 190, 110), 'strength': .8,
         'flicker': .15, 'glow': .15, 'shadows': True, 'offset': (0, -22)}


class Walker(GameSystem):
    def update(self, dt):
        self.gameworld.parent.move(dt)


Factory.register('Walker', cls=Walker)


class Room(Widget):
    softness = NumericProperty(1)
    hero = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'walker', 'camera', 'ground', 'color',
             'lit', 'light', 'color_renderer', 'shadow', 'blocker'],
            callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'shadow', 'color_renderer', 'light'])
        self.gameworld.state = 'main'
        self.build_room()

    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(ROOM, mag_filter='nearest')
        pictures.update(
            texture_manager.load_atlas(FOREST, mag_filter='nearest'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, picture, count in (
                ('stand', 'down', 1), ('walk', 'down', 4),
                ('burn', 'fire', 3)):
            world.animation_manager.load_animation(name, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}',
                 'duration': 120} for n in range(1, count + 1)])

    def make(self, picture, x, y, **more):
        box = {'position': (x, y), 'color': (255, 255, 255, 255),
               'color_renderer': {'texture': picture, 'model_key': picture}}
        box.update(more)
        entity_id = self.gameworld.init_entity(box, list(box))
        return self.gameworld.entities[entity_id]

    def build_room(self):
        self.gameworld.init_entity({
            'position': (500, 330),
            'ground': {'texture': 'floor', 'model_key': 'floor'},
        }, ['position', 'ground'])
        for x in (300, 700):
            for y in (130, 485):
                self.make('wall', x, y, lit={'foot': -60},
                          blocker={'width': 42, 'height': 138})
        for x in (395, 605):
            for y in (235, 430):
                self.make('pillar', x, y, lit={'foot': -45},
                          blocker={'width': 44, 'height': 100})
        self.make('bowl', 500, 330, lit={'foot': -30},
                  shadow={'foot': -30, 'base': .5})
        self.make('fire1', 500, 368, light=FIRE,
                  animation={'name': 'burn', 'loop': True})
        for x, y in ((90, 585), (910, 585), (300, 440), (700, 440)):
            self.make('torch', x, y, light=TORCH)
        self.hero = self.make(
            'down1', 200, 300, animation={'name': 'stand', 'loop': True},
            lit={'foot': -44}, shadow={'foot': -44, 'base': .5})
        self.goal = (200, 300)
        self.ids.camera.look_at((500, 330))

    def move(self, dt):
        if self.hero is None:
            return
        place = self.hero.position
        far_x, far_y = self.goal[0] - place.x, self.goal[1] - place.y
        far = hypot(far_x, far_y)
        name = 'walk' if far > 5 else 'stand'
        if name != self.hero.animation.animation:
            self.hero.animation.animation = name
        if far > 5:
            step = min(1, 200 * dt / far)
            place.pos = (place.x + far_x * step, place.y + far_y * step)

    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        x, y = self.ids.camera.convert_from_screen_to_world(touch.pos)
        self.goal = (min(930, max(70, x)), min(560, max(90, y)))
        return True

    def change_softness(self):
        self.softness = 0 if self.softness else 1

    def change_kind(self):
        shadow = self.hero.shadow
        shadow.kind = 'beam' if shadow.kind == 'shape' else 'shape'


class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.02, .02, .04, 1)
        return Room()


if __name__ == '__main__':
    YourAppNameApp().run()
