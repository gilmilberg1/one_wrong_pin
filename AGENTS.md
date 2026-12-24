# One Wrong Pin · Agent handoff

## Status

**Campaign levels 1 to 15 are playable in one session** (boards 101, 102, 13, 15, 14, 106, 17, 108, 109 and 110 to 115), version 0.17.0. The plan is [docs/campaign/README.md](docs/campaign/README.md) with [acceptance.json](docs/campaign/acceptance.json). It supersedes every older level number in this file. Positions 16 to 20 are next.

- **Position and board ID are two things.** `scripts/campaign.gd` holds the order. The HUD, the picker and Next use the position, 1 to 20. Rules, `pins.json`, scenes, art folders and `best_pulls` use the board ID, which never changes. To add a board: rules, pin coordinates, a scene, its line in `Campaign.SCENES`, its loss words in `Hud.LOSS_TEXT`.
- **Entry points:** `scenes/main.tscn` starts the game. `scripts/main.gd` fits the layers, routes fingers and swaps boards. Set `Main.start_board` to open one board directly. `scripts/board.gd` is the base for every level: state, lock, hint, clock. `scripts/cave_board.gd` adds what the campaign boards share: lamp, chest light, lifted gate, the look back, the coins, the tossed helmet, thrown arcs and splashes. `scripts/level_*.gd` hold only choreography. The crocodile board still extends `Board` directly and was not changed.
- **Saves:** `scripts/progress.gd`. A phone that beat the crocodile before the campaign keeps that result under board 13, starts at level 1 and may pick level 3. `campaign/current` is where the app opens again.
- **After a win** the round button leads to the next position and the top button replays. After the last playable board it replays and says that more levels are coming. The pause screen has one coin per playable position.
- **Reuse:** `miner.gd` (moods, walk, hop, soot, `look_back`, `turn`, any `size`), `skinned_sprite.gd` with `shaders/skin.gdshader` (four-bone cut-outs), `cartoon_eye.gd`, `baked_fluid.gd`, `fx.gd`, `pin.gd`, `pin_input.gd`, `hud.gd`.
- **Level 4, board 15:** `level_15.gd` and `giant.gd`, a skinned body with loose head, jaw, brows and eyes and five moods. The planks and their pin sit 36 art pixels higher than in the painting, so that the walk is level. Two stone gutters in the pit take the boulders away, so the planks survive. The giant falls only with the bridge, otherwise he hides in the doorway.
- **Level 5, board 14:** `level_14.gd`. `_travel` alone moves the press, stretches its rod and turns the gears. Changes to the painting: an opening and a sloping stone under the key, a closed chest until the key turns, the gate 30 pixels further right, one spike less on top so the press passes under the hanging stone, and a riveted one-way door that drops behind the miner.
- **Level 6, board 106:** `level_106.gd`. The walkway is one seesaw, a spring that looks for `_tilt_target`. The cart rolls along `_way`, then becomes a child of the beam, so its weight and the caught stone move with it. The chest stands on the pillar in the middle.
- **Level 7, board 17:** `level_17.gd` and `explorer.gd`. The explorer extends `Miner` and only swaps parts, joints and helmet, plus braid and lashes. A new figure can do the same. The heat of the tank shows as two iron strips (`shaders/hot_iron.gdshader`) that lead from the lava down to both landings and go dark with the water. Change to the painting: these strips are not in it.
- **Level 8, board 108:** `level_108.gd`. `_level` is the height of the water and carries everything: pool, tunnel, raft. The raft is ten logs that start as a bundle and roll out on landing. The falling water is one simulation cut into two sheets, `lock_fall` and `lock_surge`.
- **Level 9, board 109:** `level_109.gd`. The crocodile sits in `Beast`, which mirrors it, scales it and moves it between three layers: road, recess behind the arch, and in front of everything. Move it with `_move_to_layer`, because `reparent` turns a mirrored node upside down. `tail.png` continues the body, which the painting hides in water. When the cage falls first, the door knocks the bait rod out, so that no rod lies across the bars.
- **Levels 10 to 15** extend `scripts/stage_board.gd`: lanterns that flicker, `_ways` for floors that climb, a key that somebody carries, a chest that it opens, the hot channel, `_give_up`. `scripts/guarded_board.gd` adds the giant, the padded cart and the rock for boards 110 and 115. `scripts/stream.gd` is falling water of any length, `shaders/tank.gdshader` a tank that empties.
- **Their scenes are written by a script.** Edit `tools/scenes.py` and run `python3 tools/scenes.py 113`, not the `.tscn`. The board script holds all motion.
- **Level 10, board 110:** `_ways` picks deck or lane. The tongue points at the way he will take. **Level 11, board 111:** `_floor` is the height of the lift and moves chains, weight and passenger. The pin in its floor travels along with `Pin.carry`. **Level 12, board 112:** `_target` is the tilt in marks, the pointer shows it on the dial, the green mark is where the bell may ring. **Level 13, board 113:** the rules count `teeth`, `_take_a_tooth` breaks one off and burns a third of the cord. At zero the powder goes off, whatever was pulled. **Level 14, board 114:** `_hanger` runs on the rail, `_bucket` hangs below it, the wet stain on the wall marks the spot. Draining after the water was poured is harmless. **Level 15, board 115:** the pen is a hole in `hall.png` with the wall, the bars and the caged crocodile behind it, in `Lair`.
- **Springs:** use `Spring.step`, never one step of your own per frame. A frame longer than about 70 ms made such a spring run away, and the miner vanished until the next try. That was in every build up to 0.16.1. `-- every:109` with `--fixed-fps 6` checks it.
- **Rules first:** `Board.pull` asks `Rules.apply_pin`, then `_play(previous, next, pin_id)` shows the way there. No scene decides an outcome.
- **Art of the new boards:** `tools/art/campaign/` assembles it from the paintings in `references/`, layer by layer. `kit.py` has the helpers, `vista.py` the open cave with the moonlit gate behind boards that leave the middle free, `fluids.py` the falling water. No cross shapes in any art, effects included, the owner's rule. The small post on the upper left aqueduct of the paintings looks like one, so never paint that corner back.
- **Boards without a painting:** `mason.py` is the way to go. It lays walls, arches, columns, ledges, windows, lanterns, moss and mushrooms cut from the paintings and lights them (`Hall`, see `level_113.py`), `props.py` makes the moving pieces from painted iron, wood and gold. It keeps its parts in `mason_*.pkl` in the temp folder, so delete those after changing a cut-out. `relight.py` writes the halls of 106, 108 and 109 on top of their own scripts. The owner rejects flat code-drawn art and large dark empty walls.
- **Liquids:** baked flipbooks. The fluid, heat and light maps need `process/fix_alpha_border=false`, because their channels are data.
- **Size:** the large hall pictures are imported as WebP at 0.95 (`compress/mode=1` in their `.import`), which saves about 0.9 MB each and cannot be told apart at 720 x 1600. Do the same for a new `hall.png`. Data maps and flipbooks stay lossless.
- **Time:** shaders read the global `board_time`, never `TIME`, so a pause freezes them too. Wait with `Board.wait` and `Board.cue`, which end with the board, so a restart leaves nothing behind.
- **Right-to-left phones:** Godot mirrors `Control` nodes there. The layout is pinned in `project.godot` and every new `Control` needs `layout_direction = 2`.
- **Compile before play:** a phone compiles an effect when it is first drawn and freezes meanwhile. `Main._open` draws everything of a board once behind the shade. A new effect must be reachable from `Board.warm_up`, and its material must be kept, not recreated.
- **Judge the look at 720 x 1600, never from a larger video scaled down.** Test with `--rendering-driver opengl3_es --language he --resolution 720x1600`. Art drawn far below its painted size uses `shaders/smooth.gdshaderinc`.
- **Speed readout:** the pause screen shows real frame times and the graphics chip. It is there for test builds.

### Tests, all on desktop Linux with Godot 4.8 stable

~~~sh
godot --headless --path . --script logic/check_rules.gd
godot --headless --path . --script tests/check_board.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_play.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_campaign.gd
~~~

0 failures in every suite for 0.17.0, the play suite in English and Hebrew. Run the parts of the campaign suite side by side, for example `-- board:108` and `-- progress`. `check_campaign.gd` plays every example run of `acceptance.json` with real touches, plus fresh and older saves, Next, replay, the picker, double taps, restarts in the middle of a motion and pause. `-- every:113` plays every order of pulls that the rules of a board allow. That was done for all 15 boards at 6 and at 9 frames a second, and at 60 for boards 106 and 108 to 115. An error about a scene that fails to load after the last line only means that the test quit while the next board was loading. The exported package was played to a win on all 15 boards, OpenGL ES, Hebrew, 720 x 1600, real time on a desktop software renderer (100 to 200 ms a frame there, so it says nothing about the speed on a phone). **No build since 0.13.3 has been confirmed on a phone.**

### Visual gaps

The miner exists in one crouched pose, so his legs and body stay crouched when he looks back or turns. The crocodile backs away instead of turning round. The giant keeps his arms folded, also while he is hit, falls or walks backwards into his doorway. The key jumps to the miner's chest, because his hands cannot close around it. The mine cart, seesaw, raft, bell, bars and fish have no painting. They are put together from painted wood, iron and gold or drawn in code, and the fish and the cart look the least painted. On the newer boards the wheel with the teeth, the red exhaust, the padding of the cart, the scale and its dial are built from painted gold and iron and still look smoother than the paintings. Characters are smaller there, because the boards hold more. The fire of board 113 is made of the steam puffs in warm colours. The crocodile turns by flipping over in a sixth of a second. Prompts for the missing poses and pieces are at the end of ART_PROMPTS.md.

### Next

Positions 16 to 20: board 16 has rules and a painting, boards 117 to 120 have neither. The APK is 46.3 MB with fifteen levels. The six new boards added about 0.45 MB each.

## First milestone, kept for reference

The milestone below, a playable board 13, is built and stays here as its acceptance list. Level numbers from here on are the old ones, which are board IDs today. The first verified commit of the puzzle logic is [11dab57](https://github.com/gilmilberg1/one_wrong_pin/commit/11dab57372eb344e978fd8d0e72ad5a212cead54). At that commit the repository contained the five puzzle definitions, a solver, tests and concept art. There was no `project.godot`, game scene, production sprite set, touch controller or Android build.

Check `git status --short` and `git log -5 --oneline` before editing. If someone has since built part of the game, run it and continue from the first unfinished step. Preserve changes from other contributors.

The goal is a portrait mobile game made entirely of pull-pin rescue puzzles. Open directly on the puzzle. Keep the moody blue cavern, expressive miner, glowing materials and gold rings consistent across levels. Leave accounts, monetization and unrelated minigames out of this build.

## Read before implementing

| File | What to use it for |
| --- | --- |
| [CODEX_PROMPT.md](CODEX_PROMPT.md) | Full implementation brief, visual requirements, level corrections and delivery criteria |
| [README.md](README.md) | Board gallery and headless test command |
| [references/12-style.png](references/12-style.png) | Chosen art direction. Level 12 is a style reference only |
| [references/13.png](references/13.png) through [17.png](references/17.png) | Five board compositions. Inspect each image at full size before building that scene |
| [ART_PROMPTS.md](ART_PROMPTS.md) | Prompts for consistent concept art |
| [logic/rescue_rules.gd](logic/rescue_rules.gd) | Deterministic outcomes and shortest-path hints |
| [logic/pins.json](logic/pins.json) | 23 approximate ring centers and rod endpoints in 941 × 1672 art coordinates |
| [logic/check_rules.gd](logic/check_rules.gd) | Executable regression suite, wins, losses and alternate solutions |

## Reproduce the baseline

Run this from the repository root before and after changes.

```sh
godot --headless --path . --script logic/check_rules.gd
```

Verified with Godot 4.8 stable. The command exited 0 with `Failures = 0`. These tests exercise the rules and pin data. Touch input, animation, physical clearances and performance still need verification in a running game.

| Level | Pins | Minimum pulls | What the scene must make clear |
| --- | ---: | ---: | --- |
| 13 · Cistern | 3 | 3 | Lava drives the crocodile away. Water makes a bridge. Opening the gate starts the crossing |
| 14 · Crusher | 3 | 3 | Drop the stop block first. Give the key a clear chute to the miner before the one-way gate |
| 15 · Giant | 3 | 2 | Rocks scare away the troll. The bridge support must stay in place |
| 16 · Sluices | 10 | 7 | Route both materials inward and mix them before releasing the slab. Open the far gate before the hero crosses |
| 17 · Double rescue | 4 | 3 | Cool the landing. Either explorer can go first. Both must arrive |

## First playable build

1. Create the Godot project at the repository root if missing. Set a portrait main scene and launch level 13. Use typed GDScript, English comments and documentation for all scripts and public methods.
2. Build one shared board scene and HUD. Separate the cave, walls, actors, hazards, treasure, pins and effects into reusable layers. Flat PNGs are visual references. Do not simulate gameplay by overlaying buttons on screenshots.
3. Load the level 13 pin IDs from the JSON. Each tuple is `[ring_x, ring_y, tip_x, tip_y]`. Use the same transform for drawing and input. Separate the two close left handles, support touch and mouse, and accept taps in the hollow ring centers.
4. Start with `Rules.initial(13)`. Pass an available pin ID into `Rules.apply_pin(state, pin_id)`. Animate the transition from the old state to the returned state. Lock competing pulls until the animation settles. Resolve `playing`, `lost` and `won` from the returned status. Use the loss reason to show the consequence. Avoid duplicating the rules in scenes.
5. Connect the bulb to `Rules.shortest(state)`. Highlight only the first suggested pin. Pause must freeze motion. Restart must cancel pending callbacks and restore the full initial board.
6. Play through `lava → water → gate`. Test `water` first, `gate` first and `lava → gate` as three distinct failures. Restart during a fall, try a double tap and verify that each gesture triggers at most one move. Compare a screenshot against the reference at 360 × 800 and 1080 × 1920.

## Continue through level 17

Reuse the level 13 components. Apply the geometry corrections in the brief, especially the level 14 key chute and level 16 channels. Preserve alternate winning orders. Add progression, replay, the compact level picker, local best scores and completion. Add scene tests alongside the existing rules suite. Test at least one win and loss on each board. Prepare the Android debug export when the SDK and templates are available. Keep credentials and generated caches out of Git.

## Leave a useful handoff

At the end of each implementation session, update the status at the top of this file. Record the last playable level, changed entry points, commands run, results, remaining visual gaps and the next concrete task. Distinguish desktop runs from actual phone tests. Report progress to the user in Hebrew.
