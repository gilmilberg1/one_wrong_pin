# One Wrong Pin | Playable milestones after 0.21.0

**Start with M0 and M1 only.** The first delivery is an installable Android debug build of the upgraded crocodile room with an easy comparison against the current version. The rest of the campaign remains playable. The owner reviews the feel on a phone before a broad rollout. This document is a plan. Check off milestones only after delivering and testing them.

Baseline [3db21ab](https://github.com/gilmilberg1/one_wrong_pin/commit/3db21abe91d35c22ee9e267b55108d23be7490a3) on `claude/level-13-play-bk1ayp`. Read [AGENTS.md](../AGENTS.md) and inspect current changes first. Preserve all 20 campaign rooms, 8 bonus rooms, fox, inventory, expeditions, saves and existing art. No new currencies or lives. Keep code comments and API documentation in English. Report to the owner in Hebrew.

## Release sequence

| Delivery | What the owner can try | Dependencies |
| --- | --- | --- |
| M0 and M1 | Feel the wrong pull, laugh, then immediately play again | Current room 3 |
| M2 | Discover and replay six distinct comic endings | M1 presentation events |
| M3 | Fix a failed objective with one swap on a single phone | M2 replay data |
| M4 | Challenge a friend who has no app installed | M3 and a lightweight browser build |
| M5 | Play a shared daily puzzle and compare a spoiler-free result | M3, M4 for links |
| M6 | Solve a five-room tower where earlier decisions affect later rooms | Independent after M3 |
| M7 | Build a rescue contraption and watch a chain reaction | M6 shared components |
| M8 | Play alternate turns with a friend on one phone, then test remote play | Dedicated duel rules and M4 for invitations |

Prioritize M0–M3. After that, choose M4 if players want to send challenges, M6 if their main request is deeper puzzles. Pilot later bets separately. Do not build a backend, publish a site or buy assets as part of the first build.

## M0 • Capture a baseline

- Use campaign position **3**, stable board **13**, [level_13.gd](../scripts/level_13.gd). Provide a debug-only Original / Enhanced toggle, with identical starting conditions and a practice save. Record the four traces below before touching presentation.
- Check a clean install and an existing 0.21.0 save. Keep a copy of the save for comparison. On a real phone log tap-to-visible-response, frame stalls, outcome and retry timing locally in debug mode only.
- Save two portrait recordings of the same run, before and after. Use 720 × 1600, Hebrew system language, the actual Redmi 13C if available. Distinguish real hardware from a desktop preview in the report.

## M1 • Make the crocodile room worth replaying

**First impression.** A helmet light sweeps across the teeth. The crocodile watches the miner. A single bubble bursts. The player can act immediately. Hold a loaded rod and hear metal under strain. Pull back and everything settles. Never give away the solution through a different reaction on safe and unsafe pins.

| Reproduce from a fresh board | Director’s brief | Anchor in the scene |
| --- | --- | --- |
| gate | Snap the jaws, hold on two blinking eyes, then have the helmet land crooked on the crocodile. It looks at the player. The miner peeks out from a ledge unharmed | _feed_the_crocodile, _toss_helmet |
| water | Steam clears around a jammed stone cork. The miner taps it. One final drop lands on his nose | _jam_the_funnel |
| lava → gate | A boot starts smoking. The miner hops back, tries to blow it out, then the helmet lamp flickers off | _step_to_the_heat |
| lava → pan → water → gate | A hot rush, a crisp catch, a cooling hiss, one cautious foot and a long exhale. Finish with the relic landing in the pouch | _release_lava, _cool_the_trench, _cross, extras for 13 |

1. **Sound and touch.** Use original or licensed effects. Make separate controls for effects, music and vibration. Keep music optional and sparse. Prioritize metal grip, scrape, release, water, lava, steam, jaw snap, helmet, boots and coins. Make the release heavier than the grip. One light pulse at the existing notch and one impact pulse at most per outcome. No vibration if disabled or unsupported. Keep the gag understandable muted.
2. **Performance.** Reuse [Miner](../scripts/miner.gd) and painted parts. Add a readable brace, a double take and a relieved slump. When the same loss repeats twice, the next attempt starts with a different silent precaution, such as checking the helmet strap. Store this only in the current play session. No new first-turn delay. Deliver a list of missing painted poses early.
3. **Camera.** A brief reaction close-up and a short hold are allowed only after an irreversible outcome. Restore framing immediately on Retry. Calm motion uses a static shot. Keep hands, ring targets and HUD in place during decisions. Make the final reaction skippable. Target under 1.5 seconds of added choreography per defeat.
4. **Event ownership.** Reuse [Board](../scripts/board.gd), existing tension preview and board time. Trigger sound and haptics at the visual event. Suppress both during warm-up, catch-up, discarded preview and backgrounding. Stop active effects on restart. Preserve the authority of the expedition transaction. Never charge from an animation or replay.

**Exit check.** Demonstrate all four outcomes, cancel before committing, pause and restart during each motion, test silent mode and calm motion, verify no lost controls, duplicate charges or delayed sound. Compare original and enhanced versions with five first-time players, alternating which version they see first. Observe voluntary retries after a win and whether anyone retells the helmet gag unprompted. A suggested early signal is three of five choosing another run after a win. Treat this as qualitative feedback, not proof. If it misses, improve timing and readability first.

## M2 • Six discoverable disasters and a reusable replay

- Start with the three M1 endings, the falling troll bridge at position 4, the crusher at 5 and the runaway cart at 6. Give each an individual storyboard, stable ID, title, thumbnail and a different punchline. One new entry per ending. Show a small album stamp after a real defeat without blocking Retry.
- Make intentional discovery possible in practice without expedition losses. Scored play keeps its usual consequences. Practice may award a cosmetic album entry only. Viewing an entry, restoring a save or simulating a hint cannot unlock another or touch money, stars or the fox.
- Store a versioned recipe for each clip. Include board ID, starting passenger, ordered accepted pulls, presentation variant, ending and rules revision. Re-simulate in an isolated board with rewards disabled. If incompatible, show the still. Keep existing saves readable. Avoid raw screen recording as the storage format.
- Add a short portrait clip export only after the in-game replay works. Aim for a self-contained 5–8 second setup, action and gag. Use the native share sheet on explicit tap and test cancellation. Offer a still and link if export is unavailable. Never upload automatically.

**Exit check.** Six distinct discoveries, one replayable offline after a cold start, repeated replay leaves save and wallet unchanged, no automatic external action. Reuse the proven presentation system in batches in remaining rooms, including the existing bonus hero fear states. Check character scale separately on 19 and 20.

## M3 • FIX MY FAIL on one phone

Start with the fox in position 9. Show the miner arriving alone and the fox safely back at camp. Freeze, then show the four moves as illustrated cards. The prompt is “Bring them both home. Swap two moves.” Highlight the corresponding object when a card is held. Let the player choose any two different cards, preview the exchange, undo selection or press Play. No drag precision required.

- Example `swap-09-1`: basket → bait → cage → gate. Exchange the first two actions. The crocodile follows the fish before the basket moves. Show the changed moment and both survivors.
- Add `swap-03-1` for the amber pan, then `swap-13-1` to teach a non-adjacent exchange. A wrong swap plays the consequence or identifies the first unavailable action. One submitted swap per attempt. Local retries are free. Show both outcomes side by side or alternate them with a scrub button.
- Use [22 developer fixtures](fix-my-fail-cases.json) covering ten positions. These are near-wins with a missed objective. They are distinct from the comic losses in the album. Use the album for an ordinary loss that cannot produce a fair swap challenge.
- Check [ExpeditionRules](../logic/expedition_rules.gd) availability before every move. Reject a move after an earlier terminal event. Validate every possible pair. Require exactly one swap that finishes with three stars under clean challenge scoring. Skip invalid, ambiguous, spoiler-sensitive and trivially short challenges. A clean challenge score is local to this mode.
- First accept curated paths only. Next offer “Challenge a friend” after a personal near-win if it passes the same test. No valid swap means no swap invitation. Never suggest all mistakes are fixable by one exchange.

**Exit check.** Automated verification of all 22 fixtures, incorrect and unavailable swaps, adjacent and distant swaps, pause, restart and old-version recipes. On one phone, hand the fox puzzle to another player with no spoken instructions. Watch whether they can explain the rule, submit a correction and want to pass it back.

## M4 • One link that actually plays

- Prototype one lightweight mobile web challenge for the fox. The first frame opens on the incident. No account, install or campaign onboarding. Share puzzle ID and version only for curated challenges. Keep expected answers out of the invitation. Do not ship all campaign art or all fixture solutions.
- Support anonymous custom challenges only after the curated link works. Limit the payload to known board IDs, validated moves and allowed starting flags. Recompute the objective. Reject unknown or obsolete payloads gracefully. Never put personal details, save data or device IDs in the URL.
- Let the recipient reply with a spoiler-free result card or a new challenge. Use an explicit share action. Test WhatsApp links on Android Chrome and iPhone Safari with and without the game installed. Test weak connectivity. Separate hosting and any public release decision from local development.

**Exit check.** A second phone can open, understand and play one challenge, then return a result. Observe how many people actually play and voluntarily send a response before expanding the web catalog.

## M5 • One Pin Today

Pick a curated challenge deterministically by UTC date and catalog version. One ranked submission per local profile per day, unlimited unranked practice afterward. Confirm before submission. Show time to reset, a spoiler-free result and the date. No campaign penalty. Resume an interrupted unsubmitted puzzle and retain a submitted result after a crash. Prevent practice before the ranked attempt from revealing the answer.

Test rollover across time zones, offline launch, duplicate taps and catalog updates. No invented global percentages. A shared leaderboard, real aggregates or cross-device enforcement need a separate online decision. Measure whether people return the next day before building them.

## M6 • A tower that remembers

Build a paper model and a deterministic state test before commissioning new art. Start with two connected chambers. Expand to five after the carry-over is clear.

1. Choose whether to release one or two of three water units to raise a raft. Both allow crossing.
2. Excess water floods the lower tunnel. Route around it or drain it into a recovery tank.
3. Power the turbine with one retained unit or a counterweight. The weight can instead open a treasure vault.
4. The lift follows the selected power route and carries the fox to a safe landing.
5. Extinguish the final fire with one remaining unit or use an emergency upper exit that leaves the treasure behind.

Show all floors in a zoomed-out overview, remaining water and downstream effects before commitment. Supply the emergency exit on every reachable route. Check every reachable state for a path to the exit. Save at each landing. No forced full-tower restart for a choice that was impossible to foresee.

## M7 • Build the chain reaction

Test one construction board with two movable pins, one boulder, a breakable plank, water and a crocodile. Snap to authored sockets. Run, pause, rewind, change one piece. First target a four-event chain ending in a safe rescue. Score distinct causal interactions and the rescue. Cap repeated collisions so a loop cannot farm points. Show a silent replay that still reads clearly. Only later allow sharing a layout after the creator proves it is solvable. Do not build a public content feed in this milestone.

## M8 • Your pin, my pin

Start with pass-and-play on one device. Design three symmetric duel boards where the first player has at least two safe choices. Alternate one committed pull each. The player triggering the disaster loses. Define a fully cleared safe board as a draw. Use exhaustive tests to detect forced first-move traps, trivial wins and excessive draws. Swap who starts each round.

After local rematches prove interesting, prototype race, fewest-pulls and survival variants using identical seeds. Only then plan remote play, authoritative results, reconnect and disconnect rules. Defer accounts and matchmaking until the local game earns repeat matches.

## Every handoff

Run the relevant suites in AGENTS.md plus new tests. Preserve the original rule outcomes, bonus timing, LTR board geometry, safe tap targets, calm motion, owner-supplied art and no-cross-shapes convention. Report the tested commit, files changed, build location, before/after evidence, what ran on a real phone, open defects and the next single task. Update the branch handoff after each playable delivery. Keep credentials, captured personal data and device saves out of Git.
