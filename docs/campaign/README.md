# One Wrong Pin • Campaign 01–20

**For the implementing agent.** Start from the playable branch `claude/level-13-play-bk1ayp`. Read [AGENTS.md](../../AGENTS.md) for the phone fixes and [CODEX_PROMPT.md](../../CODEX_PROMPT.md) for art direction. This campaign revises the old five-level sequence, launch level, progression and HUD numbering. Preserve the existing scene and rule IDs.

**First deliverable:** let a fresh player tap through 01 → 02 → 03 in one session. The third puzzle is the working crocodile board. Show **LEVEL 3** while loading [level_13.tscn](../../scenes/level_13.tscn). Keep the old win, all three losses, hints, animation, controls and stored personal best. A player who has already beaten the crocodile should still be able to play the two opening lessons.

## Campaign map

The first pull teaches the controls. Level 2 shows what water does to lava. Level 3 tests whether the player notices **where** the stone will form. Later the player has to leave useful pins in place, send a character out mid-puzzle, choose between routes and budget turns. Shorter puzzles after a hard board give the player room to experiment.

| Play order | Board ID | Puzzle | Rings | Best pulls | Design goal |
| ---: | ---: | --- | ---: | ---: | --- |
| 1 | 101 | First Light | 1 | 1 | Tap to walk |
| 2 | 102 | Steam Steps | 2 | 2 | Cool a bridge |
| 3 | 13 | Crocodile Cistern | 3 | 3 | Reverse the previous order |
| 4 | 15 | Let Sleeping Giants Lie | 3 | 2 | Leave a support alone |
| 5 | 14 | One Tooth Left | 3 | 3 | Stop the first movement |
| 6 | 106 | The Last Wagon | 4 | 3 | Catch a moving weight |
| 7 | 17 | Two Lamps | 4 | 3 | Rescue both in either order |
| 8 | 108 | The Raft Comes First | 5 | 4 | Prepare both parts before a surge |
| 9 | 109 | Dinner Bell | 4 | 3 | Separate lure and containment |
| 10 | 110 | The Fork | 7 | 3 | Choose between routes |
| 11 | 111 | Stand on the Mark | 5 | 4 | Move before collecting |
| 12 | 112 | Equal Weight | 6 | 5 | Alternate weights |
| 13 | 113 | Three Teeth | 6 | 5 | Budget turns |
| 14 | 114 | The Moving Target | 6 | 4 | Move a loaded container |
| 15 | 115 | The Bell and the Beast | 6 | 5 | Interleave independent jobs |
| 16 | 16 | The Mixing Vault | 10 | 7 | Trace a branching flow |
| 17 | 117 | The Return Trip | 8 | 7 | Reuse a single vehicle |
| 18 | 118 | Choose Your Crew | 9 | 4 | Choose the helper |
| 19 | 119 | The Flood Clock | 9 | 8 | Prepare before ignition |
| 20 | 120 | The Last Crossing | 11 | 9 | Coordinate two survivors |

### Integration decisions

- Add an ordered campaign registry. The first column is for display, selection and Next. The second is a stable internal ID. Reserve existing boards 13, 15, 14, 17 and 16 for positions 3, 4, 5, 7 and 16. New boards use 100 plus their position. For example, the new **LEVEL 13** uses **113**. Keep existing art folders, scenes and [pin coordinates](../../logic/pins.json) intact.
- In [Main](../../scripts/main.gd), separate the current board ID from the ordinal passed to the HUD. Continue passing the board ID to [Progress](../../scripts/progress.gd), Board, Rules and the scene dictionary. The existing `best_pulls/13` belongs to the crocodile. Do not copy it into position 13. Test both a fresh save and this legacy save. Fresh install starts at 1, Next follows the registry, Retry reopens that same board, and 20 leads to campaign completion with replay.
- The five reused boards already have reducers. Only the crocodile board had a playable scene at review. The other four still need art, animation and interaction. The remaining 15 are design specifications awaiting implementation. Keep `references/12-style.png` as an art guide. Reference filenames always use board IDs.
- Implement physical consequences in [Rules](../../logic/rescue_rules.gd). Drive [Board](../../scripts/board.gd) through its existing pull and playback contract. A pull removes one pin permanently. Settle all consequences before accepting another. Treat unused pins as optional. Support every physically valid order, even when longer than par. Reaching the objective ends input immediately.
- The existing search key uses sorted open pins. Add any persistent state that changes future moves, particularly remaining teeth on 13 and 19. Two runs with the same open pins can have different budgets. Include that difference in hint search. An unlit fuse has no countdown. Ignition is free of countdown cost but counts as a pull. Each later valid pull removes one tooth, including the final action. Zero loses before success. Waiting, hints, pause and cancelled gestures cost nothing.
- Use the illustrated 941 × 1672 board coordinates as a design grid. Keep the HUD, bottom hint button and camera stable. Give each clickable ring an unobstructed target at least 48 dp wide. Stagger dense levels 16 and 20 over both outer edges and central pockets. Use physical warnings such as a toothed pawl, glowing seam, slope, landing shadow or cable. Avoid indistinguishable trap pins. Follow the existing art restrictions and retain left-to-right board geometry in every locale.
- A loss should show the concrete cause before Retry appears. Hints below are optional copy for localization. The bulb still highlights just the next viable ring from the actual state. Keep solution strings out of the shipped UI.

### Work order

1. **01–03** — Campaign registry, existing-save handling, first two teaching boards, Next and replay. Verify 03 against the original animated board.
2. **04–09** — Build a modular bridge, moving stop, cart, cage, second character and raft. Reuse existing reducers 15, 14 and 17.
3. **10–15** — Two-route logic, staged character stops, scale, transport and visible turn budget. Verify alternate route lengths and timing.
4. **16–20** — Sluices, ferry, helper routes, final clock and finale. Review readability and touch separation on a 720 × 1600 phone. Finish the picker, completion view and save regression suite.

## Board briefs

Each line of moves starts on a fresh board. Pin names are stable IDs. The first example is a shortest solution. A different solution may be equally short or deliberately longer. Every pin in the inventory is available immediately, even when it would cause a loss. The machine-readable [acceptance cases](acceptance.json) contain all sample wins and losses.

## First steps

### 01 · First Light

**Board 101** · 1 ring · 1 pull minimum

**Pins** `gate`

**Layout** — The miner waits on the left. A low arch frames a single upright gate. The open chest is three steps to the right on the same solid floor.

**Interaction** — Pulse the ring once. Pulling gate opens the arch and makes the miner walk. Let him look back and grin before the first coins jump. No loss, no modal tutorial.

**Failure feedback** — No failure by design. Double tap must still record one pull.

**Hint** — “Follow the miner’s eyes.”

- Shortest · `gate`

### 02 · Steam Steps

**Board 102** · 2 rings · 2 pulls minimum

**Pins** `water` · `gate`

**Layout** — A shallow red-hot channel already fills the gap. A water tank directly above it has a right-hand ring. The miner waits behind a short gate on the left.

**Interaction** — Water drops onto the exposed heat, steams, and forms a black stone path at foot height. The gate commits the walk. Keep the stone silhouette continuous so the player sees when it is safe.

**Failure feedback** — Opening the gate on a glowing channel scorches the boots and ends the run.

**Hint** — “The glow has to go out.”

- Shortest · `water` → `gate`
- Sample loss · `gate`

### 03 · Crocodile Cistern

**Board 13** · 3 rings · 3 pulls minimum · [Concept art](../../references/13.png)

**Pins** `water` · `lava` · `gate`

**Layout** — Keep the existing playable board and input geometry. Two stacked reservoirs hang over a crocodile trench. The miner and treasure face one another across the gap.

**Interaction** — The previous water-first habit now creates a plug in the wrong place. Lava chases off the crocodile and fills the trench. Water cools the crossing. The gate releases the miner. Change only the campaign label and navigation.

**Failure feedback** — Water first plugs the upper funnel. An early gate meets the crocodile or a hot trench.

**Hint** — “Where do you need the stone to form?”

- Shortest · `lava` → `water` → `gate`
- Sample loss · `lava` → `gate`

### 04 · Let Sleeping Giants Lie

**Board 15** · 3 rings · 2 pulls minimum · [Concept art](../../references/15.png)

**Pins** `rocks` · `bridge` · `gate`

**Layout** — Three rocks rest above a troll standing on a wooden bridge. Put the bridge support ring below the planks and the mine gate on the left.

**Interaction** — Rocks make the troll flee into a rear alcove. The boulders roll off the bridge into side gutters. The miner can now cross. Leave the structural support untouched.

**Failure feedback** — Removing the support drops the crossing even after the troll leaves. An early walk meets the troll.

**Hint** — “You need the same bridge he is standing on.”

- Shortest · `rocks` → `gate`
- Sample loss · `rocks` → `bridge`

### 05 · One Tooth Left

**Board 14** · 3 rings · 3 pulls minimum · [Concept art](../../references/14.png)

**Pins** `stop` · `key` · `gate`

**Layout** — A spike piston on the left is one ratchet tooth from the miner. A suspended stop fits the groove between them. A blue key hangs above the path to a matching locked chest.

**Interaction** — The first pull advances the piston. A dropped stop jams it before contact. Drop the key on the miner’s side of a one-way turnstile, then cross. Cut an actual opening beneath the key in reference 14.

**Failure feedback** — Any first action except stop misses the slot. Walking without the key locks the miner on the wrong side.

**Hint** — “Watch the groove next to the teeth.”

- Shortest · `stop` → `key` → `gate`
- Sample loss · `stop` → `gate`

## Mechanisms and rescue

### 06 · The Last Wagon

**Board 106** · 4 rings · 3 pulls minimum

**Pins** `brake` · `ore` · `gate` · `axle`

**Layout** — An empty mine cart sits high on a downhill rail. A hopper hangs over its starting point. The rail ends at the far end of a seesaw bridge. The miner waits at the near end.

**Interaction** — The brake pin holds a catch above the far end of the rail. Pull it to lower the catch into place. Pull ore to load the cart and trip its start latch automatically. The loaded cart must stay on the far plate to tip the walkway level. Gate starts the crossing. The axle is a removable structural support.

**Failure feedback** — A moving cart without its catch rolls into the abyss. An unweighted bridge tips the miner back. Removing the axle drops the span.

**Hint** — “Which part will stop a rolling cart?”

- Shortest · `brake` → `ore` → `gate`
- Sample loss · `axle`

### 07 · Two Lamps

**Board 17** · 4 rings · 3 pulls minimum · [Concept art](../../references/17.png)

**Pins** `water` · `lava` · `left` · `right`

**Layout** — Two miners wait on separate side slides. A central heated tank feeds visibly glowing strips on the shared landing. Keep two separate landing spots by the chest.

**Interaction** — Water cools the tank and dims both strips. Release either explorer, then the other. The first waves from a safe spot. The chest reacts only when both are present. Keep the central lower pin in place.

**Failure feedback** — A premature slide reaches heat. Pulling lava floods the exit or buries it under cooled stone.

**Hint** — “Both slides end on the same floor.”

- Shortest · `water` → `left` → `right`
- Another shortest path · `water` → `right` → `left`
- Sample loss · `water` → `lava`

### 08 · The Raft Comes First

**Board 108** · 5 rings · 4 pulls minimum

**Pins** `raft` · `anchor` · `water` · `gate` · `drain`

**Layout** — An empty lock sits below the miner. A bundled raft hangs above it. A hanging chain can fall into a socket at the right edge. A blue tank fills the lock through the left wall. Put an obvious drain at the bottom.

**Interaction** — Lower the raft and drop its retaining chain in either order. The chain forms a boom across the downstream mouth. The single surge lifts the raft into a floating bridge. Release the miner once it is moored. Show the high-water line and current direction before any pull.

**Failure feedback** — An empty lock flushed too soon loses its only charge. An unrestrained raft escapes. Opening the floor drain prevents flotation. A premature walk misses the deck.

**Hint** — “The first wave carries away anything loose.”

- Shortest · `raft` → `anchor` → `water` → `gate`
- Another shortest path · `anchor` → `raft` → `water` → `gate`
- Sample loss · `raft` → `gate`

### 09 · Dinner Bell

**Board 109** · 4 rings · 3 pulls minimum

**Pins** `bait` · `cage` · `gate` · `hatch`

**Layout** — A crocodile blocks the lower corridor. The open cage is in a side recess on the right, with a fish above its floor. A pin holds the cage door up and another supports the corridor floor.

**Interaction** — Bait lands inside the open cage. The crocodile follows it. Drop the cage door behind its tail, then send the miner past. The fish alone cannot keep it there once footsteps start. Show its head swivel toward the miner.

**Failure feedback** — Closing the empty cage traps the bait outside reach. Walking past a free crocodile fails. The floor hatch opens into the moat.

**Hint** — “The fish buys attention, not a locked door.”

- Shortest · `bait` → `cage` → `gate`
- Sample loss · `hatch`

### 10 · The Fork

**Board 110** · 7 rings · 3 pulls minimum

**Pins** `switch` · `cart` · `rocks` · `shield` · `water` · `gate` · `bridge`

**Layout** — A Y-shaped rail forks beyond the gate. The default upper route crosses a troll bridge. A padded cart waits under the ramp beside the troll. The lower bypass crosses hot stone beneath falling embers. A switch tips the rail once. Both paths begin on the same short plank.

**Interaction** — Roll the cart under the rock chute, then drop rocks. The troll flees and the basket protects the upper deck. Or switch to the lower route, lower the shield and send water along it to the hot tiles. Shield must precede water. The switch can move before or after cooling. Gate commits to the visible rail. Tools on the unused path can still be pulled. Show the selected path with the rail tongue.

**Failure feedback** — Uncaught rocks break the common plank. Unshielded water blasts the shared starting platform with steam. Pulling bridge removes that plank. A premature walk meets the troll or the hot bypass.

**Hint** — “Trace the rail from the boots. Which path is shorter?”

- Shortest · `cart` → `rocks` → `gate`
- Longer valid path · `switch` → `shield` → `water` → `gate`
- Longer valid path · `shield` → `water` → `switch` → `gate`
- Sample loss · `cart` → `gate`

## Moving targets

### 11 · Stand on the Mark

**Board 111** · 5 rings · 4 pulls minimum

**Pins** `dock` · `gate` · `key` · `latch` · `floor`

**Layout** — A narrow lift sits below the miner. A dock pin releases a counterweight to lift it level with his ledge. A key hangs over a footprint on the car. A brass latch at roof height releases the car to the exit.

**Interaction** — Raise the empty lift. Gate moves the miner onto the footprint and stops him there. Only the miner’s open pack can catch the key through the grated floor. Latch takes the loaded car to the chest. Keep the floor in place.

**Failure feedback** — A key dropped too soon falls through the grate. An early gate steps into the shaft. An early latch sends away the only lift. Removing the floor drops the car load.

**Hint** — “Someone must be there to catch the key.”

- Shortest · `dock` → `gate` → `key` → `latch`
- Sample loss · `floor`

### 12 · Equal Weight

**Board 112** · 6 rings · 5 pulls minimum

**Pins** `left` · `right` · `sand` · `bell` · `catch` · `axle`

**Layout** — Two explorers above a single scale pan on the left. One sandbag hangs above the right pan. A loose pawl below the pivot can be dropped into its teeth. A bell releases an exit gantry.

**Interaction** — Set catch first to limit the first tilt. One explorer drops onto the left pan and lowers it by one mark. The sandbag levels it. The second explorer lowers it to the exit rail. Bell locks the aligned gantry. Show one notch of permitted tilt, with each pan’s weight visible.

**Failure feedback** — Without catch the scale spins. Sand first tips the right side into a spill chute. Two explorers before sand overload the left. Bell too soon locks the wrong height. Removing axle breaks the scale.

**Hint** — “One weight at a time. Watch the pointer.”

- Shortest · `catch` → `left` → `sand` → `right` → `bell`
- Another shortest path · `catch` → `right` → `sand` → `left` → `bell`
- Sample loss · `axle`

### 13 · Three Teeth

**Board 113** · 6 rings · 5 pulls minimum

**Pins** `key` · `guard` · `fuse` · `trolley` · `gate` · `vent`

**Layout** — The chest rides a trolley behind a blast wall. On the left are a key chute and a blast guard. A bright fuse hangs beside a three-tooth gear. The trolley brake and miner gate occupy the bottom row. A red exhaust vent points at the track.

**Interaction** — Collect the key and deploy the guard before starting the fuse. Fuse starts the gear at three teeth and unlocks the trolley. Each later pull costs one tooth. Release the trolley, then the gate while at least one tooth still shows. Freeze between turns indefinitely. Show teeth shearing off individually. Fuse itself costs zero. The trolley can move without the key or guard, but both are needed before crossing. The blast occurs at zero even if the attempted move would otherwise win.

**Failure feedback** — Pulling a locked trolley shears the coupling. Gate needs key, guard and a docked trolley. At tooth zero the blast wins even on a gate pull. Vent directs flame onto the rails.

**Hint** — “Prepare everything you can before the wheel begins.”

- Shortest · `key` → `guard` → `fuse` → `trolley` → `gate`
- Another shortest path · `guard` → `key` → `fuse` → `trolley` → `gate`
- Sample loss · `key` → `fuse` → `guard` → `trolley` → `gate`

### 14 · The Moving Target

**Board 114** · 6 rings · 4 pulls minimum

**Pins** `bucket` · `water` · `gate` · `tip` · `drain` · `hook`

**Layout** — A water tank and a hanging bucket share an upper ledge. Below, the miner stands behind a gate at one end of a horizontal cable. The exit is a hot ramp at the far end. Draw the bucket directly under the spout in both upper latch positions.

**Interaction** — Either fill the parked bucket then release its safety, or release it onto the lower stop and fill it there. Gate makes the miner step onto a treadle, hauling the loaded bucket over the ramp. Tip now cools the ramp and the miner walks on automatically. Mark where the bucket will land by a wet stain.

**Failure feedback** — Tip at the start wastes water. A dry or locked bucket cannot counterbalance the treadle. Drain loses the only water. Hook releases the cable.

**Hint** — “Move the water before you pour it.”

- Shortest · `bucket` → `water` → `gate` → `tip`
- Another shortest path · `water` → `bucket` → `gate` → `tip`
- Sample loss · `hook`

### 15 · The Bell and the Beast

**Board 115** · 6 rings · 5 pulls minimum

**Pins** `bait` · `cage` · `cart` · `rocks` · `gate` · `bridge`

**Layout** — The lower path passes a crocodile pen and a troll, in that order. Over the troll is a hanging rock. A mine cart with a padded basket can roll under the rock to catch it after it scares the troll. The cart track is separate from the animal pen.

**Interaction** — Two independent jobs. Bait then cage contains the crocodile. Cart then rocks clears the troll without smashing the floor. The falling rock hits the basket with a thump. Start the walk when both hazards are gone. Interleave the jobs freely.

**Failure feedback** — An empty cage, a rock through the floor, a missing bridge or either unsolved hazard ends the rescue.

**Hint** — “The stone has to land somewhere after the troll jumps.”

- Shortest · `bait` → `cage` → `cart` → `rocks` → `gate`
- Another shortest path · `cart` → `rocks` → `bait` → `cage` → `gate`
- Another shortest path · `bait` → `cart` → `cage` → `rocks` → `gate`
- Sample loss · `bridge`

## The deep vault

### 16 · The Mixing Vault

**Board 16** · 10 rings · 7 pulls minimum · [Concept art](../../references/16.png)

**Pins** `water` · `lava` · `water_in` · `water_out` · `lava_in` · `lava_out` · `basin` · `drain` · `hero` · `chest`

**Layout** — Two towers flank a central mixing bowl. Each tower has an upper source, an inner sloped outlet and an outer overflow. A lift on a drain support spans the bottom pit. Separate gates hold the miner and treasure.

**Interaction** — Use the existing sluice reducer. Open inner channels and sources in either order. The lower inward path takes priority when both outlets are open. Mix in a closed bowl. Release the slab onto the lift. Open the far chest gate before releasing the miner. Draw connections missing in the concept.

**Failure feedback** — Unmixed discharge, a supplied bypass without an inward exit, removing the lift support, a gap or reaching a closed far gate on a crumbling slab loses.

**Hint** — “Follow each inner slope into the same bowl.”

- Shortest · `water` → `water_in` → `lava` → `lava_in` → `basin` → `chest` → `hero`
- Another shortest path · `chest` → `lava_in` → `water_in` → `lava` → `water` → `basin` → `hero`
- Sample loss · `water` → `lava` → `water_in` → `lava_in` → `basin` → `hero`

### 17 · The Return Trip

**Board 117** · 8 rings · 7 pulls minimum

**Pins** `anchor` · `raft` · `water` · `left` · `return` · `right` · `dock` · `drain`

**Layout** — A current flows left to right between two banks. The chest is on a central island. One explorer on each bank, one small ferry. The channel runs in below both banks. Under each bank a bag of sand hangs over a wheel on a rope to the ferry, and a pin holds it up: `return` the right one, `dock` the heavier left one. A dark lamp waits by the chest for each of the two.

**Interaction** — Assemble the boom and raft in either order before the surge. The empty raft rises at the left bank. Left rides to the island and steps off. Return drops the right bag, which brings the empty ferry to the right bank. Right boards. Dock drops the left bag, which pulls the loaded ferry back to the island. The rope tightens before the ferry moves, and a lamp lights for whoever arrives.

**Failure feedback** — An untethered flood or drain loses the boat. Boarding from an empty bank, winding before unloading the first rider or releasing an empty ferry loses the trip.

**Hint** — “The boat can only carry one explorer at a time.”

- Shortest · `anchor` → `raft` → `water` → `left` → `return` → `right` → `dock`
- Another shortest path · `raft` → `anchor` → `water` → `left` → `return` → `right` → `dock`
- Sample loss · `drain`

### 18 · Choose Your Crew

**Board 118** · 9 rings · 4 pulls minimum

**Pins** `north` · `south` · `key` · `catch` · `cart` · `rocks` · `bell` · `exit` · `floor`

**Layout** — Two explorers wait in adjacent booths. Either can be the helper. The north booth drops a climber onto a key-catching perch. The south booth drops a driver onto a brake pedal above a cart and rock chute. A shared bell opens the untouched booth onto a safe lower lane.

**Interaction** — Choose one helper. North catches a falling key to open the arch. South can instead set a catch, release a cart and drop a stone onto it to operate the arch by weight. Bell calls the helper back and releases the other explorer through the safe lane. Exit sends both home. Make the two linkages to the arch visible. Setting catch early is safe. Cart requires south and catch. Rocks require cart. Pulling both manual releases before or after the bell breaks the assembly. Bell must follow a completed route. Exit then completes the rescue.

**Failure feedback** — Both manual hatches overload the lift. A missed key blocks the lift. An unbraked cart destroys the arch. An early bell strands the helper. The floor is shared support.

**Hint** — “Only one explorer needs to take the dangerous route.”

- Shortest · `north` → `key` → `bell` → `exit`
- Longer valid path · `south` → `catch` → `cart` → `rocks` → `bell` → `exit`
- Sample loss · `floor`

### 19 · The Flood Clock

**Board 119** · 9 rings · 8 pulls minimum

**Pins** `stop` · `raft` · `chain` · `fuse` · `flood` · `gate` · `key` · `lift` · `drain`

**Layout** — An upper crusher threatens the launch bay. A lower chamber holds a raft, a hanging chain and a sealed water gate. At the top right is a key. A five-tooth gear controls a lift behind it.

**Interaction** — Stop the piston on the first turn. Prepare raft and chain in either order. Fuse starts a five-tooth clock and unseals the flood gate. Flood raises the raft. Gate boards the miner, key falls into his pack, lift escapes. Every post-fuse pull costs one tooth. At least one must remain. Fuse can be lit immediately after stop. The countdown starts at five and does not decrement for the ignition pull.

**Failure feedback** — Missing the first stop jams the room. Premature flooding, opening the drain, a missed key, an empty lift or a zero reading loses. Waiting never consumes a tooth.

**Hint** — “Spend your quiet turns setting up the ferry.”

- Shortest · `stop` → `raft` → `chain` → `fuse` → `flood` → `gate` → `key` → `lift`
- Another shortest path · `stop` → `chain` → `raft` → `fuse` → `flood` → `gate` → `key` → `lift`
- Sample loss · `drain`

### 20 · The Last Crossing

**Board 120** · 11 rings · 9 pulls minimum

**Pins** `stop` · `bait` · `cage` · `lava` · `water` · `scout` · `key` · `partner` · `winch` · `bridge` · `spill`

**Layout** — Finale in three tiers. Top left a spike block and stop. Top right a narrow lava and water stack. Middle left a crocodile pen beneath a bait chute. Middle right a dry gap above a support and a side spill valve pointed at the winch. Below are two explorers, a hanging key and a two-seat winch. Separate the left and right channels with a solid stone rib.

**Interaction** — Jam the crusher first. Prepare the pen and the bridge as two independent jobs. Bait before cage, lava before water. Scout crosses both hazards to a catch plate. Drop the key into the scout’s pack. Partner then crosses and depresses the other plate, sealing the key chute. Winch lifts both to the treasure. Hold the shot on two helmet lights emerging into dawn. The bridge pin supports the newly formed stone. A spill pull floods the winch. Tuck the winch below the key chute. Use two columns of edge handles and one central pair. Keep the entire board visible.

**Failure feedback** — Water first plugs the furnace. Empty cage, lost support or spill destroys the route. Scout needs both hazards solved. Partner cannot lead and must not close the chute early. An empty seat tips the winch.

**Hint** — “First make the route safe. Then think about who can still catch the key.”

- Shortest · `stop` → `bait` → `cage` → `lava` → `water` → `scout` → `key` → `partner` → `winch`
- Another shortest path · `stop` → `lava` → `water` → `bait` → `cage` → `scout` → `key` → `partner` → `winch`
- Another shortest path · `stop` → `bait` → `lava` → `cage` → `water` → `scout` → `key` → `partner` → `winch`
- Sample loss · `stop` → `bridge`

## Acceptance and handoff

[acceptance.json](acceptance.json) contains 20 board records, 35 win traces and 89 loss traces. These are design fixtures. Before handoff, a separate local search checked the proposed minimums and replayed the traces using the existing reducer for the five reused boards and a temporary model for the fifteen new ones. Runtime scenes still require playtesting.

1. Resolve each record by `board_id`. Start each trace fresh. Check that each prefix stays playable and the last move alone produces the expected terminal status. Assert the reason and visible consequence for every loss. Level 1 is deliberately fail-safe.
2. Check the exact pin IDs, missing or overlapping hit areas, and `shortest(initial(board_id)).size() == par`. Do not use the example sequences as the implementation. Preserve the existing five-board regressions. The current check in [check_rules.gd](../../logic/check_rules.gd) assumes 23 rings across those five. Scope it to those five, then check all **112** rings against the complete campaign once integrated.
3. In 10 and 18 exercise both the short and long routes. In 13 compare `guard → key → fuse` with `key → fuse → guard`. Only the first leaves enough teeth for the trolley and gate. A state with no winning continuation should offer restart. In 17 confirm no second rider appears on the ferry before its return. In 20 test both preparation orders and a mix of the two.
4. Run the existing commands below after importing the project. Extend the suite with the campaign fixtures, saves, stage transitions, and a win and loss on each playable board where applicable. Retain the original direct board-13 test entry. Update any fixed “LEVEL 13” HUD assertion to expect campaign position 3 when playing via the campaign.
5. Keep all new Control nodes LTR on the board. Use the shared board clock and warm-up path. Test pause, double input, restart during a fall and restoring progress. Inspect the native 720 × 1600 frame in Hebrew and compare with English and Arabic. Distinguish desktop simulation from device testing. Update the branch handoff with the last playable campaign position, board ID, test results and remaining work.

~~~sh
godot --headless --path . --import
godot --headless --path . --script logic/check_rules.gd
godot --headless --path . --script tests/check_board.gd
godot --headless --fixed-fps 60 --path . --script tests/check_play.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_play.gd
~~~
