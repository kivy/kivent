"""The pictures of the examples."""
import json
from pathlib import Path

import pytest
from kivy.core.image import Image

EXAMPLES = Path(__file__).parent.parent / 'examples'
ATLASES = sorted(EXAMPLES.rglob('*.atlas'))


@pytest.mark.parametrize(
    'atlas', ATLASES, ids=lambda path: str(path.relative_to(EXAMPLES)))
def test_no_picture_is_empty(atlas):
    """You can't see an empty picture, and nothing else would tell you"""
    for file, pictures in json.loads(atlas.read_text()).items():
        image = Image.load(str(atlas.parent / file), keep_data=True)
        for name, (x, y, width, height) in pictures.items():
            # The first line of the data is at the top
            top = image.height - y - height
            assert any(
                image.read_pixel(column, row)[3]
                for row in range(top, top + height, 2)
                for column in range(x, x + width, 2)), name
