# One Wrong Pin · Agent handoff

## Status

**Opening board of level 13 is up for the owner's review. No level is playable yet.** The look needs an OK before motion and pulls are built on it.

- **Entry points:** `scenes/main.tscn` starts the game, `scenes/level_13.tscn` holds the layers, `scenes/hud.tscn` the shared header and hint button. `scripts/board.gd` loads pins from `logic/pins.json`, `scripts/main.gd` fits the layers to the screen, `scripts/pin_input.gd` finds the ring under a finger but is not connected yet.
- **Art:** every layer is cut from the paintings in `references/`. See [tools/art](tools/art/README.md).
- **Changed on purpose:** dry trench, the lava and gate rings moved apart in `logic/pins.json` (at least 48 dp between centers at 360 dp width), and no star glints, because the owner wants no cross shapes in any art.
- **Ran on desktop Linux, Godot 4.8 stable:** rules suite 0 failures, `tests/check_board.gd` 0 failures, captures at 1080 × 1920, 720 × 1600 and 360 × 800. Nothing has run on a phone.
- **Visual gaps:** the miner and the crocodile are single cut-outs without separate limbs or eyelids. The orange light painted on the stone does not react when lava leaves. The cave behind the board is soft mist on tall screens.
- **Next:** after the OK, connect input to `Rules.apply_pin`, then animate lava, water and gate with their three losses.

## Resume here

The next milestone is **a playable level 13 in Godot 4**. The last verified implementation commit is [11dab57](https://github.com/gilmilberg1/one_wrong_pin/commit/11dab57372eb344e978fd8d0e72ad5a212cead54). At that commit the repository contained the five puzzle definitions, a solver, tests and concept art. There was no `project.godot`, game scene, production sprite set, touch controller or Android build.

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
