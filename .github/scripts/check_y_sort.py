"""Check that y_sort draws whoever stands lower in front.

Draws overlapping squares in a window and reads the colors back.
"""
import os
import pathlib
import tempfile

os.environ.setdefault('KIVY_NO_ARGS', '1')

from kivy.config import Config

Config.set('graphics', 'width', 400)
Config.set('graphics', 'height', 400)

from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics.opengl import GL_RGBA, GL_UNSIGNED_BYTE, glReadPixels
from kivy.graphics.texture import Texture
from kivy.lang import Builder
from kivy.uix.widget import Widget
import kivent_core
from kivent_core.managers.resource_managers import texture_manager

SHADER = pathlib.Path(__file__).parents[2] / (
    'examples/assets/glsl/positionshader.glsl')
COLORS = {'red': (255, 0, 0), 'green': (0, 255, 0), 'blue': (0, 0, 255)}

KV = f'''
<Game>:
    gameworld: gameworld
    renderer: renderer
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 20*1024
        zones: {{'general': 2000}}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        Renderer:
            id: renderer
            gameworld: gameworld
            zones: ['general']
            y_sort: True
            # So small that 50 squares don't fit in one batch
            size_of_batches: 2
            max_batches: 60
            shader_source: {str(SHADER)!r}
    GameScreenManager:
        id: screens
        gameworld: gameworld
        GameScreen:
            name: 'main'
'''


class Game(Widget):

    def on_kv_post(self, base_widget):
        self.checks = 0
        self.gameworld.init_gameworld(
            ['position', 'renderer'], callback=self.start)

    def start(self):
        self.gameworld.add_state(
            'main', systems_added=['renderer'], systems_unpaused=['renderer'],
            screenmanager_screen='main')
        self.gameworld.state = 'main'
        # Every color is its own picture file, so its own batch
        with tempfile.TemporaryDirectory() as folder:
            for name, color in COLORS.items():
                texture = Texture.create(size=(8, 8))
                texture.blit_buffer(bytes((*color, 255)) * 64, colorfmt='rgba')
                path = os.path.join(folder, f'{name}.png')
                texture.save(path)
                texture_manager.load_image(path)
        for name in COLORS:
            for size in (100, 200):
                self.gameworld.model_manager.load_textured_rectangle(
                    'vertex_format_4f', 100, size, name, f'{name}{size}')
        Clock.schedule_once(self.run, .5)

    def square(self, color, y, size=100, **options):
        entity_id = self.gameworld.init_entity({
            'position': (200, y),
            'renderer': {
                'texture': color, 'model_key': f'{color}{size}', **options},
        }, ['position', 'renderer'])
        return self.gameworld.entities[entity_id]

    def expect(self, color, y, what):
        """The pixel at this height has to have this color."""
        self.renderer._update(0)
        Window.dispatch('on_draw')
        found = tuple(glReadPixels(
            200, y, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE)[:3])
        assert found == COLORS[color], f'{what}: expected {color}, got {found}'
        self.checks += 1

    def run(self, dt):
        low = self.square('red', 150)
        high = self.square('green', 200)
        self.expect('red', 175, 'the lower one is in front')

        low.position.y, high.position.y = 200, 150
        self.expect('green', 175, 'after they changed places')

        high.renderer.sort_offset = 60
        self.expect('red', 175, 'with a sort_offset')
        high.renderer.sort_offset = 0

        tall = self.square('blue', 190, size=200)
        self.expect('blue', 175, 'the lowest point counts, not the center')

        self.gameworld.remove_entity(tall.entity_id)
        self.expect('green', 175, 'after the one in front was removed')

        front = self.square('blue', 210, sort_offset=-500)
        self.expect('blue', 175, 'a sort_offset from the start')
        front.renderer.render = False
        self.expect('green', 175, 'hidden')
        self.gameworld.remove_entity(front.entity_id)

        colors = list(COLORS)
        many = [self.square(colors[i % 3], 100 + i) for i in range(150)]
        self.expect('red', 145, 'with many batches')
        for i, entity in enumerate(many):
            entity.position.y = 249 - i
        self.expect(colors[149 % 3], 145, 'many batches, turned around')
        for entity in many[1::2]:
            self.gameworld.remove_entity(entity.entity_id)
        self.expect(colors[148 % 3], 145, 'every second one removed')
        App.get_running_app().stop()


class YSortApp(App):

    def build(self):
        Builder.load_string(KV)
        self.game = Game()
        return self.game


if __name__ == '__main__':
    app = YSortApp()
    app.run()
    assert app.game.checks == 10, f'only {app.game.checks} checks ran'
    print('y_sort: 10 checks passed')
