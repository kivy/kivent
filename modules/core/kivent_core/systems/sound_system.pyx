# cython: embedsignature=True
'''
Sounds that come from a place: they get louder when you come closer.

What is inside:

- **SoundComponent**: The sound that one entity makes all the time.
- **SoundSystem**: Finds out how loud everything is, and plays it.
'''

from kivent_core.entity import NoComponentActiveError
from kivent_core.managers.sound_manager cimport SoundManager
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)
from kivy.factory import Factory
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)
from libc.math cimport sqrt
from libc.stdlib cimport calloc, free


cdef double loudness(double dx, double dy, double reach) noexcept:
    '''1 if it is right here, and 0 if it is too far away'''
    cdef double far = dx * dx + dy * dy
    if far >= reach * reach:
        return 0
    far = 1 - sqrt(far) / reach
    return far * far


cdef class SoundComponent(MemComponent):
    '''The sound that one entity makes all the time, such as a waterfall.'''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        return (<SoundStruct*>self.pointer).entity_id

    @property
    def sound(self):
        '''
        str: The name of the sound in the SoundManager, or None for silence.
        Set it to change the sound.
        '''
        cdef SoundStruct* data = <SoundStruct*>self.pointer
        if data.sound == -1:
            return None
        cdef SoundManager manager = <SoundManager>data.manager
        for name, index in manager.sound_keys.items():
            if index == data.sound:
                return name

    @sound.setter
    def sound(self, str value):
        cdef SoundStruct* data = <SoundStruct*>self.pointer
        data.sound = find_sound(<SoundManager>data.manager, value)

    @property
    def volume(self):
        '''float: How loud it is if you are right there, from 0.0 to 1.0.'''
        return (<SoundStruct*>self.pointer).volume

    @volume.setter
    def volume(self, float value):
        (<SoundStruct*>self.pointer).volume = value

    @property
    def reach(self):
        '''float: How far away you can hear it.'''
        return (<SoundStruct*>self.pointer).reach

    @reach.setter
    def reach(self, float value):
        if value <= 0:
            raise ValueError('reach has to be more than 0')
        (<SoundStruct*>self.pointer).reach = value


cdef int find_sound(SoundManager manager, name) except -2:
    '''The index of this sound'''
    if name is None:
        return -1
    if name not in manager.sound_keys:
        raise KeyError(f'There is no sound {name!r}, load it first')
    return manager.sound_keys[name]


cdef class SoundSystem(StaticMemGameSystem):
    '''
    Processing Depends On: SoundSystem, PositionSystem2D

    Plays the sounds of its entities again and again. They get louder when you
    come closer, and silent when you are too far away. If many entities have
    the same sound, it is played only once, as loud as the loudest of them.

    Use **play** for a short sound at a place, such as an explosion.
    '''

    system_id = StringProperty('sound')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    type_size = NumericProperty(sizeof(SoundStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(SoundComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['sound', 'position'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    listener = NumericProperty(None, allownone=True)
    '''
    The entity_id of whoever hears everything, usually the hero. If it is None,
    **ears** stays where it is.
    '''

    ears = ListProperty([0, 0])
    '''
    The place from where everything is heard. It follows the **listener**. If
    there is none, set it yourself, for example to the middle of the camera.
    '''

    reach = NumericProperty(600.)
    '''How far away you can hear a sound that doesn't say it itself.'''

    def __init__(self, **kwargs):
        self._loops = {}
        super().__init__(**kwargs)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        '''
        Args:
            args (dict): 'sound' (str) is the name of the sound. Load it into
            the SoundManager before. The others are optional:

            'volume' (float): How loud it is if you are right there. Defaults
            to 1.

            'reach' (float): How far away you can hear it. Defaults to
            **reach** of this system.
        '''
        unknown = set(args) - {'sound', 'volume', 'reach'}
        if unknown:
            raise ValueError(f'A sound has no {sorted(unknown)}')
        cdef SoundManager manager = self.gameworld.sound_manager
        cdef int sound = find_sound(manager, args['sound'])
        cdef float reach = args.get('reach', self.reach)
        if reach <= 0:
            raise ValueError('reach has to be more than 0')
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SoundStruct* data = <SoundStruct*>(
            memory_zone.get_pointer(component_index))
        data.entity_id = entity_id
        data.manager = <void*>manager
        data.sound = sound
        data.volume = args.get('volume', 1.)
        data.reach = reach
        return self.entity_components.add_entity(entity_id, zone)

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SoundStruct* data = <SoundStruct*>(
            memory_zone.get_pointer(component_index))
        data.entity_id = -1
        data.manager = NULL
        data.sound = -1
        data.volume = 0
        data.reach = 1

    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef SoundComponent component = self.components[component_index]
        self.entity_components.remove_entity(component.entity_id)
        super().remove_component(component_index)

    def how_loud(self, pos, reach=None):
        '''
        How loud something at this place is for the ears: 1 if it is right
        here, and 0 if it is too far away.

        Args:
            pos (tuple): The place in the world.

        Kwargs:
            reach (float): How far away you can hear it. Defaults to **reach**
            of this system.
        '''
        self.find_ears()
        x, y = self.ears
        return loudness(pos[0] - x, pos[1] - y,
                        self.reach if reach is None else reach)

    def play(self, sound_name, pos, volume=1., reach=None):
        '''
        Plays a sound once. It is as loud as it should be at this place, and
        doesn't change any more while you hear it.

        Args:
            sound_name (str): The name of the sound in the SoundManager.

            pos (tuple): The place in the world.

        Kwargs:
            volume (float): How loud it is if you are right there. Defaults to
            1.

            reach (float): How far away you can hear it. Defaults to **reach**
            of this system.

        Return:
            Sound: The sound that is played, or None if it is too far away.
        '''
        return self.gameworld.sound_manager.play(
            sound_name, volume * self.how_loud(pos, reach))

    def silence(self):
        '''
        Stops everything that this system plays. It starts again with the next
        update. This happens by itself when the system is paused or deleted.
        '''
        for sound in self._loops.values():
            self.stop_loop(sound)
        self._loops.clear()

    def stop_loop(self, sound):
        '''Stops a sound, unless somebody else uses it now.'''
        if sound.loop:
            sound.loop = False
            sound.stop()

    def on_paused(self, instance, value):
        '''It is silent while the game is paused.'''
        if value:
            self.silence()

    def on_delete_system(self):
        '''It is silent when the system is gone.'''
        self.silence()

    cdef void find_ears(self):
        '''Puts the ears where the listener is'''
        listener = self.listener
        if listener is None:
            return
        try:
            self.ears = self.gameworld.entities[listener].position.pos
        except NoComponentActiveError:
            # The listener is gone, so the ears stay where they are
            self.listener = None

    def update(self, dt):
        '''
        Finds out how loud every sound is, and starts, changes or stops it.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        cdef void** data = <void**>self.entity_components.memory_block.data
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef SoundManager manager = self.gameworld.sound_manager
        cdef int sounds = manager.sound_count, index
        cdef unsigned int i
        cdef SoundStruct* sound
        cdef PositionStruct2D* position
        cdef double volume, x, y
        if sounds == 0:
            return
        self.find_ears()
        x, y = self.ears
        cdef double* loudest = <double*>calloc(sounds, sizeof(double))
        if loudest == NULL:
            raise MemoryError()
        try:
            for i in range(count):
                sound = <SoundStruct*>data[i * width]
                if sound == NULL or sound.sound == -1:
                    continue
                position = <PositionStruct2D*>data[i * width + 1]
                volume = sound.volume * loudness(
                    position.x - x, position.y - y, sound.reach)
                loudest[sound.sound] = max(loudest[sound.sound], volume)
            for index in range(sounds):
                if loudest[index] > 0 or index in self._loops:
                    self.set_loop(manager, index, min(1., loudest[index]))
        finally:
            free(loudest)

    def set_loop(self, SoundManager manager, int index, double volume):
        '''
        Starts, changes or stops one sound. Used by **update**.

        Args:
            manager (SoundManager): Knows the sounds.

            index (int): The index of the sound.

            volume (float): How loud it should be now.
        '''
        loop = self._loops.get(index)
        if loop is not None and not (loop.loop and loop.state == 'play'):
            # Somebody else has stopped it
            del self._loops[index]
            loop = None
        if volume <= manager.cutoff:
            if loop is not None:
                self.stop_loop(loop)
                del self._loops[index]
        elif loop is None:
            loop = manager.play_direct_loop(index, volume)
            if loop is not None:
                self._loops[index] = loop
        else:
            volume *= manager.sound_volume
            # You can't hear a smaller change
            if abs(loop.volume - volume) > .004:
                loop.volume = volume


Factory.register('SoundSystem', cls=SoundSystem)
