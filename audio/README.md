# Sound of One Wrong Pin

Every file here is written by `tools/audio/make.py`, from oscillators and noise. There are no samples, no recordings and no outside source, so there is nothing to license and nobody to credit. The game may be sold with them.

- `music.ogg` is one round of 24 bars at 104 beats a minute in D minor. Its end leads into its beginning.
- All other files are effects, brought to the same loudness. `scripts/sound.gd` holds the balance between them.
- To change one, edit its line in `sounds()` and run `python3 tools/audio/make.py NAME`.
