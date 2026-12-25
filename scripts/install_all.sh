#!/bin/bash
# Build and install every KivEnt module into the current Python environment.
# Set PYTHON to use another Python, such as PYTHON=python3.
set -euo pipefail

PYTHON=${PYTHON:-python}
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Rebuild everything, even files that haven't changed.
export CYTHON_FORCE_REGEN=1

"$PYTHON" -m pip install "setuptools>=84.0.0" "wheel~=0.47.0" \
    -r requirements.txt

# The modules aren't on PyPI and build against each other, so they are
# installed in order, and built in this environment instead of in isolation.
for module in core cymunk maps particles projectiles; do
    "$PYTHON" -m pip install --no-build-isolation "./modules/$module"
done
