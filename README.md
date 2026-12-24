# One Wrong Pin

A portrait puzzle game about a nervous miner, a treasure chest and the consequences of pulling the wrong pin.

**Development kit** · Five concept boards, reference art, pin locations, Godot 4 puzzle logic and headless tests. The opening board of level 13 runs as a layered Godot scene. Pulling pins is still to be built.

## Start here

Give Codex the [implementation brief](CODEX_PROMPT.md) in this repository. The [art prompts](ART_PROMPTS.md) and [style reference](references/12-style.png) describe the shared art direction. The source images are concept illustrations. Each interactive object needs its own layer.

| 13 · Cistern | 14 · Crusher | 15 · Giant |
| --- | --- | --- |
| ![Crocodile](references/13.png) | ![Spiked wall](references/14.png) | ![Troll](references/15.png) |

| 16 · Sluices | 17 · Double rescue | 12 · Style guide |
| --- | --- | --- |
| ![Ten pins](references/16.png) | ![Two explorers](references/17.png) | ![Original reference](references/12-style.png) |

## Check the rules

From this directory with Godot 4 on PATH (verified with 4.8 stable), run the following command. No editor import or graphical display is required.

```sh
godot --headless --path . --script logic/check_rules.gd
```

The expected minimum pull counts for levels 13 through 17 are **3, 3, 2, 7, 3**. A successful run prints `Failures = 0` and exits with code 0.

[Rules and hint search](logic/rescue_rules.gd) · [Test suite](logic/check_rules.gd) · [23 ring centers](logic/pins.json)

Check the level 13 board and render it to an image (the second command needs a display or `xvfb-run`):

```sh
godot --headless --path . --import
godot --headless --path . --script tests/check_board.gd
godot --path . --resolution 1080x1920 --script tools/capture.gd -- board.png
```

The logic models discrete puzzle outcomes. Collision geometry, visual feedback and touch handling need separate play testing.
