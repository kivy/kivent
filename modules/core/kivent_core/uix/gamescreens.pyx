'''
Screens that follow the state of the GameWorld.

What is inside:

- **GameScreenManager**: A ScreenManager that shows the screen that belongs to
  the state of the GameWorld.
- **GameScreen**: A Screen for the GameScreenManager.
'''

from kivy.properties import StringProperty
from kivy.uix.screenmanager import ScreenManager, Screen


class GameScreenManager(ScreenManager):
    '''
    A ScreenManager that shows the screen that belongs to the state of the
    GameWorld. It is connected with **gamescreenmanager** of the GameWorld.
    '''

    state = StringProperty('initial')
    '''
    Name of the current state. It is set by the GameWorld when its own state
    changes.
    '''

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.states = {}

    def on_state(self, instance, value):
        '''Shows the screen of the new state, unless that is None.'''
        state_name = self.states[value]
        if state_name is not None:
            self.current = state_name


class GameScreen(Screen):
    '''A Screen for the GameScreenManager.'''

    name = StringProperty('default_screen_id')
    '''
    Name of the screen, used as **screenmanager_screen** in
    GameWorld.add_state.
    '''
