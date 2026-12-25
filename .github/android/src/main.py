"""Load every KivEnt extension, then run a physics scene for a few seconds."""
import importlib
import traceback
from math import radians
from os.path import abspath, dirname, join
from random import choice, randint

HERE = dirname(abspath(__file__))
OBJECTS = 100


def report(message):
    print(f'KIVENT-TEST: {message}', flush=True)


def load_extensions():
    with open(join(HERE, 'extensions.txt')) as f:
        names = f.read().split()
    # Each package's __init__ imports its extensions in an order that works.
    for package in dict.fromkeys(name.split('.')[0] for name in names):
        importlib.import_module(package)
    for name in names:
        importlib.import_module(name)
    report(f'loaded {len(names)} extensions')


KV = '''
<TestGame>:
    gameworld: gameworld
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        zones: {'general': 20000}
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
        RotateSystem2D:
            system_id: 'rotate'
            gameworld: gameworld
            zones: ['general']
        RotateRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: root.shader
        CymunkPhysics:
            gameworld: gameworld
            zones: ['general']
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
        GameScreen:
            name: 'main'
'''


def run():
    import kivy
    report(f'running on Kivy {kivy.__version__}')
    load_extensions()

    from kivy.app import App
    from kivy.clock import Clock
    from kivy.core.window import Window
    from kivy.graphics.opengl import (
        GL_RGBA, GL_UNSIGNED_BYTE, glReadPixels)
    from kivy.lang import Builder
    from kivy.properties import ObjectProperty, StringProperty
    from kivy.uix.widget import Widget
    from kivent_core.managers.resource_managers import texture_manager

    texture_manager.load_atlas(
        join(HERE, 'assets', 'background_objects.atlas'))
    Builder.load_string(KV)

    class TestGame(Widget):
        gameworld = ObjectProperty(None)
        shader = StringProperty(
            join(HERE, 'assets', 'glsl', 'positionrotateshader.glsl'))

        def on_kv_post(self, *args):
            self.gameworld.init_gameworld(
                ['cymunk_physics', 'rotate_renderer', 'rotate', 'position'],
                callback=self.start)

        def start(self):
            self.gameworld.add_state(
                state_name='main', systems_added=['rotate_renderer'],
                systems_removed=[], systems_paused=[],
                systems_unpaused=['rotate_renderer'],
                screenmanager_screen='main')
            self.gameworld.state = 'main'
            self.ids_ = [self.create() for _ in range(OBJECTS)]
            self.before = self.positions()
            Clock.schedule_once(self.finish, 5)

        def create(self):
            pos = (randint(0, int(Window.width)), randint(0, int(Window.height)))
            shape = {
                'shape_type': 'circle', 'elasticity': .5, 'collision_type': 1,
                'friction': 1.0, 'shape_info': {
                    'inner_radius': 0, 'outer_radius': 20, 'mass': 50,
                    'offset': (0, 0)}}
            physics = {
                'main_shape': 'circle', 'position': pos, 'angle': 0,
                # Slow enough that most objects are still on screen at the end.
                'velocity': (choice((-10, 10)), choice((-10, 10))),
                'angular_velocity': radians(150), 'vel_limit': 250,
                'ang_vel_limit': radians(200), 'mass': 50,
                'col_shapes': [shape]}
            return self.gameworld.init_entity({
                'cymunk_physics': physics, 'position': pos, 'rotate': 0,
                'rotate_renderer': {
                    'texture': 'asteroid1', 'size': (45, 45), 'render': True},
            }, ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'])

        def positions(self):
            entities = self.gameworld.entities
            return [tuple(entities[i].position.pos) for i in self.ids_]

        def drawn_pixels(self):
            # Nothing but the objects is drawn, on a black background.
            Window.clear()
            Window.render_context.draw()
            width, height = Window.size
            data = glReadPixels(
                0, 0, int(width), int(height), GL_RGBA, GL_UNSIGNED_BYTE)
            return sum(
                any(data[i:i + 3]) for i in range(0, len(data), 4))

        def finish(self, dt):
            moved = sum(a != b for a, b in zip(self.before, self.positions()))
            report(f'{moved}/{OBJECTS} objects moved, '
                   f'{Clock.get_fps():.0f} fps')
            pixels = self.drawn_pixels()
            report(f'{pixels} pixels drawn')
            passed = moved == OBJECTS and pixels > 1000
            report('PASSED' if passed else 'FAILED')

    class KivEntTestApp(App):
        def build(self):
            return TestGame()

    KivEntTestApp().run()


try:
    run()
except Exception:
    report('FAILED')
    traceback.print_exc()
    raise
