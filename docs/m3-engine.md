# FIX MY FAIL • M3 handoff

Branch `codex/m3-fix-my-fail` starts at [0838ea7](https://github.com/gilmilberg1/one_wrong_pin/commit/0838ea7aa4630c61dbc0139381ea0aa5319b3a32). Main adds [one layer](../scripts/fix_my_fail/entry.gd) at the end of its ready method. All other implementation files are M3-specific. The campaign, pause menu, board scripts, saves, art, audio, exports and M2 interfaces remain under their existing owners.

## Play on one phone

1. Pause a campaign room and tap **FIX MY FAIL** below the existing menu. The first incident is the fox in room 9. Prev and Next browse all 22 incidents. The second and third are the pan in room 3 and a distant exchange in room 13.
2. Watch the missed rescue. Hold a move card to see its ring and load on the intact board. Let go over the card to select it. Tap two cards to preview their new order. Tap a selected card again or choose Undo to change your mind.
3. Press Play for one attempt. The room plays until a win, loss or blocked card. Use Original and My swap to compare, Retry for another free attempt, or Exit to return to the still-paused campaign.
4. After a campaign win that missed an objective, pause before leaving the room. **CHALLENGE A FRIEND** appears only for an eligible incident. Pass the phone to the next player. No account, upload, link or device sharing is involved.

## Integration

- [Screen](../scripts/fix_my_fail/screen.gd) owns hit testing and [the illustrated strip](../scripts/fix_my_fail/cards.gd). [Projector](../scripts/fix_my_fail/projector.gd) builds disposable instances of the original scenes. It checks each state against a trace, suspends the scene during local pause, and restores the frozen campaign's shader clock on exit. The live board remains paused. No replay connects a judge or reward listeners.
- The M2 disaster format (for example `13:crocodile`) is independent of M3. A fatal replay is never a near-win. The integration test checks the example against the reducer and refuses it as a swap invitation, regardless of variant. M3 does not consume a moment signal. If M2 later observes every board globally, restrict recording and rewards to the live expedition. Check for duplicate sound and haptics on the combined build.
- To integrate, preserve the single `add_child(preload("res://scripts/fix_my_fail/entry.gd").new())` in Main's ready method after opening the first room. Fetch both branches and merge normally. Keep Claude's other Main edits. The layer expects the existing pause menu, Page, sheet, safe top and board clock.

## Try the fox room

From the repository root with Godot 4.8 on PATH, run the first command for the incident. The second tries a correction. The third lists all IDs. The last verifies the catalog, every swap, replay and input handling.

~~~sh
godot --headless --path . --script tests/fix_my_fail/play.gd -- swap-09-1
godot --headless --path . --script tests/fix_my_fail/play.gd -- swap-09-1 1 2
godot --headless --path . --script tests/fix_my_fail/play.gd -- list
godot --headless --path . --script tests/fix_my_fail/check.gd
~~~

On board 109 the original basket drops too early. The fox retreats to camp. Swap the fish and basket to deliver both passengers with the amber. The challenge reaches three local stars. No money or campaign stars change. CLI exit codes are 0 for preview, list or success, 1 for a legal submitted miss, and 2 for invalid input.

## Session API

- Preload [session.gd](../logic/fix_my_fail/session.gd) and instantiate it separately from the live game. The mechanics use [ExpeditionRules](../logic/expedition_rules.gd) exclusively. Leave scoring, saves, callbacks, rendering and audio outside this module.
- Start with `start_catalog("swap-09-1")`, then `swap-03-1` and `swap-13-1`. They teach the basket, pan and a non-adjacent swap. Empty string means success. An error leaves a previous live attempt intact. Use `Session.Catalog.ids()` for the full list.
- Read `view()` for phase, board ID, passenger at entry, card order, selected slots, generation, paused and can_play. Empty phase has no cards. Card slots start at **1**. Board IDs differ from campaign positions. Use `select(slot)` to toggle each slot and `undo()` to clear the pair. A third selection is ignored until deselection. The draft only rearranges labels. It exposes no answer or simulated outcome.
- Capture `generation()` on Play button press, then call `submit(token)` on release. A valid pair consumes the attempt, including an impossible reordering. A second Play returns a locked error. Pause with `set_paused(true)` and suspend the scene clock too. Resume with false. A free `retry()` keeps the incident but clears the draft and result. `close()` releases the incident. Ignore late callbacks whose generation differs.
- Show the original with `replay()` and the submitted run with `replay(true)`. Both return copies. Each trace contains moves, accepted count, outcome, reason, blocked_slot, local stars and frames. Frame 0 is initial. Frame i follows accepted card i. Animate only the accepted prefix, using adjacent frames for before/after. If blocked_slot is positive, point to that card. Keep the actual failure reason for a loss. Never call the live Main judge, trip.pull, bonus, album discovery or Progress.record for these runs.
- A wrong pair can lose, finish while missing the objective, hit an unavailable control, or win before using every card. An early exit cannot count as a solution. Only a complete legal sequence with `stars(final_state, true) == 3` solves the challenge.

## Curated and personal incidents

[The catalog](../logic/fix_my_fail/catalog.gd) contains the ordered starting moves and starting conditions only. [The QA fixture](fix-my-fail-cases.json) includes expected answers. Keep test data and test scripts out of any future recipient payload. Do not send a local result or a complete save.

[Challenge](../logic/fix_my_fail/challenge.gd) supplies `invitation(id)` for a versioned catalog ID, or `personal(board, entry, moves)` for an isolated local candidate. Use the ordered accepted pin IDs from the beginning of a single attempt. Sorted open pins lose timing. Entry is `none` or, only on boards 109 and 110, `riding`. Board 108 starts with the fox available under the existing rules and uses `none` as input.

Use `Challenge.evaluate(recipe)` to check eligibility before showing a local handoff. Reject any result containing `error`. Open an eligible recipe with `session.start(recipe)`, which validates again. Version 1 accepts 4–7 unique legal pulls with no hidden discovery pins, a complete below-three-star rescue, and exactly one solving exchange of any two positions. Actual deaths belong to M2. Unknown versions and fields, invalid passengers, illegal actions, ambiguous puzzles and impossible repairs are refused. Bump the recipe version if a future rule change alters the interpretation of existing IDs.

## Verification and next step

Godot 4.8 stable, headless Linux. [Automated checks](../tests/fix_my_fail/check.gd) cover 22 incidents from ten positions, 215 possible pairs, including 22 unique fixes, 152 losses, 28 partial wins, 9 early exits and 4 unavailable moves. They also verify invalid input, stale attempts, replay isolation, repeat submissions, pause, resume, retry and personal candidates. The engine has no dependency on session storage, network or gameplay nodes. This test cannot assess clarity on a real phone.

Run the [integration suite](../tests/fix_my_fail/screen.gd) after import. It boots Main with isolated test saves, sends touch events through the viewport, runs every incident and correction on the campaign scenes, compares save bytes and verifies the local handoff.

~~~sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/fix_my_fail/screen.gd
godot --headless --path . --fixed-fps 10 --script tests/fix_my_fail/screen.gd
~~~

Remaining QA includes an Android device, the merged M0–M2 build and an unprompted phone handoff. Check the pause entry at the bottom of a short screen, hold highlights, readability of six-card rooms, backgrounding during a pull and returning to the exact paused campaign. M4 web links and video sharing are outside this mode.
