#!/bin/bash
# Build and test the wheels of Cymunk and of every KivEnt module.
#
# Usage: .github/wheels/build.sh PLATFORM BUILD OUTPUT_FOLDER
#
# PLATFORM and BUILD are options of cibuildwheel, such as: linux 'cp314-*'
# Run it in the folder of the repository, after prepare.py. The modules build
# against each other, so each one uses the wheels that were built before it.
set -euo pipefail

platform=$1
export CIBW_BUILD=$2
output=$3

root=$PWD
if [ "$platform" = windows ]; then root=$(cygpath -m "$PWD"); fi
# The Linux wheels are built in a container, which sees our files in /host.
if [ "$platform" = linux ]; then root=/host$PWD; fi
if [ "$platform" = android ]; then
  # These make setup.py select its Android settings.
  export NDKPLATFORM=android LIBLINK=android
fi

mkdir -p "$output" kivy-wheels host-wheels
export CIBW_ENVIRONMENT="
  PIP_FIND_LINKS='$root/$output $root/host-wheels $root/kivy-wheels'
  PIP_CONSTRAINT=$root/.github/wheels/constraints.txt
  DIST_EXTRA_CONFIG=$root/.github/wheels/build.cfg
  KIVY_WHEELS=$root/kivy-wheels
  KIVY_NO_ARGS=1"

for package in cymunk core kivent_cymunk maps particles projectiles skeleton lighting paths platformer; do
  case $package in
    cymunk) folder=cymunk-src test='python -c "import cymunk"' ;;
    kivent_cymunk) folder=modules/cymunk name=kivent_cymunk ;;
    *) folder=modules/$package name=kivent_$package ;;
  esac
  if [ "$package" != cymunk ]; then
    test="python {project}/.github/scripts/import_extensions.py $name"
  fi
  if [ "$platform" = android ]; then test=; fi  # Tested in an app instead
  echo "::group::$folder"
  # Each run replaces the job summary, so leave it out.
  CIBW_TEST_COMMAND=$test GITHUB_STEP_SUMMARY=/dev/null \
    python -m cibuildwheel --platform "$platform" \
    --config-file .github/wheels/cibuildwheel.toml --output-dir "$output" "$folder"
  echo "::endgroup::"
done
