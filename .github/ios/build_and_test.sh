#!/bin/bash
# Build KivEnt for the iPhone and its simulator, then run the test app in the
# simulator.
#
# Usage: .github/ios/build_and_test.sh OUTPUT_FOLDER
#
# It needs a Mac with Xcode, and an active Python environment with cibuildwheel
# and kivyforge. OUTPUT_FOLDER gets the wheels, the log and a screenshot. The
# repository isn't changed, and the simulator it creates is deleted again.
# Set CYMUNK_SOURCE to use a folder with Cymunk instead of its newest version.
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$1/wheels"
output=$(cd "$1" && pwd)
work=$(mktemp -d)
simulator=
app=

clean_up() {
  if [ -n "$app" ]; then
    kill "$app" 2> /dev/null || true
    wait "$app" 2> /dev/null || true
  fi
  if [ -n "$simulator" ]; then xcrun simctl delete "$simulator" || true; fi
  rm -rf "$work"
}
trap clean_up EXIT

echo "::group::Build the wheels"
if [ -n "${CYMUNK_SOURCE:-}" ]; then
  cp -R "$CYMUNK_SOURCE" "$work/cymunk-src"
else
  git clone --quiet --depth 1 https://github.com/kivy/cymunk "$work/cymunk-src"
fi
cp -R "$repo/modules" "$work/modules"
# A git URL dependency can't be resolved for another platform, so use the
# Cymunk wheels built here instead.
sed -i '' 's/"cymunk @ git+[^"]*"/"cymunk"/' "$work"/modules/*/pyproject.toml
# Build with the version of Kivy that the app uses.
grep -o 'kivy==[^"]*' "$repo/.github/ios/pyproject.toml" > "$work/constraints.txt"

# Compile several files at once.
printf '[build_ext]\nparallel = %s\n' "$(sysctl -n hw.ncpu)" > "$work/build.cfg"
export DIST_EXTRA_CONFIG="$work/build.cfg"

export CIBW_PLATFORM=ios
export CIBW_BUILD='cp315-*'
export CIBW_ARCHS='arm64_iphoneos arm64_iphonesimulator'
export CIBW_XBUILD_TOOLS=''
export CIBW_ENVIRONMENT="PIP_CONSTRAINT=$work/constraints.txt KIVY_NO_ARGS=1"
export PIP_FIND_LINKS="$output/wheels"
export PIP_EXTRA_INDEX_URL=https://elliotgarbus.github.io/kivy-mobile-wheels/simple/
for package in cymunk-src modules/core modules/cymunk modules/maps \
    modules/particles modules/projectiles modules/skeleton modules/lighting \
    modules/paths modules/platformer; do
  # Each run replaces the job summary, so leave it out.
  GITHUB_STEP_SUMMARY=/dev/null python -m cibuildwheel \
    --output-dir "$output/wheels" "$work/$package"
done
unset PIP_FIND_LINKS PIP_EXTRA_INDEX_URL
python "$repo/.github/android/check_wheels.py" "$output/wheels"
echo "::endgroup::"

echo "::group::Build the app"
# It is the same app as on Android, with its own settings.
mkdir "$work/app"
cd "$work/app"
cp "$repo/.github/ios/pyproject.toml" .
cp -R "$repo/.github/android/src" src
cp -R "$repo/examples/assets" src/assets
cp -R "$output/wheels" wheels
python "$repo/.github/android/check_wheels.py" --list > src/extensions.txt
# tmx has no Python 3 wheel on PyPI.
python -m pip wheel --no-deps -w wheels tmx
kivyforge lock -p ios
kivyforge build -p ios --simulator
echo "::endgroup::"

echo "::group::Run the app"
# Use the same model and iOS version as the newest iPhone simulator here.
read -r model runtime < <(xcrun simctl list devices available -j | python -c '
import json, re, sys
found = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    # Some versions are for one model only, and have its name at the end.
    version = re.search(r"\.iOS-(\d+)-(\d+)", runtime)
    for device in devices:
        if version and "iPhone" in device["name"]:
            found.append(([int(n) for n in version.groups()],
                          device["deviceTypeIdentifier"], runtime))
print(*max(found, key=lambda item: item[0])[1:])')
echo "$model, $runtime"
simulator=$(xcrun simctl create "KivEnt Test" "$model" "$runtime")
xcrun simctl bootstatus "$simulator" -b
kivyforge run -p ios --simulator --no-build --destination "$simulator" \
  > "$output/log.txt" 2>&1 &
app=$!

result=1
for _ in $(seq 60); do
  sleep 3
  if grep -q 'KIVENT-TEST: PASSED' "$output/log.txt"; then result=0; break; fi
  if grep -q 'KIVENT-TEST: FAILED' "$output/log.txt"; then break; fi
  if ! kill -0 "$app" 2> /dev/null; then break; fi
done
xcrun simctl io "$simulator" screenshot "$output/screenshot.png" || true
echo "::endgroup::"

grep 'KIVENT-TEST' "$output/log.txt" || true
if [ "$result" -ne 0 ]; then
  echo "The app did not pass. The end of its log:"
  tail -100 "$output/log.txt"
fi
exit "$result"
