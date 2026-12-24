# One Wrong Pin

A portrait puzzle game about a nervous miner, a treasure chest and the consequences of pulling the wrong pin.

**Development kit** · Five concept boards, reference art, pin locations, Godot 4 puzzle logic and headless tests. Level 13 is playable: one way to win, three ways to lose. Levels 14 to 17 are rules and concept art so far.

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

Check the level 13 board, then play it through with scripted fingers: every ending, drags, pause, hints and a restart in the middle of each motion.

```sh
godot --headless --path . --import
godot --headless --path . --script tests/check_board.gd
godot --headless --fixed-fps 60 --path . --script tests/check_play.gd
```

## Play

Open the folder in Godot 4.8 and run it. Tap a ring, or drag it outward, to pull its pin. A mouse works too. The bulb pulses the next good ring, the top buttons pause and restart.

Record a run as a video (needs a display or `xvfb-run`):

```sh
godot --path . --write-movie win.avi --fixed-fps 60 --script tools/record.gd -- lava water gate
```

## Android test build

The export preset is in `export_presets.cfg`, without any keys. In the Godot editor settings, set the Java SDK, the Android SDK and a debug keystore, and install the 4.8 export templates. Then run:

```sh
godot --headless --path . --export-debug "Android Debug" build/one-wrong-pin-debug.apk
```

Keystores and builds are ignored by Git.
