# One Wrong Pin · Agent handoff

## Room 16 casts its bridge in a mould, 0.34.0

- **The mould, board 16.** Iron lines both slopes and the walls of the bowl (`Mould/Lining*`), and two leaves on bosses are its floor (`Mould/Leaf*`), held up by the rod of `basin`. Pulling it lets the leaves swing down (`LEAF_OPEN`) and the slab falls into the gap. The same iron makes the seat below. Parts from `tools/art/campaign/mixing.py`.
- **Seven pins at first.** `water_out`, `lava_out` and `drain` are traps and wait for the first win with their two pipes. Until then the seat stands on a stone pillar (`Shaft/Pillar`). `Extras.TRAPS` now holds a list for each board, and a try saved with a trap already pulled shows them at once (`Expedition.knows`).
- **The look ahead** shows the slab in the mould when a pull will bring water and lava together, and the fall into the gap when the miner would leave too early.
- **Gold ladder:** the finishes come at 100, 200, 300, 400 and 500, because a perfect campaign brings 500 (`Expedition.haul_goal`, `vault_goal`, counted from the balance). Every step is lower than or the same as before, so nobody loses one. A haul from an older build that paid more counts as its own goal.

## The amber is gone, stars are simple, 0.33.0

The owner did not understand what the small stone was for and said on Dec 27 to take it out.

- **What left the game:** the stone, what caught it, and the fifteen silver pins that only moved it, listed by board in `ExpeditionRules.RETIRED`. What stayed in `EXTRA`: the four discoveries, the second outlet of 114, the sling of 108 and the basket of 109. In room 5 `echo` shakes the diamond loose and `tray` catches it, so `tray` can be used only after `echo`. `TRAPS` still wait for the first win.
- **Stars** (`stars(state, faultless, unaided)`): one for a win, one for a win without a mistake, one for a win without a hint. The last two do not depend on each other. A mistake is a defeat or a restart after a pull. The place of a star on the win screen is its meaning, and `Copy.missed` says in a few words which one is missing. The fox decides no star. The hint and restart questions say what they cost.
- **Gold:** 15 for a win and 5 more with all three stars, as much as before with the amber. A perfect campaign brings 500.
- **`BESIDE`:** a pin that hints and plans leave alone because the room is won without it (`weir`).
- **Old saves** (`Expedition._lay_down`): stars, gold, vault and diamonds stay. An open try is played again without the retired pins. Where that ends differently (17 of the 4,121 runs the old rules allow, all defeats by such a pin) the room starts again free of charge. `Album.without_amber` does the same for recorded defeats.
- **Room 18** still has two ways, but the long one has no reward of its own any more.
- The older sections below and the documents in `docs/campaign` still speak of the amber. This section wins.
- **State of the tests:** all suites, all routes on the real scenes and the truth test of the look ahead. Saves made by the package of 0.32.0, ten of them in the middle of a room and one finished campaign, opened and could be won. Desktop only.

## Room 17 shows what pulls the ferry, 0.32.0

- **Two bags of sand, board 117.** The cable, the capstan and the cleats are gone. A rope leads from each side of the ferry over a wheel to a bag under the bank (`Cable/RopeLeft`, `RopeRight`, `BagLeft`, `BagRight`), and a pin holds each bag. The bag that falls brings the ferry to its own side, the left one is the heavier. `return` now sits at the lower right, `dock` at the lower left. The rules, the ids and the order of the rescue are the same.
- `_drop_the_bag` first lets the bag fall and tightens the rope, and only then the ferry moves. `_rope_way` draws a rope in every state: lying ready on the floor before the ferry has fallen, slack, tight, or torn off by the wave (`_torn`).
- **The goal.** Two lamps by the chest are dark (`Scenery/IsleLamp0`, `IsleLamp1`). One lights for each of the two who arrives (`_light_up`).
- An empty ferry passes below the island, so `dock` without her takes it back to the left bank for good.
- `drain` is a trap and waits for the first win (`Extras.TRAPS`).

## Room 18 shows what holds the lift, 0.31.0

- **The wheel, board 118.** The lift hangs on a toothed wheel right above it (`Links/Winch`, `_hang_the_winch`). The pin locks the wheel through the keystone. Its id is still `bell`, in the rules, the saves and the cases, though the bell and its alcove are gone. `_free_the_wheel` lets the chains run, and the lift stops for whoever is outside.
- **Two ways, one goal.** The chest stands in a cell with bars (`Doorway`). The rope of the lock goes straight down to them, the chain of the stone button runs along the front of the floor to them.
- **The right side.** `catch` drops a stone block at the end of the rail and comes from the side, so that it does not look like `cart`. Her button holds the cart by a rope (`Leash`) that is slack until she stands on it. The rock lies in straw.
- `floor` is a trap and waits for the first win (`Extras.TRAPS`).

## Rooms 13 and 15 say what they are about, 0.30.0

- **Room 13, board 113.** The trolley hangs on a thick rope (`TIE`, `_hang_the_rope`): from its tail up through two holes in the stone and over a pulley to the hook under the striker. The cord runs through the same hook, so the first spark bites through the rope and then goes on to the barrels. The burnt rope falls away completely. Two gold rings mark the thirds of the cord. A trolley pulled too early hangs on the rope and loses its axle. The rope crosses no rod: the rings of `guard`, `pouch` and `vent` moved to the left of it.
- **Room 15, board 115.** Holding `rocks` shows the whole way: his head, the bounce, and then the cracked bridge that breaks or the straw in the cart. The cart stops on the bridge (`cart_stop` 540, `CART_BACK` a little to the rear, the miner walks past in front of it) and hides nobody. The giant feels the pain, turns and runs out of a lit door and round the corner (`Doorway` clips him).
- **A painted run for the giant.** Put `giant_run.png` into `art/level_15/` as described at `Giant.running`, and it takes the place of the folded arms while he runs. Without it he runs as he is.
- **Traps wait too.** `Extras.TRAPS`: the red pipe of 113 and the rod under the bridge of 115 are never part of a rescue. They come with the silver pins after the first win.
- Two boards share `GuardedBoard`: its `bounce` is the time and height of the rock's jump. `tools/art/campaign/rooms.py` makes the straw and the cracks.

## Hold to look, tap to pull, 0.29.0

The owner's words on Dec 27: a long press shows, a short press pulls. The same for everybody, without a setting.

- **`PinInput`:** a tap under 0.22 seconds pulls at once. A finger that rests longer only looks (`looking()`), letting go pulls nothing. While it looks it may wander 48 dp before the picture goes, and a pull out of a look needs 36 dp instead of 24, so a trembling finger neither loses the picture nor pulls. A quick drag works as before. CONFIRM TAPS, its CANCEL button and the selected ring are gone, and `options/confirm_taps` in an older save is ignored.
- **The lesson, `scripts/lesson.gd`:** in room 2 a golden hand comes to the water ring, presses it and stays, a circle fills around the ring and the room shows what would move, then it lets go and nothing has happened. No words. It comes at most twice in a visit, any touch ends it, and once somebody has looked for 0.45 seconds anywhere (`options/knows_look`) it never comes again. Not in room 1, where there is nothing to choose, and not from room 3 on, where it would give the first move away. Tests and films set `Lesson.offered = false`. The hand is `props.py hand`.
- **Repaired:** in 0.28.0 the great collapse of level 3 broke off for a player who had never won that level, because its `pan` pin was not there yet. The suites counted no failure, only the log had `SCRIPT ERROR`. **So search every log of a suite for `SCRIPT ERROR` too.**

## Clear pins, built in 0.28.0

The owner said on Dec 27 that he never knows what a pin is for, apart from the one that frees the miner, and that it is hard to tell what a pull will do. His recording of level 14 shows it: he pulled the secret `weir` without a clue, and won by it. He saw the answer on board 114 first, sent a green button back, and then said yes to all 20 rooms.

- **`scripts/glimpse.gd`, a look ahead while a pin is held:** the room goes dark, the thing the pin holds gets a bright rim, dots run along its way, a pale copy waits where it comes to rest. A quick tap never shows it, letting go puts everything back. It shows the next physical step only, never whether that is good or bad.
- **One teller per board, `scripts/glimpse/board_ID.gd`,** says what to show from the state of the board alone: `rim`, `way`, `ghost`, `bright`, `figure`, `light`, and the short forms `moves`, `shifts`, `arrives`, `swings`, `walks`, `sets_out`, `pours`. `dock.gd` serves 108, 117 and 119, `clock.gd` the breaking tooth of 113 and 119, `crush.gd` the press of 119 and 120, which any first pull but `stop` starts (board 14 has its own). The copies are pictures in a `CanvasGroup`, no node of the board is ever touched.
- **It must not lie.** Every copy and figure is a claim: node, point, place. `tests/check_glimpse.gd` holds every pin in every position a player can reach, then really pulls it and wants the thing to pass within 40 units of the promised place. Change a motion and the teller has to follow.
- **The dark is cheap:** `glimpse_dark.gdshader` counts the lights once for each pin into a picture a sixth of the size, `glimpse_veil.gdshader` lays it over the board. On the software renderer board 114 takes 50 ms a frame with a pin held against 57 before, 30 at rest. Not measured on a phone.
- **Fewer pins at first:** boards in `Extras.LATER` keep the pins and props of the expeditions back until the room was won once (`Expedition.knows`, `Board.plain`), and then show them in silver (`Pin.silver`). A saved try that already used one shows them at once. Hints leave them out by themselves. Exceptions: the sling of 108 is always there, the basket of 109 is there while the fox rides in it, and `Extras.EARLY` (110, 118) builds everything but the parts of the waiting pins, because the fox and the amber are also reached with the pins of the rescue.
- **Stars after the first win:** without the amber a first win gives one star. So a win beside the trip in a room that was won before raises its stars and keeps its hidden find (`Expedition._finish_aside`), never gold. The third star wants a visit without a mistake or a hint, `aside.failures` and `aside.hint`. The place of the purse says PLAY FOR STARS there, PRACTICE in a room that was never won.
- **What holds what can be seen:** the button of 114 and its rope, the chain from its weight to the tub, two buttons in 118 (boots for a person, `button_plain.png` for a weight) with a rope and a chain to the door, a chain from the weight to the lift in 111, a seat for the catch in 106, larger sockets in 108, 117 and 119, lighter bars in 109 and 115, a button for the partner on the lift of 120. `Edge` draws the dark outline of a rope that runs along points. Buttons and links come from `props.py button links`, cut out of the paintings.
- **His ruling on style, Dec 27:** a first version had a bright green button and rope and a red line. He found it completely different from the design. Helpers are made of what the room is made of, stone, gold, iron, wood and rope. Links are told apart by material and thickness, never by a bright colour.
- **Still open:** boards 110, 16, 119 and 120 are crowded, they get separate work.
- **State of the tests for 0.28.0:** all suites passed at 60 frames a second, `check_input.gd` also at 10. Session, home, bonus and play suites passed on the files of the exported package too. A save written by the code of 0.27.0, in the middle of level 14 with the silver `sieve` pulled, opened there with its gold, stars and vault unchanged. Desktop only.

## The trail, built in 0.27.0

LEVELS is one journey: a dotted way climbs through four paintings of the owner, from the cistern (1 to 5) through the Blue Trail (6 to 10) and the Old Works (11 to 15) to the Last Lift (16 to 20) and the morning light. He asked for it on Dec 27.

- **His paintings stay exactly as he painted them.** They are in `references/trail/`, the Blue Trail is the cave of level 13. He looked for cross shapes himself, wheels, gears, bracing and lanterns included, found none and said to erase nothing. The rule still holds for everything we draw: `check_home.gd` proves that the way never crosses itself.
- **`tools/home/trail.py`** joins them into one tall picture and cuts it into `art/trail/part_1.png` (lowest) to `part_4.png`. Between two places the ceiling of the lower one grows into the ground of the upper one along a broken edge, in the dark, and the cuts lie there. It prints `TALL`, `TOPS` and `CUTS` for `scripts/trail_map.gd`. Keep the parts imported as lossy (`compress/mode=1`), all four are 1.2 MB in the package. Only about the lowest and highest 130 rows of a painting are changed by a join, blend and shade, measured against the originals.
- **`scripts/trail_map.gd`:** the coins, the bends of the way and the side of the miner, in pixels of the single paintings. Every coin lies on a ledge, the way uses the painted stairs, rails and bridges. Change a place here only, the test checks distances, the miner and the edges.
- **`scripts/trail_page.gd`:** the page. `grab`, `drag`, `release` move it with the finger, after 9 dp the touch is a move and presses nothing. It slides on, stops under a finger, holds at both ends. The page opens at the level of the golden pin, where the miner (`Painted`, pose whistle) stands. The heading names the place in view, with its haul and NEW TRIP. The two ways at the lower edge glide to the neighbours (`walk:i`). A locked place lies in a dimmer light. Coins fade before they reach the words. The page fills the screen, so the home painting behind it is not drawn.
- **`scripts/level_coin.gd`** is one coin, shared with the cards.
- **The cards of 0.26 are still there:** `HomePages.TRAIL := false` brings `levels_page.gd` back for a comparison. The trail part of the test needs the trail.
- **Pictures:** `tools/home/trail_shots.gd`.
- **Cost, desktop software renderer:** a frame takes 34 ms at rest and while it moves, the home screen 35, the old cards 57. Textures 71 MB with all four parts, a board 73. Opening the page takes 92 ms, the cards took 37, because two paintings are read at once. Desktop only, nothing is known about the phone.

## Home screen, built in 0.26.0, new water in 0.26.1, slower in 0.26.2

The owner asked for it on Dec 26: the very first start leads straight into level 1, every later one opens a beautiful home screen, ready for a shop, a choice of levels and skins. He painted it himself and chose the title of one sketch with the idea of another: **the painting is the menu.**

- **Who sees it:** `Main._ready` asks `Main.is_known()` before the session opens. No save of any build: level 1, no menu. Otherwise `_open_home()`, and no board is loaded at all until the pin is pulled, so `Main.board` may be null. The house on the pause screen calls `go_home()`, which frees the board. Every pull is saved, so nothing is lost.
- **`scripts/home_screen.gd`:** golden pin and PLAY, chest = vault, crocodile = disasters, balloon = bonus rooms, his own backpack = levels, gear = settings. Places are pixels of the painting. `SPOTS` are the touch areas. Motion is one function of time, `_pose()`, so any moment of the pull can be looked at alone. Pictures are loaded, never preloaded, so all of it leaves the memory with the screen.
- **The pull:** tap or draw the ring. A stone opens like a trapdoor and the tank comes down on the miner in one arc (`home_fall.gdshader`), runs off his helmet all round him (`home_veil.gdshader`) and splashes in drops. In 0.26.0 the water was one lump that hid him, and the soaked look is the joke, so now he is seen through it all the time, nothing is in front of him from `CLEAR` on, and only then does the camera go to his face and the circle close, with the number. `covered` is emitted when that picture stands still, the board loads behind it, then the hole closes. A tap hurries it.
- **The pull takes its time.** Up to 0.26.1 every pull after the first ran 2.7 times as fast. The owner filmed that one on his phone and found it far too fast to look like anything; measured from his film it ran at 2.6 to 2.7, without a jump. So there is one show for every pull, one thing at a time: he looks up (0.8 s), the water while the tank drains (1.2 s), he sits there with his eyes shut and the camera comes nearer (0.6 s), he opens them and looks at the player (0.5 s), the circle. The beats are the constants on top of the script. `LONGEST_STEP` caps a frame, so a phone that stutters shows the scene later and skips nothing.
- **PLAY** (`Main._settle`): an open try goes on untouched, a practice is left, a lost try starts again, a won room leads to the next one unless a bonus room is due.
- **Pages:** `scripts/home_pages.gd` builds a page when it is opened: `trail_page.gd` (see above), the vault and the settings (new), and the bonus and album pages of the pause screen. The button names are the same as on the pause screen, so `Main._use` serves both. A bonus room or a replay leads back to the page it came from (`_from_home`).
- **His rulings on the backpack:** it has to be surrounded in yellow like the other things, so `halo_pack` lies over the miner, follows the bag to the pixel and is stronger than the others, because leather and sand are yellow themselves. a large flat map for LEVELS stuck out "like a bone in the throat", and a map laid on the backpack made it ugly. So the backpack stays exactly as he painted it, with glow and sign. Only the end of a rolled map looks out from behind it, `scroll.png`. Never lay anything over it.
- **Shop and skins** are not shown, nothing here leads nowhere. Their places in the sketch: a boat on the water at the lower right and a helmet on the rocks at the lower left.
- **Art:** `tools/home/paint.py` cuts everything in `art/home/` out of `references/home/` and prints `PLACES`. The letters of the title are Cinzel Black (OFL, licence beside it), used only by that script. The I is a pin without a collar, so it never reads as a cross. The logs of his empty picture lay across each other and showed when the fire went out, in 0.26.0 too. `fire_pit()` in the art script takes them away and lays three side by side.
- **Tests:** `tests/check_home.gd`. Every other suite and tool sets `HomeScreen.offered = false`. `tools/home/shots.gd` takes pictures of the screen, its pages and the pull.
- **State of the tests for 0.26.2:** only the pull changed. `check_home.gd` at 60, 10 and 6 frames a second and every other suite passed.
- **State of the tests for 0.26.1:** only the home screen changed. `check_home.gd` at 60, 10 and 6 frames a second and every other suite passed. The pull now takes 1.9 s until the board loads.
- **State of the tests for 0.26.0:** all suites passed at 60 frames a second, `check_home.gd` also at 10 and 6. The home, bonus and session suites passed on the files of the exported package too. There a save written by the exported 0.25.0, in the middle of level 7, opened on the home screen with its file unchanged and went on exactly where it stood, and a phone without a save started in level 1. Desktop software renderer: home screen after 0.7 s with 49 MB of textures, a board needs 65 to 82 MB. The full pull takes 1.6 s until the board loads behind it. Desktop only.
- **Weak:** speed on a phone is not known. The pause screen still has its own lists of levels, vault and settings, now there twice.

## The show and the disaster album, built in 0.22.0, one great scene since 0.23.0, painted since 0.25.0

Milestones M0, M1 and M2 of [docs/roadmap.md](docs/roadmap.md). A wrong pin is meant to be a funny reward. Milestone M3 and later belong to Codex on `codex/m3-fix-my-fail`. The rules, what a defeat costs in a scored try, and the ways to win are unchanged.

- **A defeat is a scene of its own:** `scripts/disasters/`, one file each on `Disaster` (`wait`, `glide`, `look` for the camera, `throw`, `puff`, `shout`, `sound`, `hit`, `punchline`). A board calls `await stage(LastStep.new())`. Everything runs on the board's tweens, so restart and pause need no extra care. Scenes: `collapse`, `last_drop`, `blown_out` (board 13), `last_step` (15), `coat_rack` (14), `spare_wheel` (106).
- **House rule of the owner, Dec 26, for all art and jokes: nothing immodest.** Nobody loses clothes, no underwear, no toilet or body jokes. 0.23.0 had falling trousers in it and he did not like that at all.
- **`collapse` (board 13, the gate first) is the model for what comes next.** The owner played 0.22.0 and did not see what was funny: gags small on screen, late, a miner who stays crouched. He then picked this idea, everything collapses. In 0.23.0 all of it fell within a second and a cloud of dust hid the rest: he could not really see it. So since 0.24.0 the camera stands still and one thing falls at a time, each with its landing and a pause, each larger than the last: stone, column onto the treasure, ledge with the treasure, tower, back wall. Then he stands on a pillar with the ring in his hand, and the pillar goes down like a lift, eye to eye with the crocodile. In 0.24.0 he found it cute and cool, but the graphics looked cheap to him, so he painted three pictures and 0.25.0 is built on them. It lasts 13 seconds, against the limit in the roadmap, and plays on the first mistake. **Leave the other scenes until the owner has laughed at this one.** Judge a scene as a running sequence at 720 x 1600, never from stills, and let nothing cover the picture.
- **His three pictures** are in `references/level_13/`: the empty cave, six poses of the miner, six of the crocodile. `tools/art/level_13/painted.py [cave] [walls] [poses]` makes everything in `art/cave_13/` out of them and writes `scripts/disasters/pose_map.gd` with the feet of every pose. The sheets are JPEG on pink, so the script also takes the pink out of the outlines. Look for fringes at 720 x 1600 after any change.
- **The painted cave stands behind board 13 from the first frame.** `Board.cave` is the picture, `Board.daylight` goes from 0, dark and calm behind the puzzle, to 1 when the tower is gone. `Main` shows it in place of the common cave and draws the part from the surface of the lake down once more in front of the board (`shaders/cave.gdshader`). So whatever goes down in a scene sinks behind the water, and nothing has to be clipped. Its alpha marks open water for the shader, it is not transparency.
- **`Painted`** (`scripts/painted.gd`) is a figure whose poses are whole pictures. `pose("shock", 1.2)` changes and lands with a squash, below 0 it stretches, `jolt` is a knock without a change, `press`, `lean`, `fear`, `breath` act on it, `light` sets the light of the room, `hang` puts a ring or a helmet on it. In the collapse both figures take over from the puppets in the dust of the gate, during the push of the camera. The puzzle and the other scenes keep the puppets, whose jaws are the threat one has to read. The same twelve poses are there for the other scenes.
- **How the room falls:** `scripts/disasters/ruin.gd` cuts the walls into a few large parts, along edges that are already broken in `masonry_ruin.png`, `hall.png` and `slab.png`. The last pillar is the end of the left ledge with its own lit corner. The painted back wall has the outline of a cross, so it is never shown alone: its upper half belongs to the tower, the wall of the den sinks before the tower falls. `Hud.SCENE_TEXT` has the words for a short scene that tells another story than the rule.
- **The collapse ends close to its two figures,** zoom 1.45, so that they stay in the picture above the question that follows. Every other scene ends at 1.
- **The miner can stand:** `Clown.upright` 0 to 1 uses the long legs from `tools/art/clown/stand.py`, `fist` holds up `ring`. Use it in every new scene, the crouched pose is not funny.
- **Three presentations, `Board.variant`:** `quick` is the normal one and adds less than 1.5 seconds, `collapse` excepted. `encore` is a long one of about 11 seconds, only on board 13 and only when the same defeat happens three times in a row (`toothy_bridge`, `whirlpool`, `hot_pack`). `original` is 0.21.0 (`original_loss`, do not polish it), chosen by the pill LEVEL 3 beside the small print of the pause screen, which opens a free practice. `Board.presenter` picks one after the rules have decided.
- **Puppets:** `clown.gd` extends the miner and `diner.gd` the crocodile. Every extra is a number that rests at neutral. `tools/poses.gd` draws a contact sheet.
- **Memory of this session:** `scripts/show.gd`, never saved. After the same defeat twice, the next try starts with a silent precaution (`Level13.greet`). The first pull is never delayed, and a touch ends any idle act at once.
- **Camera and time:** `Board.zoom` and `focus`, `Board.slow(share, seconds)`. `Main` applies both, only after a pull was accepted, and a restart resets them. Calm motion has no slow motion and only a hint of a close-up. A tap during a decided defeat runs it to its end (`Board.skip`).
- **Sound:** `scripts/sound.gd`, all effects and the music are made by `tools/audio/make.py`, see [audio/README.md](audio/README.md) for the licence. Say `Sound.play("chomp")` at the moment it is seen. `Sound.some` keeps crowds of one sound down. `Sound.hushed` holds behind the shade. One strong pulse per outcome (`Sound.thump`), a light one at the notch. Three switches on the pause screen. The owner heard 0.22.0 on his phone and finds it pleasant. The new sounds of the collapse are only measured.
- **Album:** `scripts/album.gd` has the six pages and the recipe, `scripts/album_page.gd` the screen. `Expedition.pull` puts a new page into the same transaction as the pull, scored or practised, in the optional part `album` of the snapshot. Saves without it are complete.
- **Recipe, version 1:** `{"v": 1, "id": "13:crocodile", "board": 13, "entry": "none", "pulls": ["gate"], "variant": "quick", "ending": "crocodile", "rules": 1}`. The ID is board:reason. `Album.is_playable` runs it through the rules. Raise `Album.RULES` when old pulls may lead elsewhere.
- **Replay:** `Main.open_tape(recipe, variant)` plays it on a board of its own. That board has no judge, so it cannot touch trip, gold, stars, fox or memory. `check_album.gd` compares the save file byte by byte.
- **Signals for others:** `Board.pin_pulled`, `settled`, `won`, `lost` as before, and `moment(name)` with `grip`, `notch`, `release`, `impact`, `punchline`, `over`.
- **Clips:** `scripts/share.gd` hands a clip from `clips/` to the share sheet of Android, only on a tap. The clips are filmed on a desktop from the same recipes by `tools/film.py`. **Film again after any change to a scene**, and run `--import` after it, because it also makes the pictures of the album. A phone does not record anything itself. It puts the clip into Movies through MediaStore, which needs Android 10. Without that it sends the picture, then the words with the link.
- **M0:** the four runs of 0.21.0 are in [docs/baseline/board-13.json](docs/baseline/board-13.json). `scripts/stopwatch.gd` measures touch to answer, slowest frame and retry, shows them in the small print and writes `user://timing.csv` once the comparison was used.
- **Tests:** `tests/check_album.gd` covers all of the above.
- **For the branch of Codex:** its commit 53d5adf merges without a conflict in the text, but its two pills on the pause screen stand at 1360, where the new bottom row is (`VAULT_ROW + 428`, the page now ends at 1490). They also have to hide while `menu.album_is_open()` or the small print is shown.
- **State of the tests for 0.25.0:** all suites passed at 60 frames a second, `check_album.gd` also at 10 and 6, the campaign and the album also on the files of the exported package. A save made by 0.21.0 opened with its gold, stars and lost try unchanged. Desktop only.
- **Weak:** outside the collapse the figures are still the owner's first few painted poses, bent and squeezed. The share sheet has never been confirmed on a phone.

## Bonus rooms, built in 0.20.0, eight scenes since 0.21.0

Eight fast rooms in daylight, asked for by the owner on Dec 25. Lava, fire or water moves towards the hero, slim pins at many angles block each other, and the right order saves him. No scene repeats, that is a wish of the owner: 1 gorge with a balloon, 2 volcano with a cart, 3 island with a boat, 4 lighthouse with a giant wave from the side, 5 hot spring that rises under a lift with a boulder at the other end of the rope, 6 frozen lake that breaks behind a sled, 7 jungle river that pulls a raft to the falls until a log drops in, 8 plank bridge that burns from one end. They follow campaign positions 3, 5, 8, 10, 13, 15, 18 and 20. All eight are also open from the start under pause, BONUS ROOMS.

- **The art is the owner's.** `references/bonus/` holds his paintings: three scenes with and without pins and heroes, five more without, and a sheet of what moves in them on magenta. `tools/bonus/paint.py` makes everything in `art/bonus/` out of them and extends them above and below for tall phones. It also paints out what looked like a cross: window bars, knobs on the railing, planks of the sled. Never replace these pictures with modelled or code-drawn scenery.
- **Sizes:** the paintings are 756 x 1344, a board is 941 units wide, so one painted pixel is 1.2447 units. Backdrops have 230 more rows above and 270 below. The shaders in `shaders/bonus/` count in painted pixels, everything else in units.
- **Rule:** a ring slides out along its own rod until it has left the board. Any pin in that strip blocks it. `logic/bonus_rules.gd` computes it, `logic/check_bonus.gd` measures it again by walking and proves that every room can be won from every position, that hints are right, that rings are 48 dp apart, that no two pins cross and that no two rooms hold the same jam. The layouts in `logic/bonus.json` come from the search in `tools/bonus/jams.py`. Pin feet of the gorge must sit on the cliffs, `gorge_edges.json`.
- **Screen:** `scripts/bonus_room.gd`, opened, asked and paid by `Main` (section Bonus rooms). The board waits behind it with its processing disabled. `scripts/bonus_pin.gd` is the slim pin with its shadow, `scripts/bonus_page.gd` the list on the pause screen.
- **Clock:** 22 to 28 seconds after a look of 1.3 seconds. A blocked pull or a hint takes 2 more. The left plate shows the speed gold that is left, so it is the clock in numbers. A pause hides the pins. One frame counts for 0.12 seconds at most.
- **Danger:** `pool.gdshader` raises the painted lava between the cliffs, `river.gdshader` and `fall.gdshader` lead it over the meadow and the ledge onto the cart, `tide.gdshader` floods the island by an arrival map. Red of a map is the time, green what is masked, so these pictures must stay lossless.
- **Prize:** 50 gold and up to 25 for speed, `logic/balance.tres`. Only the first win pays. It is kept apart in the snapshot as `bonus`, counts for the finishes of the vault and never for a haul. A loss costs nothing. On the way there are two tries, from the list as many as one likes. Saves without that part are complete.
- **Tests:** `logic/check_bonus.gd` and `tests/check_bonus_play.gd` (every room won and blocked, lost, second try, pause, gestures, the offer on the way, a phone that dies, old and damaged saves, full storage) passed at 60, 10 and 6 frames a second. The campaign and session suites switch the offer on the way off with `BonusRoom.offered`.
- **To look at a room:** `tools/record.gd -- bonus:5 sheet:play way:3 wait:4 shot:/tmp/a.png`.
- **The five later scenes** are one file each in `scripts/bonus/`, all on `BonusWorld` (`world.gd`): `build`, `move`, `show_danger`, `win`, `lose`. `BonusRoom` keeps pins, clock and frame. A hero or a load goes along `way` as far as no pin touches it. Places are measured in the paintings, in units.
- **Jams of rooms 4 to 8** come from `tools/bonus/next_rooms.py` (`python3 tools/bonus/next_rooms.py 28 7` searches room 7 anew, `apply` writes into `logic/bonus.json`). `KEEP` is where the hero waits, `LONG` lists long parts of the scenery. A pin that lies across one of them reads as a cross and is refused, here and in `logic/check_bonus.gd` (`long` in `bonus.json`).
- **Fear:** the owner wants to see the hero panic more and more. `scripts/bonus_hero.gd` turns the danger from 0 to 1 into calm, worried, nervous, frightened, panic, terror, and joy after a win: wider eyes and mouth (`actor.gdshader`), sweat, trembling, hops, running to and fro, cries, and a coloured edge (`alarm.gdshader`). Calm motion keeps a quarter of the movement and no sweat.
- **Painted poses drop in:** put the sheets of the owner as `references/bonus/poses-miner.jpg` and `poses-scout.jpg` (3 by 2 on flat magenta, order of `BonusHero.POSES`), run `python3 tools/bonus/paint.py poses` and import. `BonusHero` uses them when all six of a hero are there. Tried with stand-in sheets, the real ones are still to come.
- **Weak:** each hero is still one painted pose with a warped face. Nobody has played these rooms on a phone, so the times are a first guess.

## Expeditions, built in 0.19.0

Read [the development brief](docs/campaign/expeditions.md), [the 20 room contracts](docs/campaign/expedition-rooms.md) and [the proposed acceptance cases](docs/campaign/expedition-cases.json). All five systems are built in 0.19.0, in all twenty rooms. The notes here say how. Old saves and all original rescue outcomes are kept.

### Expedition milestones

| Milestone | State |
| --- | --- |
| A, reversible pull and tap settings | Built. See the gesture notes below |
| B, run, pouch, hints, stars, saves, HUD | Built. See the notes on trips below |
| C, rooms 6 to 10 with the fox | Built. See the notes on extras below |
| D, the other fifteen rooms, four discoveries, mural | Built. All 23 new rings are in, see the notes on extras and the mural below |
| E, regression, package, handoff | Built. Version 0.19.0, version code 10, played from the exported package. A round on a phone is missing |

- **Gestures:** `scripts/pin_input.gd` is the whole state machine, in dp, without drawing. Nothing is pulled before the finger leaves. `Main._show_gesture` passes its tension to `Board.preview`. The engine gives no time stamps for touches, so `tick` counts at most 50 ms per frame and a quick tap on a stuttering phone stays a tap.
- **Tension:** `scripts/tension.gd` lists what every pin holds (`LOADS`) and moves only `Sprite2D.offset` and the `swell` of liquids, never positions, so board scripts cannot fight with it. Add a line there for every new pin, or return paths from `Board.extra_loads`.
- **The notch** is `Pin.Clip`: a collar on the wall and a groove in the rod, both only drawn during a drag. The groove meets the collar at 24 dp. Rods that are too short only glint.
- **A gate in the hand** stays in front of the stone, `Board._slot_rise`. It slides behind it once it is pulled.
- **Settings** are in the old save file, section `options`: `calm_motion`, `knows_look` and what can be heard. `confirm_taps` is read no more. `Fx.calm` hides bursts and stops the shaking of the board.
- `tests/check_input.gd` runs the gesture table of `expedition-cases.json` with real touches in English, Hebrew and Arabic at 9:16 and 20:9, and draws every pin of every board to its notch and back. Run it at 60 and at 10 frames a second.

- **Rules:** `logic/expedition_rules.gd` wraps `rescue_rules.gd`, which is unchanged. It adds one or two controls per room (`EXTRA`), the relic, the diamond, the fox and the rerouted resources. Order matters, so events are stored in `marks` the moment they happen. `available` says which ring can be used now, `plan` is the hint search, `stars` the result of one attempt. Hints never name a control in `SECRET`.
- **Session:** `scripts/expedition.gd` owns the trip, the pouch, stars, hauls and finds, and is the only place that awards or charges. Every change is one transaction on a copy that `scripts/save_store.gd` writes atomically with a checksum and a spare. `Main._judge` calls `trip.pull` before anything moves. The snapshot lies beside the old save as `progress_trip.json`. The old `progress.cfg` keeps its format, so an older build still reads it.
- **Numbers** are in `logic/balance.tres` only. **Words** are in `scripts/copy.gd`, words for a loss in `Hud.LOSS_TEXT`.
- **Beside a trip:** `data.aside` is a practice room or the fox rescue. It can never touch `data.run`. Replaying a won room is practice too, but since 0.28.0 it can raise the stars.
- **After the app was closed** `Main._catch_up` plays the saved pulls again behind the shade, fast and silent, then shows the settled result. No pull is counted there, because the board has no `judge` yet.
- **New screens:** `scripts/purse.gd` (gold, risk, way to the vault), `scripts/pause_menu.gd` (trips, stars, finishes, settings), `scripts/sheet.gd` (every question that has a price). `scripts/ui.gd` holds the shared pieces, all pinned to left-to-right.
- **New rings:** `logic/expedition_pins.json` holds their places, `scripts/extras/board_ID.gd` their props and motion. `Extras.owns` takes a pull over from the board script, `Extras.follow` rides along with it.
- **An extras script** gets its layers with `_layer("Node")`, right behind a node of the board, puts painted pieces there with `_pic` and `_cord`, and moves them on the board's own clock with the helpers of `CaveBoard`. It never edits the board script. A shared resource (the tank of room 10) is a pull that `owns` takes over.
- **The fox** is `scripts/fox.gd`, a puppet of painted parts with three poses. `scripts/extras/fox_room.gd` holds what rooms 8 to 10 share: `_jump_on`, `_dismount`, `_go_home`. It is never hurt: on a loss it leaps to dry ground or hides. The blue lantern on the miner's pack (`Miner.keepsake`) shows that the family is together.
- **Their art** comes from `tools/art/campaign/fox.py` and `catchers.py`. Run `godot --headless --path . --import` after either.
- **Every new way is played** by `tests/check_routes.gd`: the examples of the brief, then from every position the rules can reach every ring once, with and without the fox, on the real scenes. It also checks that the fox looks like what the rules say. `-- 110 part:1:2` splits it.
- **The four discoveries** are `echo` (room 5), `mill` (room 10), `shunt` (room 15) and `haul` (room 20). Each room shows a carved sign: a fork, three beads, a bell, a coil. `Finale` shows the same four signs in the windows of the last arch, one pane per diamond. With four, the panes fold away and the miners and the fox walk along the far viaduct into the sun. The glass comes from `tools/art/campaign/mural.py`.
- **No crossings:** the leads of neighbouring panes, ropes, rods, pipes and chains are laid so that no two of them form a cross. For that the inner rods of room 16 now start between pipe and neck, the rope of room 18 runs under the two rings, and the lift wheels of room 19 hang below the key rod. Keep it that way, it is a standing wish of the owner.
- **Standing rods** always get the slim collar, `Board.add_pin`. A wide collar over a short shaft looked like a cross with a ring.
- **After a win** a rod that lies behind the golden words fades back, `Main._show_outcome`.
- **To look at a new way** use `tools/record.gd` with `with:riding`, `finds:N`, `finale` and `shot:PATH`.
- **Readings of the brief where it leaves room:** the fox in the shelter of room 10 counts as safe for the third star. In room 20 `haul` needs the cable, so it is gone after a spent `parcel`. A room that is open but was never finished can be played on from the picker, so nobody has to win an older room again. The game keeps its English words, as before.
- **Tests:** `tests/check_expedition_rules.gd` (all cases of the brief, all 124 old runs, every position against the old rules), `tests/check_expedition.gd` (accounting, banking, saves), `tests/check_exp_session.gd` (the same on the real screens with touches, killed after every pull).

## Status

**The whole campaign, levels 1 to 20, is playable in one session**, version 0.31.0. The last playable position is 20, board 120, and it leads to the completion view. The plan is [docs/campaign/README.md](docs/campaign/README.md) with [acceptance.json](docs/campaign/acceptance.json). It supersedes every older level number in this file. All four work orders of the plan are built.

- **Position and board ID are two things.** `scripts/campaign.gd` holds the order. The HUD, the picker and Next use the position, 1 to 20. Rules, `pins.json`, scenes, art folders and `best_pulls` use the board ID, which never changes. To add a board: rules, pin coordinates, a scene, its line in `Campaign.SCENES`, its loss words in `Hud.LOSS_TEXT`.
- **Entry points:** `scenes/main.tscn` starts the game. `scripts/main.gd` fits the layers, routes fingers and swaps boards. Set `Main.start_board` to open one board directly. `scripts/board.gd` is the base for every level: state, lock, hint, clock. `scripts/cave_board.gd` adds what the campaign boards share: lamp, chest light, lifted gate, the look back, the coins, the tossed helmet, thrown arcs and splashes. `scripts/level_*.gd` hold only choreography. The crocodile board still extends `Board` directly and was not changed.
- **Saves:** `scripts/progress.gd`. A phone that beat the crocodile before the campaign keeps that result under board 13, starts at level 1 and may pick level 3. `campaign/current` is where the app opens again.
- **After a win** the round button leads to the next position and the top button replays. After position 20 it leads to the completion view: `scenes/finale.tscn` with `scripts/finale.gd`, loaded only then by `Main.show_finale`. It shows the best run of every level, a coin leads back to its level, the round button starts again at level 1 and keeps all results. The pause screen has one coin per position, in four rows.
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
- **Levels 16 to 20** are on `StageBoard` too. **Level 16, board 16:** the channels that the concept left open are drawn. The slab in the middle hardens on the lift, and the drain pin holds that lift. **Level 17, board 117:** `scripts/dock_board.gd` holds what the two docks share: the water level, the raft, anchor, chain and drain. The ferry stays tied to its cleat until `return` winds it over. **Level 18, board 118:** two linkages lead to the bars before the chest, the key line on the left and the plate line on the right. **Level 19, board 119:** a dock with the clock of board 113, five teeth. **Level 20, board 120:** `scripts/beast.gd` is the crocodile that walks between layers. The scout is `Heroes/Miner`, the partner `Heroes/Explorer`.
- **New shared pieces:** `scripts/pool.gd` with `shaders/pool.gdshader` is water or lava in a vessel of any shape. `scripts/stream.gd` pours lava as well. `scripts/crusher.gd` is the spiked press of boards 119 and 120. It hangs on chains, because a rod behind its golden pin drew a cross. `Board.award_at` places the golden words of a win, and a dark shade under them keeps them readable on every board.
- **Node names:** `StageBoard` copies the materials of nodes called Lava, Crust and Water, so call a pool something else.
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
godot --headless --path . --script logic/check_bonus.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_bonus_play.gd
godot --headless --path . --script tests/check_board.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_play.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_campaign.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_input.gd
godot --headless --path . --script tests/check_expedition_rules.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_expedition.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_exp_session.gd
godot --headless --fixed-fps 60 --path . --script tests/check_routes.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_album.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_home.gd
~~~

0 failures in every suite for 0.19.0, the play suite in English and Hebrew, the input suite at 60 and 10 frames a second. For 0.20.0 and 0.21.0 all suites passed again at 60 frames a second, without the `each` and `every` runs. `check_routes.gd` (every new and old ring from every position, with and without the fox) and `check_campaign.gd -- each:ID` (every original ring from every position, by touch) passed for all twenty boards at 6, 9 and 60 frames a second, the routes also at 10.

- The 23 new rings: the closest two that can be used together are 49.0 dp apart, `mill` and `wash` of board 110. `check_board.gd` checks all pairs.

- `check_rules.gd` replays all 124 example runs of `acceptance.json`, checks par and all **112 rings** of the campaign (the closest two are 49.4 dp apart), and still the 23 rings of the first five boards.
- `check_board.gd` also checks the pause screen and the completion view at 9:16 and at 20:9 in three languages.
- `check_campaign.gd` plays the examples with real touches, plus fresh saves, the crocodile save from before the campaign, saves that stopped at levels 5, 9 and 15, damaged saves, Next, replay, the picker, the completion view, double taps, restarts in the middle of a motion and pause. Run its parts side by side, for example `-- board:108` and `-- progress`.
- `-- every:113` plays every order of pulls that the rules allow. Board 16 has 37,782 orders, so `-- each:16` plays each of its 1,004 possible pulls from all 156 positions instead. `every` was last run for 0.18.0, `each` for 0.19.0.
- An error about a scene that fails to load after the last line only means that the test quit while the next board was loading.
- The exported package of 0.19.0 was played twice from level 1 through all 20 boards to the completion view: a fresh save with three stars everywhere, the fox at home and all four diamonds, and a finished save of 0.18.0 with the original solutions, which kept every old result. Both were started again afterwards with the same vault. OpenGL, Hebrew, 720 x 1600, a desktop software renderer at 12 simulated frames a second, so it says nothing about the speed on a phone.

**No build since 0.13.3 has been confirmed on a phone.**

### Visual gaps

The miner exists in one crouched pose, so his legs and body stay crouched when he looks back or turns. The crocodile backs away instead of turning round. The giant keeps his arms folded, also while he is hit, falls or walks backwards into his doorway. The key jumps to the miner's chest, because his hands cannot close around it. The mine cart, seesaw, raft, bell, bars and fish have no painting. They are put together from painted wood, iron and gold or drawn in code, and the fish and the cart look the least painted. On the newer boards the wheel with the teeth, the red exhaust, the padding of the cart, the scale and its dial are built from painted gold and iron and still look smoother than the paintings. Characters are smaller there, because the boards hold more. The fire of board 113 is made of the steam puffs in warm colours. The crocodile turns by flipping over in a sixth of a second. On levels 16 to 20 the figures are smaller still (`size` 0.36 to 0.43, level 1 has 0.86). The press, the pipes, the lockbox, the funnel, the ferry and the winch are assembled from painted parts, and the crocodile in the cage is only seen in part. Prompts for the missing poses and pieces are at the end of ART_PROMPTS.md. The owner decided on Dec 24 to go on without new paintings.

### Next

A round on a real phone: speed, the new pull with its notch, and the tap targets of rooms 10, 19 and 20, which are the most crowded. The numbers of `logic/balance.tres` were only checked by rule, nobody has played for gold yet. Then watch new players as the brief asks in its acceptance plan. The APK is 51.5 MB.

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
