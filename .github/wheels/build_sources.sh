#!/bin/bash
# Build and test the source packages of every KivEnt module, and of the package
# kivent, which installs them all.
#
# Usage: .github/wheels/build_sources.sh WHEEL_FOLDER OUTPUT_FOLDER
#
# Run it in the folder of the repository, after prepare.py --release. The
# WHEEL_FOLDER needs the wheels of Cymunk and KivEnt for the active Python,
# because the modules need each other, and they aren't on PyPI yet.
set -euo pipefail

mkdir -p "$2"
wheels=$(cd "$1" && pwd)
output=$(cd "$2" && pwd)

for module in core cymunk maps particles projectiles skeleton lighting paths platformer kivent; do
  PIP_FIND_LINKS=$wheels python -m build --sdist --outdir "$output" "modules/$module"
done

# Install them like a user whose computer has no ready-made wheels. Only Cymunk
# comes from a wheel.
work=$(mktemp -d)
cp "$wheels"/cymunk-*.whl "$work"
python -m venv "$work/venv"
export PIP_FIND_LINKS="$output $work"
export PIP_NO_BINARY=kivent,kivent-core,kivent-cymunk,kivent-maps,kivent-particles,kivent-projectiles,kivent-skeleton,kivent-lighting,kivent-paths,kivent-platformer
"$work/venv/bin/python" -m pip install --no-cache-dir kivent
KIVY_NO_ARGS=1 KIVY_GL_BACKEND=mock KIVY_WINDOW=sdl2 SDL_VIDEODRIVER=dummy \
  "$work/venv/bin/python" .github/scripts/import_extensions.py
"$work/venv/bin/python" -m pip check
