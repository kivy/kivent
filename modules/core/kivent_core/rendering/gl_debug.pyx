'''A helper that writes OpenGL errors to the log.'''

from kivy.graphics.cgl cimport GLenum, cgl
from kivy.logger import Logger

cdef void gl_log_debug_message(str name, object data=None) except *:
    '''
    Writes an error to the log if OpenGL reports one.

    Args:
        name (str): Tells where in the code the check was made.

    Kwargs:
        data (object): Anything that helps to understand the error.
    '''
    cdef GLenum ret = cgl.glGetError()
    if ret:
        Logger.error(
            "OpenGL Error (%s) %d / %x for %s" % (name, ret, ret, data)
            )
