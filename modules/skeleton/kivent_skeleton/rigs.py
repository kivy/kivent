"""
Opens characters that were made in other programs.

Every program has its own kind of file. So there is one reader for each of
them, and **read_rig** finds the right one. To add a program, write a reader
like kivent_skeleton.rigby2d.Rigby2D, and add it to READERS.
"""
import json
import pathlib

from kivent_skeleton.rigby2d import Rigby2D

READERS = [Rigby2D]


def read_rig(file, name):
    """
    Reads a character, and translates it for KivEnt.

    Args:
        file (str or path): The exported file.

        name (str): Name of the skeleton.

    Return:
        The reader. It has the 'skeleton', the 'atlas', the 'moves', the names
        of the 'skins', and 'notes' about what can't be shown.
    """
    file = pathlib.Path(file)
    try:
        data = json.loads(file.read_text('utf-8'))
    except ValueError:      # It isn't text, or it isn't JSON
        data = None
    if isinstance(data, dict):
        for reader in READERS:
            if reader.knows(data):
                return reader(file, name, data)
        if 'parts' in data:
            raise ValueError(f'{file.name} is already a skeleton for KivEnt. '
                             'Open it with load_skeleton.')
    raise ValueError(
        f'{file.name}: KivEnt does not know this kind of file. It can open '
        'files from: ' + ', '.join(reader.program for reader in READERS))
