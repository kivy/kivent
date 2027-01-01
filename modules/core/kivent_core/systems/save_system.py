"""
Saving a game, and going on later.

What is inside:

- **SaveSystem**: Remembers how entities were made, and saves them in a file.
"""
import json
import os
import re
from copy import deepcopy
from itertools import count
from os.path import exists, join

from kivy.app import App
from kivy.factory import Factory
from kivy.logger import Logger
from kivy.properties import DictProperty, ObjectProperty, StringProperty

from kivent_core.entity import NoComponentActiveError
from kivent_core.systems.gamesystem import GameSystem

# What is saved of these components, besides what their message says
PARTS = {
    'PositionComponent2D': ['pos'],
    'RotateComponent2D': ['r'],
    'ScaleComponent2D': ['sx', 'sy'],
    'ColorComponent': ['rgba'],
    'LifespanComponent': ['current_time', 'paused'],
    'RenderComponent': ['render', 'sort_offset'],
    'AnimationComponent': ['animation'],
    'SteeringComponent': ['target', 'active', 'do_movement'],
    'CombatStatsComponent': ['health', 'max_health', 'armor'],
}
# JSON knows only lists, and dictionaries whose keys are words. Everything else
# becomes a dictionary with one of these keys.
TUPLE, SET, PAIRS = '(tuple)', '(set)', '(pairs)'
FORMAT = 1


def pack(value, place):
    """
    Turns a value into something that JSON knows.

    Args:
        value (object): None, a bool, a number, a str, or a list, tuple, set
        or dict of them.

        place (str): Where it is from, for the error.
    """
    if value is None or isinstance(value, (bool, int, float, str)):
        return value
    if isinstance(value, list):
        return [pack(each, place) for each in value]
    if isinstance(value, tuple):
        return {TUPLE: [pack(each, place) for each in value]}
    if isinstance(value, (set, frozenset)):
        return {SET: [pack(each, place) for each in value]}
    if isinstance(value, dict):
        if (all(isinstance(key, str) for key in value)
                and not {TUPLE, SET, PAIRS} & set(value)):
            return {key: pack(each, f'{place}[{key!r}]')
                    for key, each in value.items()}
        return {PAIRS: [[pack(key, place), pack(each, f'{place}[{key!r}]')]
                        for key, each in value.items()]}
    raise TypeError(f'{place} is a {type(value).__name__}, and that can not '
                    'be saved. Use numbers, words, lists and dictionaries.')


def unpack(value):
    """The other way round than **pack**."""
    if isinstance(value, list):
        return [unpack(each) for each in value]
    if isinstance(value, dict):
        if TUPLE in value:
            return tuple(unpack(each) for each in value[TUPLE])
        if SET in value:
            return {unpack(each) for each in value[SET]}
        if PAIRS in value:
            return {unpack(key): unpack(each) for key, each in value[PAIRS]}
        return {key: unpack(each) for key, each in value.items()}
    return value


class SaveSystem(GameSystem):
    """
    Saves a game in a file, and brings it back.

    Make everything that should be saved with **init_entity** of this system.
    Everything else, such as the background, comes from the GameWorld as
    always, and is not saved.
    """

    system_id = StringProperty('saves')
    """
    Name of this system. It is used in GameWorld.init_gameworld. It doesn't
    have to be in the message for an entity.
    """

    folder = StringProperty('')
    """
    Where the files are. By default, this is the folder 'saves' in the place
    that the computer or the phone has for the data of your app.
    """

    parts = DictProperty({})
    """
    What else should be saved of a component, for example
    {'hero': ['speed', 'keys']}. The key is the system_id.
    """

    update_old = ObjectProperty(None, allownone=True)
    """
    A function for saves from an older version of your game. **read** calls
    update_old(name, message) for every entity before it makes it. Change what
    you want in the message, such as the name of a picture. In the message are
    the values from when the game was saved.
    """

    values = DictProperty({})
    """
    The values in the save that **read** is reading, or has read. So
    **update_old** can look there for the version of the game.
    """

    def __init__(self, **kwargs):
        self.numbers = count()
        super().__init__(**kwargs)

    def init_entity(self, components_to_use, component_order, zone='general',
                    name=''):
        """
        Makes an entity as GameWorld.init_entity does, and saves it from now
        on, until it is removed.

        Args:
            components_to_use (dict): The message for each system.

            component_order (list): The order of the components.

        Kwargs:
            zone (str): The zone of the entity. Defaults to 'general'.

            name (str): With a name, **find** finds it again. Many entities
            can have the same name.

        Return:
            int: The entity_id.
        """
        order = list(component_order)
        # A copy, because the game can change its dictionary later
        message = unpack({system: pack(components_to_use[system], system)
                          for system in order})
        # Unlike GameWorld.init_entity, this leaves nothing behind if something
        # is wrong
        entity_id, = self.gameworld.init_entities(
            [{**components_to_use, self.system_id: {
                'name': name, 'message': message, 'order': order,
                'zone': zone, 'number': next(self.numbers)}}],
            order + [self.system_id], zone)
        entity = self.gameworld.entities[entity_id]
        getattr(entity, self.system_id).first = self.look_at(entity)
        return entity_id

    def saved(self):
        """Returns the components of this system, the oldest entity first."""
        return sorted(filter(None, self.components),
                      key=lambda component: component.number)

    def find(self, name):
        """
        Finds what you made with this name.

        Args:
            name (str): The name that you gave to **init_entity**.

        Return:
            list: The entity_id of each of them, the oldest first.
        """
        return [component.entity_id for component in self.saved()
                if component.name == name]

    def look_at(self, entity):
        """Returns all values of an entity that can be saved."""
        saved = getattr(entity, self.system_id)
        values = {}
        for system in saved.order:
            try:
                component = getattr(entity, system)
            except NoComponentActiveError:
                # It was removed while the game was running
                continue
            kind = type(component).__name__
            if kind == 'PhysicsComponent':
                body = component.body
                values[system] = {
                    'position': tuple(body.position), 'angle': body.angle,
                    'velocity': tuple(body.velocity),
                    'angular_velocity': body.angular_velocity}
                continue
            message = saved.message[system]
            names = dict.fromkeys(message if isinstance(message, dict) else ())
            names.update(dict.fromkeys(PARTS.get(kind, ())))
            values[system] = found = {}
            for name in names:
                try:
                    found[name] = unpack(pack(getattr(component, name), name))
                except (AttributeError, TypeError):
                    # Not every word of a message is a value of the component
                    pass
            for name in self.parts.get(system, ()):
                found[name] = unpack(pack(
                    getattr(component, name), f'{system}.{name}'))
        return values

    def describe(self, saved):
        """Returns everything that is needed to make this entity again."""
        now = self.look_at(self.gameworld.entities[saved.entity_id])
        message, changes = dict(saved.message), {}
        for system, values in now.items():
            first = saved.first[system]
            changed = {name: value for name, value in values.items()
                       if name not in first or first[name] != value}
            if not changed:
                continue
            component = getattr(
                self.gameworld.entities[saved.entity_id], system)
            if type(component).__name__ == 'PhysicsComponent':
                # The body needs these when it is made
                message[system] = {**message[system], **changed}
            else:
                changes[system] = changed
        return {'name': saved.name, 'zone': saved.zone, 'order': list(now),
                'message': {system: message[system] for system in now},
                'changes': changes}

    def write(self, slot, **values):
        """
        Saves the game.

        If the computer goes off in the middle of it, the save from before is
        still there.

        Args:
            slot (str): The name of the save, for example 'slot 1'.

            values: What else you want to remember, such as level=3.
        """
        path = self.path_of(slot)
        data = json.dumps({
            'format': FORMAT, 'values': pack(values, 'values'),
            'entities': [pack(self.describe(saved), saved.name or 'entity')
                         for saved in self.saved()]})
        os.makedirs(self.find_folder(), exist_ok=True)
        with open(path + '.new', 'w', encoding='utf-8') as file:
            file.write(data)
            file.flush()
            os.fsync(file.fileno())
        if exists(path):
            os.replace(path, path + '.old')
        os.replace(path + '.new', path)

    def read(self, slot):
        """
        Goes on with a saved game: removes what was made with **init_entity**
        of this system, and makes what is in the save. The entities have new
        numbers then, so use **find** to get them.

        If something in the save can't be made, such as a picture that isn't
        there any more, this raises the error, and the game stays as it was.

        Args:
            slot (str): The name of the save.

        Return:
            dict: The values that you gave to **write**, or None if there is
            no such save.
        """
        data = self.load(self.path_of(slot))
        if data is None:
            return None
        self.values = data['values']
        if self.update_old is not None:
            for saved in data['entities']:
                self.bring_up_to_date(saved)
        old = [saved.entity_id for saved in self.saved()]
        try:
            self.make_all(data['entities'])
        except MemoryError:
            # There is no space for both, so the old ones have to go first
            self.gameworld.remove_entities(old)
            self.make_all(data['entities'])
        else:
            self.gameworld.remove_entities(old)
        return data['values']

    def bring_up_to_date(self, saved):
        """Lets **update_old** change one entity of a save."""
        message, changes = saved['message'], saved['changes']
        now = {}
        for system, args in message.items():
            if isinstance(args, dict):
                args = {**args, **{
                    name: value
                    for name, value in changes.get(system, {}).items()
                    if name in args}}
            now[system] = args
        before = deepcopy(now)
        self.update_old(saved['name'], now)
        saved['order'] = [system for system in saved['order'] if system in now]
        saved['order'] += [system for system in now
                           if system not in saved['order']]
        for system in set(message) - set(now):
            del message[system]
            changes.pop(system, None)
        for system, args in now.items():
            was = before.get(system)
            if system in before and args == was:
                continue
            # What the function has changed is more important than what has
            # changed in the old game
            if isinstance(args, dict) and isinstance(was, dict):
                for name in set(was) | set(args):
                    if name in was and name in args and (
                            was[name] == args[name]):
                        continue
                    changes.get(system, {}).pop(name, None)
                    message[system].pop(name, None)
                    if name in args:
                        message[system][name] = args[name]
            else:
                message[system] = args
                changes.pop(system, None)

    def make_all(self, entities):
        """Makes all entities of a save, or none if something is wrong."""
        made = []
        try:
            for saved in entities:
                self.make_again(saved, made)
        except BaseException:
            self.gameworld.remove_entities(made)
            raise

    def make_again(self, saved, made):
        """Makes one entity from a save, and adds its number to **made**."""
        entity_id = self.init_entity(
            saved['message'], saved['order'], saved['zone'], saved['name'])
        made.append(entity_id)
        entity = self.gameworld.entities[entity_id]
        for system, values in saved['changes'].items():
            component = getattr(entity, system)
            for name, value in values.items():
                try:
                    setattr(component, name, value)
                except AttributeError:
                    # This one can only be read
                    pass

    def load(self, path):
        """Returns what is in the file, or else in the one from before."""
        for each in path, path + '.old':
            if not exists(each):
                continue
            try:
                with open(each, encoding='utf-8') as file:
                    data = unpack(json.load(file))
                if data['format'] > FORMAT:
                    raise ValueError('it is from a newer KivEnt')
                data['entities'], data['values']
                return data
            except (ValueError, KeyError, TypeError) as error:
                Logger.error(f'SaveSystem: can not read {each}: {error!r}')
        return None

    def names(self):
        """Returns the names of all saves, the newest first."""
        folder = self.find_folder()
        if not exists(folder):
            return []
        times = {}
        for file in os.listdir(folder):
            slot, end, rest = file.rpartition('.json')
            if end and rest in ('', '.old'):
                time = os.path.getmtime(join(folder, file))
                times[slot] = max(time, times.get(slot, 0))
        return sorted(times, key=times.get, reverse=True)

    def delete(self, slot):
        """
        Deletes a save, if it is there.

        Args:
            slot (str): The name of the save.
        """
        path = self.path_of(slot)
        for each in path, path + '.old', path + '.new':
            if exists(each):
                os.remove(each)

    def find_folder(self):
        """Returns the folder where the files are."""
        if self.folder:
            return self.folder
        app = App.get_running_app()
        if app is None:
            raise RuntimeError('No app is running, so set the folder yourself')
        return join(app.user_data_dir, 'saves')

    def path_of(self, slot):
        """Returns the file of a save."""
        if not re.fullmatch(r'[\w-]([\w -]*[\w-])?', slot):
            raise ValueError(f'{slot!r} can not be the name of a save. Use '
                             'letters, numbers, spaces, - and _')
        return join(self.find_folder(), slot + '.json')


Factory.register('SaveSystem', cls=SaveSystem)
