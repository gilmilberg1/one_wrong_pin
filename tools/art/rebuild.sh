#!/bin/sh
# Regenerate every runtime layer. Run from the repository root.
set -e
ROOT=$(pwd)
WORK=$(mktemp -d)
cp "$ROOT"/tools/art/*.py "$WORK"
mkdir "$WORK/out"
cd "$WORK"
export ONE_WRONG_PIN_REFS="$ROOT/references/"
python3 consensus.py
python3 wall.py
for actor in miner chest croc; do python3 cut.py "$actor"; done
python3 build.py
python3 post.py
for f in masonry chamber_wall trench_floor crocodile glow_lava glow_chest water lava; do cp "out/$f.png" "$ROOT/art/level_13/"; done
for f in cave lake lake_glint rocks_left rocks_right miner chest pin_long pin_gate glow_soft ember mist btn_pause btn_restart btn_hint hud_rule; do cp "out/$f.png" "$ROOT/art/shared/"; done
echo "Layers rebuilt. Scratch files are in $WORK"
