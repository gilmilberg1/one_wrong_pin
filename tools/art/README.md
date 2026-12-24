# Art layers

These scripts cut the runtime layers of level 13 out of the paintings in `references/` and rebuild what was hidden behind each piece. They are only needed to regenerate `art/`. The game never loads them.

```sh
python3 -m pip install numpy scipy numba pymatting opencv-contrib-python-headless
sh tools/art/rebuild.sh
```

| Script | Result |
| --- | --- |
| `consensus.py` | Pixels that several boards share, used for clean cave, rocks and buttons |
| `wall.py` | The dark back wall of all chambers |
| `cut.py` | Soft mattes for the miner and chest (level 12, drawn larger there) and the crocodile |
| `build.py` | Masonry, water, lava, light layers, cave, lake, rocks, floor, pins and HUD parts |
| `post.py` | Final touches on the actors |

`polys.py` holds the hand-traced outlines and `pm.py` the patch-based fill.

## Moving parts

`motion/` builds on those layers. Run it from the repository root after `rebuild.sh`:

```sh
sh tools/art/motion/rebuild.sh
```

| Script | Result |
| --- | --- |
| `miner.py`, `croc.py` | Puppet parts, with the paint each part was hiding filled in |
| `masonry_fix.py` | Clean stone where the pins used to be |
| `lava_art.py` | Seamless lava and water surfaces, colours measured on the boards |
| `props.py` | Cooled bridge and plug, steam, light map, mouths, coin, buttons, launcher icon |
| `tall.py` | Ceiling, side galleries and the far viaduct for tall phones |
| `fluid.py` | Liquid motion as flipbooks: amount, velocity and foam per frame |

## Campaign boards

`campaign/` assembles the boards that were added with the campaign. Each script writes straight into `art/`.

```sh
cd tools/art/campaign && python3 level_101.py && python3 level_102.py && python3 fluids.py && python3 level_15.py && python3 level_14.py && python3 vista.py
```

| Script | Result |
| --- | --- |
| `kit.py` | Masks, mattes, moving and mirroring painted parts, brick walls, cooled stone |
| `vista.py` | The open cave behind low boards with its moonlit gate, and the moonlight. Run it after `level_14.py`, whose hall it borrows |
| `gallery.py` | Posts, paved floor and water tower shared by levels 1 and 2 |
| `level_101.py`, `level_102.py` | Masonry, walls, liquids and light maps of one board |
| `fluids.py` | Falling water of level 2 |
| `level_15.py` | Level 4: the empty hall, the giant in parts, boulders and planks |
| `level_14.py` | Level 5: the empty hall with the key's opening, press, gear, stop stone, door, key and both chests |
