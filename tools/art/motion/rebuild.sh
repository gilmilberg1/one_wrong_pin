#!/bin/sh
# Regenerate everything that moves: puppet parts, stone repairs, cooled rock,
# steam, the far cave and the baked liquids. Run from the repository root after
# tools/art/rebuild.sh. Takes a few minutes, most of it for the liquids.
set -e
ROOT=$(pwd)
WORK=$(mktemp -d)
cp "$ROOT"/tools/art/pm.py "$ROOT"/tools/art/polys.py "$ROOT"/tools/art/motion/*.py "$WORK"
mkdir "$WORK/rig" "$WORK/art_out" "$WORK/bake"
cd "$WORK"
export ONE_WRONG_PIN="$ROOT"
for step in miner croc lava_art props masonry_fix tall; do python3 "$step.py"; done
for liquid in lava water plug; do python3 fluid.py "$liquid"; done
for f in rig/miner_*.png; do n=${f#rig/miner_}; cp "$f" "$ROOT/art/shared/miner/$n"; done
cp rig/croc_lower.png "$ROOT/art/level_13/crocodile_lower.png"
cp rig/croc_upper.png "$ROOT/art/level_13/crocodile_upper.png"
for f in bridge bridge_heat plug plug_heat light_map masonry_open lava_bubble; do cp "art_out/$f.png" "$ROOT/art/level_13/"; done
for f in steam coin btn_blank icon_play icon_retry cave_far cave_sides cave_ceiling icon icon_front icon_back; do cp "art_out/$f.png" "$ROOT/art/shared/"; done
cp art_out/lava_flow.png art_out/water_flow.png bake/*.png "$ROOT/art/fluids/"
echo "Motion art rebuilt. Scratch files are in $WORK"
