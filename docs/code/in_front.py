import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.core.window import Window
from kivy.lang import Builder
from kivy.uix.widget import Widget

texture_manager.load_image('assets/in_front/tree.png')
texture_manager.load_image('assets/in_front/hero.png')
texture_manager.load_image('assets/in_front/monster.png')

texture_manager.load_atlas('assets/in_front/forest.atlas')

Builder.load_string('''
<Game>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 100}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        Renderer:
            system_id: 'files'
            system_names: ['files', 'position']
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
        Renderer:
            system_id: 'atlas'
            system_names: ['atlas', 'position']
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
        Renderer:
            system_id: 'sorted'
            system_names: ['sorted', 'position']
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionshader.glsl'
            y_sort: True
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
            ['position', 'files', 'atlas', 'sorted'], callback=self.start_game)

    def start_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['files', 'atlas', 'sorted'])
        self.gameworld.state = 'main'
        left, middle, right = self.width / 6, self.width / 2, self.width * 5 / 6
        self.draw_forest('files', '', left)
        self.draw_forest('atlas', 'forest_', middle)
        self.draw_forest('sorted', 'forest_', right)

    def draw_forest(self, renderer, prefix, x):
        y = self.height / 2
        self.draw(renderer, prefix + 'monster', x - 45, y - 70)
        self.draw(renderer, prefix + 'tree', x, y)
        self.draw(renderer, prefix + 'hero', x + 40, y - 60)
        self.draw(renderer, prefix + 'monster', x + 10, y + 65)

    def draw(self, renderer, picture, x, y):
        self.gameworld.init_entity(
            {'position': (x, y), renderer: {'texture': picture}},
            ['position', renderer])


class InFrontApp(App):
    def build(self):
        Window.clearcolor = (.1, .48, .33, 1)
        return Game()


if __name__ == '__main__':
    InFrontApp().run()
