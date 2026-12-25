#!/bin/bash

# Builds web_release.zip, the web engine the game ships with. It is Godot 4.4.1
# without 3D and the parts the game doesn't use, so it downloads much faster.
#
# Needs SCons, Emscripten 3.1.64 and the Godot 4.4.1 source:
#   ./build.sh path/to/godot-4.4.1-stable
#
# If the game starts using a node that is listed in game.build, or a feature
# from a module that build_options.py leaves out, enable it and run this again.

set -e
engine="$(cd "$(dirname "$0")" && pwd)"
cd "$1"
scons platform=web target=template_release lto=full profile="$engine/build_options.py" build_profile="$engine/game.build"
cp bin/godot.web.template_release.wasm32.nothreads.zip "$engine/web_release.zip"
