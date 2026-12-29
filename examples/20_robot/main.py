from pathlib import Path

from kivy.app import App
from kivy.core.window import Window
from kivy.uix.widget import Widget

import kivent_core
import kivent_skeleton
from kivent_core.managers.resource_managers import texture_manager

texture_manager.load_atlas('assets/robot.atlas')


class TestGame(Widget):
    robot = None
    target = 0
    has_hat = False

    def on_kv_post(self, base_widget):
        self.gameworld.init_gameworld(
            ['position', 'skeleton', 'renderer'], callback=self.init_game)

    def init_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['renderer'])
        self.gameworld.state = 'main'
        self.skeletons = self.ids.skeletons
        skeleton = self.skeletons.load_skeleton('robot', 'robot.json')
        for file in Path('moves').glob('*.json'):
            skeleton.load_move(file)
        self.target = self.width / 2
        self.robot = self.skeletons.add_character(
            'robot', (self.target, self.height * .25), 'stand',
            scale=self.height / 450)

    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        if self.robot is not None:
            self.target = touch.x
            self.skeletons.play(self.robot, 'walk')
        return True

    def look(self, dt):
        if self.robot is None:
            return
        entity = self.gameworld.entities[self.robot]
        if entity.skeleton.move != 'walk':
            return
        far = self.target - entity.position.x
        if abs(far) < 5:
            self.skeletons.play(self.robot, 'stand')
        else:
            entity.skeleton.facing = far

    def play(self, move):
        self.skeletons.play(self.robot, move, then='stand')

    def change_hat(self):
        self.has_hat = not self.has_hat
        self.skeletons.show(self.robot, 'hat', self.has_hat)
        self.skeletons.show(self.robot, 'antenna', not self.has_hat)


class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.62, .82, .93, 1)
        return TestGame()


if __name__ == '__main__':
    YourAppNameApp().run()
