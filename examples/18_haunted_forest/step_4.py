"""The haunted forest, step 4"""
from os.path import abspath, dirname, join
from random import choice

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.uix.widget import Widget

ASSETS = join(dirname(abspath(__file__)), 'assets')

# Everything the heroine can meet: how high up it is, and how fast
MONSTERS = {
    'hound': (110, 420),
    'ghost': (150, 300),
    'skull': (126, 350),
}


class Mover(GameSystem):
    """Moves things to the left."""

    def update(self, dt):
        for thing in self.components:
            if thing is None:
                continue
            place = self.gameworld.entities[thing.entity_id].position
            place.x -= thing.speed * dt
            if place.x < thing.end:
                if thing.jump_back:
                    place.x += thing.jump_back
                else:
                    self.gameworld.remove_entity(thing.entity_id)


class Heroine(GameSystem):
    """Lets the heroine jump, and pulls her down again."""

    def update(self, dt):
        for heroine in self.components:
            if heroine is None:
                continue
            entity = self.gameworld.entities[heroine.entity_id]
            if entity.position.y > 126 or heroine.up > 0:
                entity.position.y += heroine.up * dt
                heroine.up -= 2200 * dt
                if entity.position.y <= 126:  # back on the ground
                    entity.position.y = 126
                    heroine.up = 0
                    entity.animation.animation = 'run'


class Monster(GameSystem):
    """Checks if a monster touches the heroine or her sword."""

    def update(self, dt):
        game = self.gameworld.parent
        heroine = self.gameworld.entities[game.heroine]
        for monster in self.components:
            if monster is None:
                continue
            place = self.gameworld.entities[monster.entity_id].position
            ahead = place.x - heroine.position.x
            above = abs(place.y - heroine.position.y)
            if abs(ahead) < 60 and above < 75:
                game.poof(monster.entity_id)


Factory.register('Mover', cls=Mover)
Factory.register('Heroine', cls=Heroine)
Factory.register('Monster', cls=Monster)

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
        Heroine:
            system_id: 'heroine'
            gameworld: gameworld
            zones: ['general']
            updateable: True
        Monster:
            system_id: 'monster'
            gameworld: gameworld
            zones: ['general']
            updateable: True
        AnimationSystem:
            gameworld: gameworld
            zones: ['general']
        GameView:
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 480 / max(1, root.height)  # always 480 high
            do_scroll: False
            render_system_order: ['renderer', 'scenery']  # the last is at the back
        Renderer:
            system_id: 'scenery'
            system_names: ['scenery', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, 'position.glsl')
        Renderer:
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
            'position', 'mover', 'heroine', 'monster', 'animation', 'camera',
            'scenery', 'renderer'], callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery', 'renderer'])
        self.gameworld.state = 'main'
        self.make_forest()
        self.make_heroine()
        Window.bind(on_key_down=self.on_key)
        Clock.schedule_interval(self.make_monster, 1.6)

    def load_pictures(self):
        pictures = texture_manager.load_atlas(join(ASSETS, 'scenery.atlas'))
        pictures |= texture_manager.load_atlas(join(ASSETS, 'actors.atlas'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            self.gameworld.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, count in (
                ('run', 7), ('jump', 4), ('hound', 5), ('ghost', 4),
                ('skull', 8), ('poof', 8)):
            self.gameworld.animation_manager.load_animation(name, count, [
                {'texture': f'{name}{n}', 'model': f'{name}{n}', 'duration': 80}
                for n in range(1, count + 1)])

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

    def make_actor(self, name, x, y, loop=True, **more):
        return self.gameworld.init_entity({
            'position': (x, y),
            'renderer': {'texture': f'{name}1', 'model_key': f'{name}1'},
            'animation': {'name': name, 'loop': loop},
            **more,
        }, ['position', 'renderer', 'animation', *more])

    def make_heroine(self):
        self.heroine = self.make_actor('run', 160, 126, heroine={'up': 0})

    def on_touch_down(self, touch):
        self.jump()

    def on_key(self, window, key, scancode, text, modifiers):
        if text == ' ':
            self.jump()

    def jump(self):
        entity = self.gameworld.entities[self.heroine]
        if entity.position.y == 126:  # only from the ground
            entity.heroine.up = 950
            entity.animation.animation = 'jump'

    def make_monster(self, dt):
        name = choice(list(MONSTERS))
        height, speed = MONSTERS[name]
        x = 480 * self.width / self.height + 100  # just outside the window
        self.make_actor(
            name, x, height, monster={'kind': name},
            mover={'speed': speed, 'end': -100, 'jump_back': 0})

    def poof(self, monster):
        place = self.gameworld.entities[monster].position
        cloud = self.make_actor('poof', place.x, place.y, loop=False)
        self.gameworld.remove_entity(monster)
        Clock.schedule_once(
            lambda dt: self.gameworld.remove_entity(cloud), .6)


class HauntedForestApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    HauntedForestApp().run()
