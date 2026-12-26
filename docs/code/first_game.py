from random import randint

import kivent_core
import kivent_cymunk
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.lang import Builder
from kivy.uix.widget import Widget

# 1. Load the pictures
texture_manager.load_atlas('assets/background_objects.atlas')

# 2. Describe the game world and its systems
Builder.load_string('''
<Game>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024  # KiB of memory for the game
        zones: {'general': 1000}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        RotateSystem2D:
            gameworld: gameworld
            zones: ['general']
        RotateRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionrotateshader.glsl'
        CymunkPhysics:
            gameworld: gameworld
            zones: ['general']
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
    Label:
        text: 'Tap to add an asteroid'
        size: root.width, 80
''')


class Game(Widget):
    # 3. Start the systems, then call start_game
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'],
            callback=self.start_game)

    def start_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['rotate_renderer'])
        self.gameworld.state = 'main'

    # 4. Add an asteroid: one entity made of four components
    def on_touch_down(self, touch):
        circle = {
            'shape_type': 'circle', 'collision_type': 1,
            'elasticity': 0.8, 'friction': 0.5,
            'shape_info': {'inner_radius': 0, 'outer_radius': 40,
                           'mass': 10, 'offset': (0, 0)}}
        components = {
            'position': touch.pos,
            'rotate': 0,
            'rotate_renderer': {'texture': 'asteroid1', 'size': (90, 90)},
            'cymunk_physics': {
                'main_shape': 'circle', 'col_shapes': [circle], 'mass': 10,
                'position': touch.pos, 'angle': 0, 'angular_velocity': 1,
                'velocity': (randint(-200, 200), randint(-200, 200))}}
        self.gameworld.init_entity(
            components,
            ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'])


class FirstGameApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    FirstGameApp().run()
