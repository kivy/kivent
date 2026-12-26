'''The base class of all managers.'''

from kivy._event cimport EventDispatcher

cdef class GameManager(EventDispatcher):
    '''
    Base class of all managers. Subclass it in Cython and override **allocate**
    to add a manager of your own with GameWorld.register_manager.
    '''
    
    def allocate(self, master_buffer, gameworld):
        """
        The GameManager should override and implement this function if it 
        needs to allocate memory. This function will be called by
        GameWorld.allocate.

        Args:
            master_buffer (Buffer): The buffer from which the space for the
            entity IndexedMemoryZone will be allocated.

            gameworld (GameWorld): The GameWorld instance.

        Return: 
            int: The amount of memory allocated by the system.

        """
        return 0

    def deallocate(self, master_buffer, gameworld):
        """
        The GameManager should override and implement this function to 
        free previouslly allocated resources.
        """
        pass
        