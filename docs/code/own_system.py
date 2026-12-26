from math import sin
from random import randint, uniform

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.uix.widget import Widget

texture_manager.load_atlas('assets/background_objects.atlas')


class BounceSystem(GameSystem):
    """Moves things up and down."""

    def init_component(self, component_index, entity_id, zone, args):
        box = {'speed': 3, 'height': 60, 'time': 0}
        box.update(args)
        super().init_component(component_index, entity_id, zone, box)
        component = self.components[component_index]
        component.place = self.gameworld.entities[entity_id].position
        component.middle = component.place.y

    def update(self, dt):
        for component in self.components:
            if component is None:
                continue
            component.time += dt
            wave = sin(component.time * component.speed)
            component.place.y = component.middle + wave * component.height


Factory.register('BounceSystem', cls=BounceSystem)

Builder.load_string('''
<Game>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 1000}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        BounceSystem:
            system_id: 'bounce'
            gameworld: gameworld
            updateable: True
        Renderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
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
        self.gameworld.init_gameworld(
            ['position', 'bounce', 'renderer'], callback=self.start)

    def start(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['renderer'], systems_unpaused=['bounce'])
        self.gameworld.state = 'main'
        for x in range(50, int(self.width), 50):
            self.gameworld.init_entity(
                {
                    'position': (x, self.height / 2),
                    'bounce': {'speed': uniform(1, 5), 'height': randint(20, 200)},
                    'renderer': {'texture': 'asteroid1', 'size': (45, 45)},
                },
                ['position', 'bounce', 'renderer'])


class OwnSystemApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    OwnSystemApp().run()
