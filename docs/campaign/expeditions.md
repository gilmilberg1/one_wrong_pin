# One Wrong Pin | Expedition design and implementation brief

> **Since 0.33.0 the amber relic and the pins that only moved it are out of the game, by the owner's decision of Dec 27. A star is given for a win, one for a win without a mistake, one for a win without a hint. Where this document speaks of the amber, see the first section of [AGENTS.md](../../AGENTS.md).**

**Target** • Godot 4.8, portrait mobile, campaign 1–20. Design baseline [0.18.0](https://github.com/gilmilberg1/one_wrong_pin/commit/9f9bf6180c979c4d8df4d767328b75cb097c9628) on `claude/level-13-play-bk1ayp`. This is a development brief. The changes below still need implementation.

**Development order** • Build all five systems, starting with a playable end-to-end slice of 6–10. Run the tests at each milestone and continue through the remaining rooms. Keep the existing gameplay branch, art and player saves. The [campaign](README.md) still defines the original rescues and [fox brief](rescue-pilot.md) still describes the staging. This document governs new scoring, new actions, persistence, hints, input and scope where they differ. The fox is now in scope. The old experimental flag is useful during development. Ship the completed experience enabled. No additional approval gate between milestones.

- [Room specifications and alternate routes](expedition-rooms.md)
- [Machine-readable examples for development](expedition-cases.json)
- [Original 124 regression traces](acceptance.json)
- [Project conventions and phone tests](../../AGENTS.md)

## What the player should feel

“Those three teeth will be gone if I move the wrong thing. I can get out now. Can I bring the fox and the blue stone too?”

A successful walk can leave the treasure behind. A risky decision can change a destination while still allowing an escape. A cautious player can test the tension on a rope without being told whether the move is safe. Retry remains immediate. A completed rescue always opens the next level, including a one-star rescue with no money left.

The old reducer admits only one winning pull count in 16 of 20 rooms. Only positions 10 and 18 have two distinct inclusion-minimal winning pin sets. Keep the old personal best available in details. Put the fate of the party, recovered treasure and unbanked haul ahead of pull count in the main UI.

## 1. Four expeditions and one vulnerable pouch

| Expedition | Positions | Main lesson | Last room |
| --- | --- | --- | --- |
| The Cistern | 1–5 | Watch where a substance will land | The crusher |
| The Blue Trail | 6–10 | Carry a passenger and choose a route | The fork |
| The Old Works | 11–15 | Move a character before finishing the setup | The two guards |
| The Last Lift | 16–20 | Preserve scarce resources and coordinate survivors | The last crossing |

### Economy v1

These numbers are tunable initial values. Keep them in one versioned balance resource, in integer gold. The expedition starts with **25 loose gold** in a pouch. No entry cost. The pouch can never go below zero. Locked vault totals, earned stars and unlocked cosmetics can never decrease. Show the current pouch, the next checkpoint and the exact maximum loss before another pull.

| Event in a scored room | Pouch change | Scope |
| --- | ---: | --- |
| First valid defeat or deliberate abandonment after a move | −8 | Once per failed attempt |
| Further defeats or abandonments in the same room | −12 each | Reset the failure count on entry to a new room |
| Reveal the contextual clue | −3 | Once for this room in this run |
| Reveal exact moves after the clue | −5 more | Once for this room in this run, later pulses free |
| Survive | +15 | First win of this room in this run |
| Deliver this room’s treasure | +5 | On that win only |
| Earn the third star | +5 | On that win only |

- Each debit is clamped independently. A hint remains available with an empty pouch. Confirm the actual cost before charging, including when the cost is zero. Reopening a purchased hint or a pause never incurs a second fee. A failed attempt also forfeits the clean bonus for this room only. Do not deduct that bonus again.
- A deliberate restart after at least one accepted move while still playing counts as one abandonment. Show “Restart · lose 8” and Cancel. Show a paw icon if that action will also end the escort. Restart before the first accepted move is free and retains paid hints and eligibility state. One loss followed by Retry is one charge. A result already committed is immune to double taps, replay, delayed callbacks and restart during its animation.
- On completing 5, 10, 15 or 20 apply the room award first, then bank immediately before displaying Next. Store the **best completed total per expedition**. Increase the vault only by the positive difference above that best. The vault is the sum of the four bests, from 0 to 600. Show this as “Best hauls”, never as spendable cash. No replay farming. A perfect expedition ends at 150.
- Permanent display unlocks at 100, 200, 300, 400 and 500 vault gold (since 0.34.0) are a brass pouch clasp, leather backpack trim, moonstone pin rings, a miner helmet finish and a gold minecart in the finale. Use the existing art language. Appearance only. Let the player select unlocked finishes in Pause. Neither campaign progress nor a secret route requires a cosmetic.
- Example • two perfect rooms leave 75. A failure in the third drops it to 67. Retry, collect treasure and survive for 20, yielding 87. Two perfect rooms bring the total to 137. A prior best of 132 adds 5 to the vault. Replaying for 121 adds zero. Display both the run total and the credited delta.

### Run lifecycle

- Fresh play opens room 1 in expedition 1. After banking, Next starts the next expedition. In a partially completed legacy chapter, even a perfect remainder grants only the actual unskipped awards. The final room banks before the finale. A result replay is practice. Resuming the game cannot auto-start another payout.
- There is one active scored expedition. The picker shows **Continue expedition**, **Practice** on unlocked rooms, and **New expedition** at unlocked chapter starts. Opening practice suspends and preserves the scored state exactly, including accepted moves and escort. Practice is clearly marked, isolated, uses free hints, may update the original best-pulls value, and cannot change stars, discoveries, pouch, records, unlocks or campaign position. A scored attempt cannot turn into practice retroactively.
- Starting a different scored expedition explicitly discards only the active pouch and active escort after confirmation. To retake a three-star challenge, start that five-room expedition again. The next ordinary Retry always continues the current room. A fresh player should never need to replay a cleared room to advance.
- An old save partway through an expedition continues at its exact current position. Initialize a partial expedition with zero loose gold and no credits for skipped rooms. Bank only what the player actually earns. Full rewards remain available by starting at the chapter entrance. If the current position is a chapter entrance start with 25. Preserve the legacy pre-campaign crocodile exception. Existing finished boards receive their one proven rescue star, never guessed no-hint awards. Mark missing history as unknown in details.

## 2. Results, stewardship and discoveries

Evaluate stars on the **same winning attempt**, then save the maximum per stable board ID. Never construct a perfect result by combining different attempts.

| Result | Rule |
| --- | --- |
| 0 | No rescue yet. A defeat never lowers existing stars |
| 1 | The existing primary win condition was reached |
| 2 | Win with this room’s optional treasure delivered |
| 3 | Both above, every required passenger safe, no failure or charged restart since entering this room in the current expedition, and neither hint tier used here |
| Diamond | Separate permanent discovery stamp on a winning secret route at 5, 10, 15 or 20. No substitution for a star. No gold multiplier |

The normal treasure chest at the exit represents survival. A visible **small amber relic** in a separate holder is the second objective. Show it move into the pouch on collection. A missed relic dims and remains visible in its resting place. The player must understand the opportunity closed. In rooms 1–2 it is bundled with the lesson. In rooms 8–10 the third star requires the fox milestones even if the player entered alone. Both original explorers remain mandatory wherever the base board requires them.

Each diamond fills one window in a four-piece mural on the finale screen. At four, play a short silent reveal of the miners and fox leaving the cave at sunrise. Show a carved clue in each corresponding room. Discoveries depend on physical events, never a hidden swipe, a device clock or speed. The normal hint solver cannot disclose a secret. Earning one with assistance still counts.

## 3. Fox, route choices and hints

Implement the [fox sequence](rescue-pilot.md) with one reusable rig. Room 8 offers the passenger every fresh attempt. Win 8 with the fox to carry it to 9, then escort it across 9 to enter 10 together. A lost escort on 9 or 10 never blocks the miner. The upper exit gives the shelter stamp when accompanied. The lower and secret exits support reunion. Save the lantern reward and family portrait permanently, once. No depiction of injury to the fox.

- If the fox retreats and the miner still wins, apply the ordinary two-star maximum and gold formula. Retreat itself costs no gold. If the miner also loses, charge one defeat only.
- Retry on 9 or 10 after losing the passenger starts that room alone. The optional **Bring the fox from 8** starts a separate three-room rescue replay, suspending the scored run. This is the sole practice exception. It may grant the permanent shelter, reunion and lantern. It cannot feed gold, stars, diamonds, or a passenger back into the suspended run. Show “Fox rescue only” before entering. Return to the suspended outcome afterward. No full expedition reset is required to see the family.
- The first hint teaches a physical relationship. A proactive tutorial pulse in 1–2 is free and never marks a hint purchase. The second is a separate, priced **Show move** action. Never silently execute a move. A clue or reveal disqualifies the clean bonus for that room even at zero actual cost. Until bought, tapping the bulb only opens the choice. Cancel costs nothing.
- Prioritize a possible companion rescue, then the visible relic, then survival. If the better goal is already impossible, explicitly show “Only the exit is still reachable” or the specific remaining goal. Never suggest a move that silently abandons a still-reachable passenger. If no win is possible, show the cause and the restart action without charging for an empty hint. Skip removed, inactive and unavailable pins.
- Implement an objective-aware breadth-first search over the full stable state. The key includes board ID, opened pins, material destinations, remaining teeth, route selectors, timed objectives, passengers and relevant event flags. Do not equate two positions just because their sorted pin IDs match. Avoid replaying animation during search. Use the same pure reducer for gameplay and search. Keep UI, save files and economy outside the search state.

## 4. Pull tension and reversible intent

The current [PinInput](../../scripts/pin_input.gd) commits a drag at 13 dp and a tap on release. Replace the early drag commitment with a visible release detent. Keep fast taps, mouse and an accessible alternative for edge rings. Reuse [Pin.hold and Pin.follow](../../scripts/pin.gd).

| Input | Visible feedback | Effect on puzzle |
| --- | --- | --- |
| Press a ring | Grip highlight and a brief glance toward its load | Capture one pointer and its starting transform |
| Outward travel below 6 dp | Small mechanical play | Tap candidate |
| Travel at least 6 dp, below 24 dp | Shaft follows the axis. Reservoir ripples, chain tightens or a few dust motes fall | Preview only. Releasing cancels |
| Reach 24 dp outward | A brass notch meets the collar. Ring glints once | Armed, still reversible |
| Return below 18 dp after arming | Glint extinguishes | Disarm. Releasing cancels |
| Release while armed | Withdraw from current preview offset, then settle physical effects | Commit once through Board.pull |
| Move backward more than 9 dp or sideways more than 34 dp | Spring to rest | Cancel the entire gesture until pointer-up |

- A short tap is a release in at most 220 ms with maximum radial motion below 6 dp. In default mode it commits once for players already accustomed to tapping. Holding still longer enters inspection and releasing without arming cancels. Once a gesture leaves tap range it can never become a tap again. Use the release coordinate as the last sample. An outward excursion and return must never fire on lift.
- Where an edge leaves less than 24 dp of drag room use the same direct tap or the accessibility setting **Confirm taps**. With that setting a short tap selects and previews. A second tap on the same ring commits. Tapping elsewhere clears, tapping a different ring selects it. No timed double tap required. Expose Cancel on the HUD while selected. A deliberately armed drag still works. Make this setting discoverable in Pause.
- Treat 18–24 dp as hysteresis. A previously armed drag stays armed at 18. A fresh drag at 23 is unarmed. Keep the 48 dp minimum targets, nearest-ring hit testing, uniform coordinate transforms, safe areas, and ignore emulated duplicate touch events. A secondary finger cannot commit or restart the primary gesture. Pause, app background, pointer cancellation, level switch or a resized viewport cancels preview. Releasing a stale finger invokes nothing.
- Preview physics are cosmetic only. Restore every prop on cancel within about 150 ms. No real liquid transfer, collision, reducer call, hint, random draw, save write, timer tick, or score event. Reactions must follow load type only. The miner looks at a moving bar whether safe or unsafe. No green or red correctness oracle. A reduced-motion setting suppresses shake and particles but retains the notch and the movement itself.
- Bind animation to the board clock. Warm up new materials. Keep the tension legible at 720 × 1600 in Hebrew on a Redmi 13C. New board Controls stay LTR. Localize the copy separately. Retain the existing visual rules, including no cross motifs. No required audio or haptics.

## 5. HUD and player feedback

**During play** • Keep pause, level label and restart in the header. A compact pouch with its loose total sits in the existing footer to the left of the hint bulb. A five-notch path to the next vault sits to the right. A small paw travels with the miner during escort. Keep clear of all ring targets. Put the vault breakdown, awards, controls and practice entry in Pause. Never cover the playing field with a permanent statistics panel.

**On failure** • Preserve the decisive frame and the existing reason. Briefly outline the physical cause. Animate only the actual debit out of the pouch, e.g. “−8 · 42 left”. Let the existing Retry button work immediately. No countdown, forced ad, waiting or repeated confirmation after an actual loss.

**On success** • Show this attempt’s stars, mission outcome and one line for the award. Make prior best distinct if higher. A small missing-relic silhouette explains the next challenge. Show the paw and discovery separately. Keep Next prominent. At checkpoints show “This trip 137 · Best 137 · Vault +5”. Place pull counts in details. The picker displays best stars, secret diamond and reunion badge. A one-star player can reach room 20.

## 6. Integration and save integrity

| Existing location | Responsibility |
| --- | --- |
| [Rules](../../logic/rescue_rules.gd), [layout](../../logic/pins.json) | Pure transitions, physical destinations, active pins, passenger safety, objective flags, victory and loss reasons. Extend board data by stable ID |
| [Board](../../scripts/board.gd) and level scripts | Animate state transitions only. One live accepted move, one event. Route previews independently |
| [Main](../../scripts/main.gd) | Own the session outside disposable boards. Coordinate resume, practice, Next, abandon, Retry and finale. Do not count the warm-up instances |
| [Progress](../../scripts/progress.gd) | Versioned migration, durable checkpoint, per-board bests, inventory and idempotent results |
| [HUD](../../scripts/hud.gd), finale and picker | Render the same session totals and explanations. Keep presentation separate from award decisions |

Persist a schema version and balance revision. Store the active run ID, expedition index, mode, current board ID and ordinal, loose gold, credited room IDs, failure counter, hint tier, attempt ID, event sequence, ordered accepted IDs, remaining teeth, outcome flags, passenger state, pending Next and terminal receipt. Save a separate suspended snapshot for practice or fox rescue. Store permanent stars, discovery bits, cosmetic selection, shelter and reunion, and four personal-best hauls. Derive vault total from those bests. Never use translated strings as keys.

On a legal move compute the next stable state and all scoring deltas first. Commit them in one versioned snapshot before playing the terminal animation. Deduplicate with run, room, attempt and event IDs. A checkpoint win, bank, best update and pending Next form one transaction. Keep a recoverable previous snapshot. If persistence fails, retain the last consistent state and present a retry for saving. Do not silently record two charges or continue with a half-written checkpoint.

Reconstruct through ordered pulls with effects and rewards suppressed. Restore a settled loss or win exactly once. Do not count a forced close, phone call, pause, ordinary navigation to practice or resume as an attempt. Keep the old completion, unlock and score fields intact. A corrupt new section must not erase intact legacy progress. Use English code comments and document public methods and save invariants.

## 7. Implementation backlog

| Order | Deliverable | Acceptance gate |
| --- | --- | --- |
| A | Snapshot baseline, retain original fixtures, add reversible pull and tap settings on the shared input path | No duplicate gesture or accidental commit, original taps still work. Migrate drag tests from 13 dp to the new release rule |
| B | Typed run state, pouch, hints, stars, checkpoint persistence and HUD | A 6–10 run can be saved mid-pull outcome, resumed, banked exactly once and replayed without farming |
| C | Complete vertical slice 6–10 including raft, escort, fork, single-use water routes and secret lift | Demonstrate a one-star escape, a treasure-only win, a clean reunion and the diamond. Both actor arrival and pouch totals are visible |
| D | Finish 1–5, 11–15 and 16–20 with all contracts in the room document | Demonstrate a clean three-star path for every room, all four discoveries, the final mural and the alternate paths. Keep every original ordinary rescue |
| E | Device pass, regression suite, accessibility, balance review and handoff | Full fresh and legacy-save playthroughs. Record OS, display, locale and whether tests were on device. Update AGENTS.md with remaining gaps |

Do not stop after the slice. Keep unrelated code and assets intact. No paid service, account, network dependency or store release is part of this brief. No external analytics. Keep optional playtest counters local to debug builds. The developer should provide a playable debug build where the toolchain allows, change summary, screenshots of 8–10 and the four checkpoints, automated test results and explicit unverified items.

## 8. Acceptance plan

- Run the existing commands below. Preserve the 124 legacy **rule** traces. Legacy counts of 112 pins apply to the unextended fixture. Test the updated inventory separately, including controls revealed only by earlier moves. In the new configuration, replay old inputs and assert their original rescue or loss results even where bonus outcomes differ. Include the correct passenger precondition for new tests.
- Import [expedition-cases.json](expedition-cases.json) into a new test harness. Assert the outcome after each sequence, not just the last screen. Search for a path to each objective from the corresponding starting state. Validate both orders of independent steps, an unreachable objective, no hidden auto-pulls and no reward on an unfinished animation played twice.
- Fault cases include two fingers, hollow ring, near-edge gesture, viewport change, low frame rate, pause around the notch, rapid retry and kill/relaunch before and after a bank. Check 360 × 800, 720 × 1600 and 1080 × 1920. Run input tests in English, Hebrew and Arabic, including safe areas.
- Observe first-time players before retuning. Can they explain the potential loss before dragging, the canopy before dropping the cage, and the one-use tank before draining it? Count voluntary rescue replays, exits after failure, exact hints and accidental commits. A long pause alone is not evidence of engagement. If they cannot explain a consequence, improve the visible mechanism first.

~~~sh
godot --headless --path . --import
godot --headless --path . --script logic/check_rules.gd
godot --headless --path . --script tests/check_board.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_play.gd
godot --headless --fixed-fps 60 --language he --path . --script tests/check_campaign.gd
~~~
