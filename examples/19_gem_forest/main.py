"""Gem forest: a game made of classes"""
from os.path import join

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import NumericProperty, StringProperty
from kivy.uix.widget import Widget

from forest import ASSETS, CELL, HEIGHT, WIDTH, Forest
from hero import Hero

KEYS = {273: (0, 1), 274: (0, -1), 275: (1, 0), 276: (-1, 0)}  # the arrow keys


class Team(GameSystem):
    """One helper that wakes up all our own objects."""

    def update(self, dt):
        game = self.gameworld.parent
        game.hero.update(dt)
        for ghost in game.forest.ghosts:
            ghost.update(dt)


Factory.register('Team', cls=Team)


class Game(Widget):
    gems = NumericProperty(0)
    lives = NumericProperty(3)
    message = StringProperty('')

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.keys = set()
        self.gameworld.init_gameworld(
            ['position', 'animation', 'team', 'camera', 'ground', 'renderer'],
            callback=self.start)

    def start(self):
        self.load_pictures()
        sounds = self.gameworld.sound_manager
        for name in ('gem', 'ouch'):
            sounds.load_sound(name, join(ASSETS, f'{name}.wav'))
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'renderer'],
            systems_unpaused=['team', 'animation'])
        self.gameworld.add_state(
            state_name='game over', screenmanager_screen='main',
            systems_paused=['team', 'animation'])
        Window.bind(on_key_down=self.on_key_down, on_key_up=self.on_key_up)
        self.play()

    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(
            join(ASSETS, 'forest.atlas'), mag_filter='nearest')
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
            if name.startswith(('side', 'ghost')):  # look the other way
                world.model_manager.load_textured_rectangle(
                    'vertex_format_4f', width, height, name, f'{name}_left')
                model = world.model_manager.models[f'{name}_left']
                model.flip_textured_rectangle_horizontally()
        for animation, picture, count, side in (
                ('stand', 'down', 1, ''), ('down', 'down', 4, ''), ('up', 'up', 4, ''),
                ('right', 'side', 4, ''), ('left', 'side', 4, '_left'), ('gem', 'gem', 7, ''),
                ('ghost_right', 'ghost', 4, ''), ('ghost_left', 'ghost', 4, '_left')):
            world.animation_manager.load_animation(animation, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}{side}', 'duration': 120}
                for n in range(1, count + 1)])

    def play(self):
        self.gameworld.clear_entities()
        self.gems, self.lives, self.message = 0, 3, ''
        self.forest = Forest(self)
        self.hero = Hero(self, WIDTH * CELL / 2, HEIGHT * CELL / 2)
        self.ids.camera.entity_to_focus = self.hero.entity_id
        self.ids.camera.look_at((self.hero.x, self.hero.y))
        self.gameworld.state = 'main'

    def found_gem(self):
        self.gems += 1
        self.gameworld.sound_manager.play('gem')
        if not self.forest.gems:
            self.stop('You found them all!')

    def caught_by(self, ghost):
        self.lives -= 1
        self.gameworld.sound_manager.play('ouch')
        self.forest.ghosts = [other for other in self.forest.ghosts if other is not ghost]
        ghost.remove()
        if self.lives == 0:
            self.stop('The ghosts got you!')

    def stop(self, message):
        self.message = f'{message}\nTap to play again'
        self.gameworld.state = 'game over'

    def on_touch_down(self, touch):
        if self.message:
            self.play()
        else:
            self.on_touch_move(touch)

    def on_touch_move(self, touch):
        self.hero.go(touch.x - self.center_x, touch.y - self.center_y)

    def on_touch_up(self, touch):
        self.hero.go(0, 0)

    def on_key_down(self, window, key, *more):
        if key in KEYS:
            self.keys.add(key)
            self.follow_keys()

    def on_key_up(self, window, key, *more):
        self.keys.discard(key)
        self.follow_keys()

    def follow_keys(self):
        arrows = [KEYS[key] for key in self.keys]
        self.hero.go(sum(x for x, y in arrows), sum(y for x, y in arrows))


class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.09, .31, .27, 1)
        return Game()


if __name__ == '__main__':
    YourAppNameApp().run()
