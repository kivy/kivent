"""The haunted forest, step 2"""
from os.path import abspath, dirname, join

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.uix.widget import Widget

ASSETS = join(dirname(abspath(__file__)), 'assets')


class Mover(GameSystem):
    """Moves things to the left."""

    def update(self, dt):
        for thing in self.components:
            if thing is None:
                continue
            place = self.gameworld.entities[thing.entity_id].position
            place.x -= thing.speed * dt
            if place.x < thing.end:
                place.x += thing.jump_back


Factory.register('Mover', cls=Mover)

Builder.load_string('''
#:import join os.path.join
#:import ASSETS __main__.ASSETS

<Game>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 1000}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        Mover:
            system_id: 'mover'
            gameworld: gameworld
            zones: ['general']
            updateable: True
        GameView:
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 480 / max(1, root.height)  # always 480 high
            do_scroll: False
            render_system_order: ['scenery']
        Renderer:
            system_id: 'scenery'
            system_names: ['scenery', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, 'position.glsl')
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
''')


class Game(Widget):
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld([
            'position', 'mover', 'camera', 'scenery'], callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery'])
        self.gameworld.state = 'main'
        self.make_forest()

    def load_pictures(self):
        pictures = texture_manager.load_atlas(join(ASSETS, 'scenery.atlas'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            self.gameworld.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)

    def make_forest(self):
        # name, how wide, how high up, and how fast
        for name, width, y, speed in (
                ('back', 704, 240, 30),
                ('middle', 704, 240, 90),
                ('ground', 768, 0, 260)):
            for n in range(4):  # side by side
                self.gameworld.init_entity({
                    'position': (width * (n + .5), y),
                    'scenery': {'texture': name, 'model_key': name},
                    'mover': {'speed': speed, 'end': -width / 2,
                              'jump_back': width * 4},
                }, ['position', 'scenery', 'mover'])


class HauntedForestApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    HauntedForestApp().run()
