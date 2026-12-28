#!/bin/bash
# Test the installed KivEnt modules: import every compiled extension, check the
# sorting, then run every example. The examples open windows for about a minute.
# Set PYTHON to use another Python, such as PYTHON=python3.
set -euo pipefail

PYTHON=${PYTHON:-python}
cd "$(dirname "${BASH_SOURCE[0]}")/.."

KIVY_NO_ARGS=1 "$PYTHON" .github/scripts/import_extensions.py
"$PYTHON" .github/scripts/check_y_sort.py
# Screenshots and logs are saved in this folder, which git ignores.
"$PYTHON" .github/scripts/run_examples.py build/example-results
