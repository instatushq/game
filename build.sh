#!/bin/bash

mkdir -p build
[ ! -f build/.gdignore ] && touch build/.gdignore
godot --headless --export-release "WebGL" build/index.html
godot --headless --export-patch "Mini games" build/games.pck --patches build/index.pck
godot --headless --export-patch "Music" build/music.pck --patches build/index.pck,build/games.pck
mkdir -p build/music build/game
cp music/*.ogg build/music/
cp -r build/* build/game/
rm -rf build/game/game
sed -i '' 's/<meta charset="utf-8">/<base href="\/game\/" \/>\n<meta charset="utf-8">/' build/index.html