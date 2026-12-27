#!/bin/bash
# Build a wheel of Kivy for the active Python, unless there is one already.
# KivEnt is compiled and tested with it. The wheel isn't published.
set -euo pipefail

tag=$(python -c 'import sys; print("cp%d%d" % sys.version_info[:2])')
if ls "$KIVY_WHEELS"/[Kk]ivy-*"$tag"*.whl 2> /dev/null; then exit; fi

# It can't open a window without SDL2, but it can load every extension. The
# SDL2 of the container for the Linux wheels is too old for Kivy.
work=$(mktemp -d)
USE_SDL2=0 python -m pip wheel --no-deps -w "$work" 'kivy>=2.3.1,<3'
mv "$work"/[Kk]ivy-*.whl "$KIVY_WHEELS"
