# One Wrong Pin

A portrait puzzle game about a nervous miner, a treasure chest and the consequences of pulling the wrong pin.

**Development kit** · A Godot 4 game in the making. The first fifteen levels of the [20-level campaign](docs/campaign/README.md) are playable. The concept boards below carry their board IDs, not their place in the campaign.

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

The expected minimum pull counts for boards 13 through 17 are **3, 3, 2, 7, 3**. A successful run prints `Failures = 0` and exits with code 0.

[Rules and hint search](logic/rescue_rules.gd) · [Test suite](logic/check_rules.gd) · [23 ring centers](logic/pins.json)

Check every playable board, then play them with scripted fingers: every ending, saves, the way from level to level, drags, pause, hints and restarts in the middle of a motion.

```sh
godot --headless --path . --import
godot --headless --path . --script tests/check_board.gd
godot --headless --fixed-fps 60 --path . --script tests/check_play.gd
godot --headless --fixed-fps 60 --path . --script tests/check_campaign.gd
```

## Play

Open the folder in Godot 4.8 and run it. Tap a ring, or drag it outward, to pull its pin. A mouse works too. The bulb pulses the next good ring, the top buttons pause and restart.

Record a run as a video (needs a display or `xvfb-run`):

```sh
godot --path . --write-movie win.avi --fixed-fps 60 --script tools/record.gd -- board:13 lava water gate
```

## Android build

The current signed build is [download/OneWrongPin.apk](download/OneWrongPin.apk).

The export preset is in `export_presets.cfg`, without any keys. In the Godot editor settings, set the Java and Android SDK paths, and install the 4.8 export templates. Raise `version/code`, pass the signing key through the environment, and export:

```sh
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=... GODOT_ANDROID_KEYSTORE_RELEASE_USER=... GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=...
godot --headless --path . --export-release "Android" build/OneWrongPin.apk
```

Sign every version with the same key, or phones refuse to update. Keystores and builds are ignored by Git.
