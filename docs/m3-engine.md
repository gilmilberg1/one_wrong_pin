# FIX MY FAIL • M3 engine handoff

Branch `codex/m3-fix-my-fail` starts at [0838ea7](https://github.com/gilmilberg1/one_wrong_pin/commit/0838ea7aa4630c61dbc0139381ea0aa5319b3a32). The engine and a command-line demo work without a game scene. The existing game still opens normally. No changes to M1/M2, the campaign, the HUD, the miner, saves, assets, or project settings. No in-game button, Android build, remote links or web sharing yet.

## Try the fox room

From the repository root with Godot 4.8 on PATH, run the first command for the incident. The second tries a correction. The third lists all IDs. The last verifies the catalog, every swap, replay and input handling.

~~~sh
godot --headless --path . --script tests/fix_my_fail/play.gd -- swap-09-1
godot --headless --path . --script tests/fix_my_fail/play.gd -- swap-09-1 1 2
godot --headless --path . --script tests/fix_my_fail/play.gd -- list
godot --headless --path . --script tests/fix_my_fail/check.gd
~~~

On board 109 the original basket drops too early. The fox retreats to camp. Swap the fish and basket to deliver both passengers with the amber. The challenge reaches three local stars. No money or campaign stars change. CLI exit codes are 0 for preview, list or success, 1 for a legal submitted miss, and 2 for invalid input.

## Contract for the future screen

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

Next, build an isolated illustrated-card scene for the fox challenge following [M3 in the roadmap](roadmap.md). Agree on a read-only replay adapter with the M2 owner before connecting any shared scene. Recheck the tests on the combined branch and on device. Keep this handoff local to M3 while the M1/M2 agent owns the root status file.
