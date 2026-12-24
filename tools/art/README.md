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
cd tools/art/campaign && python3 level_101.py && python3 level_102.py && python3 fluids.py && python3 level_15.py && python3 level_14.py && python3 vista.py && python3 explorer.py && python3 level_17.py && python3 level_106.py && python3 level_108.py && python3 level_109.py && python3 props.py && python3 level_110.py && python3 level_111.py && python3 level_112.py && python3 level_113.py && python3 level_114.py && python3 level_115.py && python3 relight.py && python3 level_16.py && python3 level_117.py && python3 level_118.py && python3 level_119.py && python3 level_120.py && python3 finale.py
```

| Script | Result |
| --- | --- |
| `kit.py` | Masks, mattes, moving and mirroring painted parts, brick walls, cooled stone |
| `vista.py` | The open cave behind low boards with its moonlit gate, and the moonlight. Run it after `level_14.py`, whose hall it borrows |
| `gallery.py` | Posts, paved floor and water tower shared by levels 1 and 2 |
| `level_101.py`, `level_102.py` | Masonry, walls, liquids and light maps of one board |
| `fluids.py` | Falling liquids of levels 2, 7 and 8. Give a name to bake only one |
| `level_15.py` | Level 4: the empty hall, the giant in parts, boulders and planks |
| `level_14.py` | Level 5: the empty hall with the key's opening, press, gear, stop stone, door, key and both chests |
| `level_106.py` | Level 6: the hall with two towers, rail, cart, wheel, ore and seesaw, and the shared chain |
| `level_17.py`, `explorer.py` | Level 7: the empty hall, water, iron strips and heat maps, and the second explorer in parts |
| `level_108.py` | Level 8: the lock with its drain and tunnel, logs, rope and iron parts. It borrows the towers of `level_106.py` |
| `level_109.py` | Level 9: the hall with a recess, bell, bars, fish and the crocodile's tail. It borrows the hall of `level_15.py` |
| `mason.py`, `props.py` | The building kit for boards without a painting, and their moving pieces |
| `level_110.py` to `level_115.py`, `relight.py` | Levels 10 to 15, and the lit halls of levels 6, 8 and 9 |
| `level_16.py`, `level_117.py` to `level_120.py`, `dock.py` | Levels 16 to 20. `dock.py` is the dry dock of levels 17 and 19. `pins_look.py` draws the pins on a finished hall to judge a layout |
| `finale.py` | The gate into the morning on the completion view |
