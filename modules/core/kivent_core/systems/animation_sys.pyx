# cython: embedsignature=True
'''
Animations: the component that remembers which frame is shown, and the system
that switches to the next one.

What is inside:

- **AnimationComponent**: The component associated with AnimationSystem.
- **AnimationSystem**: This GameSystem updates the model and texkey of the
  RenderComponent as per frames of the animation.
'''

from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem,
    MemComponent)
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.systems.renderers cimport RenderStruct, Renderer
from kivent_core.rendering.animation cimport FrameList, Frame, FrameStruct
from kivent_core.rendering.model cimport VertexModel
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.managers.animation_manager cimport AnimationManager
from kivent_core.managers.sound_manager cimport SoundManager
from kivy.properties import (StringProperty, ObjectProperty, NumericProperty,
        BooleanProperty, ListProperty)
from kivy.factory import Factory

cdef class AnimationComponent(MemComponent):
    '''The component associated with AnimationSystem. Stores the current
    state of the sprite's animation: current frame, duration passed while
    on this frame, whether to loop the animation, and a dirty flag to
    indicate frame needs to be rendered.
    '''


    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        return data.entity_id

    @property
    def current_frame_index(self):
        '''
        unsigned int: The current frame being displayed of the animation and
        <unsigned int>-1 if the animation is stopped.
        '''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        return data.current_frame_index

    @current_frame_index.setter
    def current_frame_index(self, unsigned int value):
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        data.current_frame_index = value

    @property
    def current_duration(self):
        '''
        float: The time in milliseconds the sprite has spent on the current
        frame. Used internally by the system's update method to increment this.
        '''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        return data.current_duration

    @current_duration.setter
    def current_duration(self, float value):
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        data.current_duration = value

    @property
    def loop(self):
        '''bint: Whether to loop this animation or not.'''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        return data.loop

    @loop.setter
    def loop(self, bint value):
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        data.loop = value

    @property
    def dirty(self):
        '''
        bint: Flag denoting whether this animation needs to be re-rendered i.e.
        the texture and model need to be set to the RenderComponent.
        '''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        return data.dirty

    @dirty.setter
    def dirty(self, bint value):
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        data.dirty = value

    @property
    def volume(self):
        '''
        float: How loud the sounds of the animation are for this entity. 0 is
        silent, for example because it is far away. Defaults to 1.0.
        '''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        return data.volume

    @volume.setter
    def volume(self, float value):
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        data.volume = value

    @property
    def animation(self):
        '''
        str: Name of the animation which this component is playing. You can set
        this to change the animation of an entity. It stays the same when an
        animation that does not loop has ended.
        '''
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        if data.frames == NULL:
            return None
        return (<FrameList>data.frames).name

    @animation.setter
    def animation(self, str value):
        cdef AnimationStruct* data = <AnimationStruct*>self.pointer
        cdef AnimationManager manager = <AnimationManager>data.manager
        cdef FrameList frames = manager._animations[value]
        data.frames = <void*>frames
        data.current_frame_index = 0
        data.current_duration = 0
        data.dirty = True


cdef class AnimationSystem(StaticMemGameSystem):
    '''
    Processing depends on: Renderer, AnimationSystem

    This GameSystem updates the model and texkey of the RenderComponent
    as per frames of the animation. If a frame has a sound, it is played when
    this frame begins. The same sound is played only once in an update, even if
    many entities need it.
    '''

    system_id = StringProperty('animation')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    type_size = NumericProperty(sizeof(AnimationStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(AnimationComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['animation','renderer'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        '''
        Function to initialise an AnimationComponent

        Optional Args:

            name (str): name of the animation which is registered
                        in animation_manager
            loop (bool): whether to loop this animation or not
            volume (float): how loud its sounds are, defaults to 1.0
        '''
        model_manager = self.gameworld.model_manager
        animation_manager = self.gameworld.animation_manager

        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef AnimationStruct* component = <AnimationStruct*>(
            memory_zone.get_pointer(component_index))
        cdef FrameList frame_list = animation_manager.animations[args['name']]
        component.entity_id = entity_id
        component.frames = <void*>frame_list
        component.manager = <void*>animation_manager
        component.current_frame_index = 0
        component.current_duration = 0
        component.loop = args['loop']
        component.volume = args.get('volume', 1.)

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
        cdef AnimationStruct* pointer = <AnimationStruct*>(
            memory_zone.get_pointer(component_index))
        pointer.entity_id = -1
        pointer.frames = NULL
        pointer.current_frame_index = <unsigned int>-1
        pointer.current_duration = 0


    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef AnimationComponent component = self.components[component_index]
        self.entity_components.remove_entity(component.entity_id)
        super().remove_component(component_index)


    def update(self, dt):
        '''
        Adds **dt** to the time of every animation, and shows the next frame
        when the current one is over. Then plays the sounds of the frames that
        have just begun.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        gameworld = self.gameworld
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        cdef FrameList frame_list
        cdef Frame frame
        cdef AnimationStruct* anim_comp
        cdef RenderStruct* render_comp
        cdef FrameStruct* frame_data
        cdef unsigned int current_index
        cdef unsigned int groupkey
        cdef Renderer renderer
        cdef ModelManager model_manager = self.gameworld.model_manager
        cdef SoundManager sound_manager
        # The sounds of this update by their name, and how loud they are
        cdef dict sounds = {}

        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            anim_comp = <AnimationStruct*>component_data[real_index]
            render_comp = <RenderStruct*>component_data[real_index+1]

            frame_list = <FrameList>anim_comp.frames
            current_index = anim_comp.current_frame_index
            if current_index == <unsigned int>-1 and not anim_comp.loop:
                continue
            if current_index == <unsigned int>-1 and anim_comp.loop:
                current_index = 0
                anim_comp.current_frame_index = current_index
                anim_comp.current_duration = 0
            frame = frame_list[current_index]
            frame_data = <FrameStruct*>frame.frame_pointer

            # Nothing of its time is over, so this frame begins now
            if anim_comp.current_duration == 0 and dt > 0:
                self.hear(frame_list, current_index, anim_comp.volume, sounds)

            anim_comp.current_duration += dt * 1000

            if frame_data.duration < anim_comp.current_duration:
                # Switch to next frame
                current_index += 1
                if current_index == frame_list.frame_count:
                    if anim_comp.loop:
                        current_index = 0
                    else:
                        current_index = <unsigned int>-1

                anim_comp.current_frame_index = current_index
                # store the difference of current duration and frame duration
                # to account for overshoot errors
                anim_comp.current_duration = (anim_comp.current_duration
                                              - frame_data.duration)
                anim_comp.dirty = True
                if current_index != <unsigned int>-1:
                    self.hear(frame_list, current_index, anim_comp.volume,
                              sounds)

            if current_index != <unsigned int>-1 and anim_comp.dirty:
                # Animation is dirty
                # update texture and model in RenderComponent
                frame = frame_list[current_index]
                frame_data = <FrameStruct*>frame.frame_pointer
                groupkey = (texture_manager.get_groupkey_from_texkey(
                                                frame_data.texkey))
                same_batch = texture_manager.get_texkey_in_group(
                                                render_comp.texkey,
                                                groupkey)
                model_manager.unregister_entity_with_model(
                    render_comp.entity_id,
                    (<VertexModel>render_comp.model)._name)
                render_comp.model = frame_data.model
                model_manager.register_entity_with_model(
                    render_comp.entity_id, self.system_id,
                    (<VertexModel>render_comp.model)._name)
                renderer = <Renderer>render_comp.renderer
                if not same_batch:
                    renderer._unbatch_entity(render_comp.entity_id,
                        render_comp)
                render_comp.texkey = frame_data.texkey
                if not same_batch:
                    renderer._batch_entity(render_comp.entity_id,
                        render_comp)
                anim_comp.dirty = False

        if sounds:
            sound_manager = self.gameworld.sound_manager
            for name, volume in sounds.items():
                sound_manager.play(name, volume)

    cdef void hear(self, FrameList frames, unsigned int index, float volume,
                   dict sounds):
        '''Remembers the sound of a frame that begins. The loudest wins.'''
        sound = frames.sounds[index]
        if sound is not None:
            name, loud = sound
            loud *= volume
            if loud > sounds.get(name, 0.):
                sounds[name] = loud


Factory.register('AnimationSystem', cls=AnimationSystem)
