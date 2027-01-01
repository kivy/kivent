'''
The data of an animation: Frame is one picture of it, and FrameList is the
whole sequence.

What is inside:

- **Frame**: The Frame class allows you to access the render information for
  one frame of the animation sequence from python.
- **FrameList**: The FrameList class is used to store the animation as an array
  of FrameStructs in memory.
'''

from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.rendering.model cimport VertexModel
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.memory_handlers.block cimport MemoryBlock


cdef class Frame:
    '''
    The Frame class allows you to access the render information
    for one frame of the animation sequence from python.
    It internally stores a pointer to a FrameStruct and provides
    python apis to access model, texture and sound names of the frame.
    '''

    def __cinit__(self, ModelManager model_manager):
        self.model_manager = model_manager

    @property
    def model(self):
        '''str: The model name to be rendered for this frame'''
        cdef VertexModel model = <VertexModel>self.frame_pointer.model
        return model.name

    @model.setter
    def model(self, value):
        self.frame_pointer.model = <void*>self.model_manager.models[value]

    @property
    def texture(self):
        '''
        str: The texture name of the texture to be rendered for this frame.
        '''
        return texture_manager.get_texname_from_texkey(self.frame_pointer.texkey)

    @texture.setter
    def texture(self, value):
        self.frame_pointer.texkey = texture_manager.get_texkey_from_name(value)

    @property
    def duration(self):
        '''int: The duration of this frame.'''
        return self.frame_pointer.duration

    @duration.setter
    def duration(self, float value):
        self.frame_pointer.duration = value

    @property
    def sound(self):
        '''
        str: The name of the sound that is played when this frame begins, such
        as a step when the foot touches the ground. None if there is no sound.
        '''
        sound = self.sounds[self.index]
        return None if sound is None else sound[0]

    @sound.setter
    def sound(self, str value):
        self.sounds[self.index] = (
            None if value is None else (value, self.volume))

    @property
    def volume(self):
        '''
        float: How loud the **sound** of this frame is, between 0.0 and 1.0. It
        is 1.0 if there is no sound. Set the sound first.
        '''
        sound = self.sounds[self.index]
        return 1. if sound is None else sound[1]

    @volume.setter
    def volume(self, float value):
        if self.sound is not None:
            self.sounds[self.index] = (self.sound, value)


cdef class FrameList:
    '''
    The FrameList class is used to store the animation as an
    array of FrameStructs in memory.
    '''

    def  __cinit__(self, frame_count, frame_buffer, model_manager, str name):
        self.frame_count = frame_count
        self.model_manager = model_manager
        self.name = name
        self.sounds = [None] * frame_count

        cdef MemoryBlock frames_block = MemoryBlock(
            frame_count*sizeof(FrameStruct), sizeof(FrameStruct), 1)
        frames_block.allocate_memory_with_buffer(frame_buffer)
        self.frames_block = frames_block

    def __dealloc__(self):
        if self.frames_block is not None:
            self.frames_block.remove_from_buffer()
            self.frames_block = None
        self.model_manager = None

    def __getitem__(self, unsigned int i):
        '''
        Returns the Frame number **i**. Raises an IndexError if there is no
        such frame.
        '''
        cdef unsigned int frame_count = self.frame_count
        if i >= frame_count:
            raise IndexError()

        cdef Frame frame = Frame(self.model_manager)
        frame.frame_pointer = <FrameStruct*>self.frames_block.get_pointer(i)
        frame.sounds = self.sounds
        frame.index = i
        return frame

    def free_memory(self):
        '''
        Gives the memory of the frames back. The FrameList can't be used
        afterwards.
        '''
        if self.frames_block is not None:
            self.frames_block.remove_from_buffer()
            self.frames_block = None

    @property
    def frames(self):
        '''
        list: Array of Frame objects corresponding to each frame in the
        sequence.
        '''
        frame_list = []
        for i in range(self.frame_count):
            frame_list.append(self[i])
        return frame_list

    @frames.setter
    def frames(self, list frames):
        cdef unsigned int frame_count = len(frames)
        cdef int i
        cdef dict data
        if frame_count != self.frame_count:
            raise Exception("Provided frames list doesn't match internal size")
        for i in range(frame_count):
            data = frames[i]
            frame = self[i]
            frame.model = data['model']
            frame.texture = data['texture']
            frame.duration = data['duration']
            frame.sound = data.get('sound')
            frame.volume = data.get('volume', 1.)
