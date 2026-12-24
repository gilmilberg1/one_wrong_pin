# One Wrong Pin • Design proposal for 0.18.x

## The fox on the raft

**Status:** proposed playtest, not an approved campaign replacement. This document changes no gameplay. Pilot positions 8, 9 and 10 only, behind a local test flag. Keep the base campaign available. Use [the existing campaign](README.md) for all ordinary rescues. Preserve the [124 original examples](acceptance.json) when the flag is off and when no companion-specific action is used.

**Question to test:** Will the player stop to consider a move when the miner can survive but a little fox they have been guiding may have to turn back?

### Why this experiment

Review baseline [0.18.0](https://github.com/gilmilberg1/one_wrong_pin/commit/9f9bf6180c979c4d8df4d767328b75cb097c9628). A traversal of the current Godot reducer found the following.

- Every win takes the same number of pulls on 16 of 20 boards. Only 10, 14, 16 and 18 allow different winning lengths. A best-pulls score gives most players no reason to improve.
- On 11 of the 19 boards after the tutorial only one opening move leaves a possible win. Even the 11-pin finale permits only one winning opener. Adding pins to a forced sequence often adds guesses.
- Only boards at positions 10 and 18 have two distinct winning sets of pins after removing redundant supersets. Many equivalent ways to order two independent chores are still the same plan.
- [Progress](../../scripts/progress.gd) records best winning pulls, position and unlocks. A retry forgets a failed attempt. [Board.hint](../../scripts/board.gd) identifies a shortest-path pin immediately. A player can follow hints repeatedly and tie a careful first solve.

These are properties of the rules. There are no measured player reactions yet. Watch real players before adopting the experiment across the campaign.

## The player experience

At the start of room 8, the helmet lamp catches two ears in an open-sided sling over the lock. A small fox looks down at the water mark and back at the miner. Behind it is a safe burrow. At the far side of the room, a stone relief shows the fox beside a larger fox under a blue lantern. Show that same lantern in the distance in all three rooms.

The player can cross alone. They can also arrange a dry seat on the raft and take the fox. Once aboard, it rides on the miner’s pack, appears in the next room, and visibly reacts when it sees the crocodile. A tiny three-arch engraving beside the lamp shows how far it is from home. No currency screen. Keep the normal pause, restart and hint controls.

A mistake has a visible, limited consequence. The miner can finish a room while the fox takes a safe side tunnel back to camp. Keep the board alive, do not show a defeat overlay unless the miner also failed. Show the fox retreating, a brief empty glance from the miner and one line, “The fox went back to camp.” Keep every cleared room and prior reward. The player can finish the campaign, or start another escort at 8. Never put waiting, lives, ads or a payment between attempts.

### Room 8 • A passenger on the raft • board 108

**A decision before the water moves.** Hang a light sling over the resting raft, with a visible return ledge for the fox. Add one small paw-stamped brass pin, `sling`. Keep the 5 existing pins and all existing paths to the chest.

- The raft must be unfolded below the sling. Pulling `sling` with the raft down and before the surge seats the fox. Anchor can be before or after seating. The original requirement for anchor before water still applies.
- Without a deck the fox steps back onto the ledge. If water rises first, the raft lifts past the sling. Either way the companion opportunity closes for this attempt, with no forced death. The dry ledge and the closing gap should explain why.
- Show the fox on the deck for the rise. On a successful crossing with the fox, show it clamber into the backpack. The new run is now carrying a passenger to room 9. A normal success without it remains valid.
- First discovery should come from footprints, a small patch of dry straw and the way the animal looks down. If needed, the first hint says “Give it somewhere dry to land.”

### Room 9 • The bell above the cage • board 109

**The obvious solution can still cost you the fox.** If the player arrived alone, play the original room unchanged. If accompanied, the miner puts the fox into a small basket on a high ledge. Add one paw pin, `basket`, for a quiet crossing above the den. A taut rope runs to a soft fabric canopy that retracts when the bars drop. The existing bell is linked to this rope. The fox cannot cross the shaking floorboards with the miner.

- With the crocodile watching the road, lowering the basket attracts it. The fox retreats to the safe tunnel. The miner can still finish.
- Drop the fish. The crocodile enters the den and turns its back. The bell rope slackens and the landing canopy stays open. Lowering the basket now sends the fox safely across.
- Dropping the bars rolls up the landing canopy, visibly taking the basket route away. If the fox is still waiting it retreats. Show the cable moving and the canopy folding. Remove the redundant paw handle once the opportunity closes.
- The original gate and hatch rules remain. Completing the room with the fox waiting on the far ledge carries it into 10. A miner loss ends this escort even if the fox has reached the ledge.
- First hint “Watch what the cage rope is holding.” Keep this a stable turn-based window with no timing test. The player may put the phone down for an hour after the fish falls.

### Room 10 • Two exits • board 110

**The shorter solution gives up the reunion.** Use the existing fork, upper troll, lower hot lane, switch, shield and water. Add no pins. From the opening frame show a warm shelter on the upper deck and a larger fox calling from the blue-lit lower tunnel. Blue paw prints run along the lower lane. Demonstrate the destination of the rail tongue before the gate is pulled.

- Upper route, minimum 3 moves. The miner reaches the chest. The passenger stays at the shelter. Show a small lasting shelter stamp on room 10. Keep the miner’s 3-pull record.
- Lower route, minimum 4 moves. Deliver the passenger back to its family. Allow every valid order that ends on the lower route. Do not demand exactly four moves. The reward is a short reunion, then a blue lantern hanging from the miner’s pack in subsequent rooms, plus the two foxes on the room picker coin. The lantern is a permanent appearance unlock. Show it in silhouette in room 8 so its meaning is clear.
- An upper clear never removes an earlier reunion. A lower clear without a passenger awards ordinary completion only. Do not turn a 4-pull reunion into an inferior-looking result. Celebrate who arrived before showing pull count.
- If players always take the lower route because the choice looks trivial, test a visible shared resource in a later iteration. Do not add random failures to generate tension.

## Rules for retries and persistence

- The first attempt in 8 is free and can always be started again. The stake begins once a passenger is secured. Replaying 8 starts a new chance. Losing on 9 or 10 ends the escort, with instant normal Retry on the current room. Offer a small separate “Bring the fox from 8” action on the outcome panel, including when the miner won alone. Never automatically send a player back two rooms.
- After a loss, allow the player to revisit the exact missed interaction in a no-reward practice replay for that room. Keep that enhancement for a second pass if necessary. The principal experiment is the passenger and the optional outcome.
- Restart on the same room with no accepted move is free. Jumping out of the escort through the room picker, or restarting after an accepted move during the escort, ends that run. Show the consequence on the button before it commits, with a one-tap cancel. A player going to the next room from a win must never lose the passenger. Restart during a loss animation cannot revive it.
- Pause, backgrounding, a call or process death must never charge an attempt. Persist the stable board ID, ordered accepted pulls, escort stage, pending next board and outcome at each accepted move. Restore the committed result on relaunch. Rebuild from the ordered inputs with effects suppressed if needed. Do not write progression during the temporary warm-up board. Resume a settled win just before Next, without duplicating the award.
- Campaign saves predating this experiment default to no active escort. Preserve all personal bests and unlocks. Use a separate versioned save section. Distinguish temporary passenger state from permanent shelter and reunion records. Starting a later room from the picker never fabricates a passenger.
- Distinguish a protected run from practice. The first hint explains one physical relationship and never reveals a ring. A second explicit “Show the move” can highlight a valid next ring. During an escort it must lead toward the companion objective. Keep the rescue accessible and record assistance separately. Do not break an escort merely because the player needed help.
- For a separate test of ordinary levels, give each room a repeatable clean-run mark for a win on the first try of a three-room stretch without a revealed move. Keep ordinary completion permanent. On a failed attempt, show the number of rooms completed cleanly before the mistake. Never mark a save permanently ineligible. Test this separately to learn whether the fox itself mattered.

## Integration notes for the implementing agent

- Keep room and companion decisions in the deterministic rules layer. The active run is owned by the session, not by a disposable scene. [Main](../../scripts/main.gd) opens two board instances for warm-up. Count only an accepted input from the live board, never the number of times a board is constructed.
- Preserve the original reducer in normal play. Make companion state part of the search key when active. The current sorted open pins cannot distinguish “basket before bait” from “bait before basket”. Search for a win with the requested passenger outcome. Skip inactive paw pins. Use a generic win solver only if the passenger opportunity has already closed.
- Use the existing [raft animation](../../scripts/level_108.gd), [den and bell](../../scripts/level_109.gd), [rail tongue and two walks](../../scripts/level_110.gd), [HUD](../../scripts/hud.gd) and [progress store](../../scripts/progress.gd). Use the board clock, safe LTR layout and the actual Hebrew 720 × 1600 target. No new real-time clock. Reuse one fox rig with a distinct adult silhouette for the reunion.
- Test both routes, the fate of the passenger and the cause of every missed rescue. On a failed attempt keep the decisive object highlighted briefly. The original failure animation and instant retry remain available.

## Acceptance examples

Every row starts fresh with the indicated passenger state. Additional valid paths are welcome.

| Room | Passenger at entry | Pulls or interruption | Required result |
| --- | --- | --- | --- |
| 8 | Available | raft → sling → anchor → water → gate | Win with passenger |
| 8 | Available | anchor → raft → sling → water → gate | Win with passenger |
| 8 | Available | sling → raft → anchor → water → gate | Win alone, fox retreated |
| 8 | Available | raft → anchor → water → gate | Original win, no passenger |
| 9 | Riding | bait → basket → cage → gate | Both cross |
| 9 | Riding | basket → bait → cage → gate | Miner wins alone, same pulled set as above |
| 9 | Riding | bait → cage → gate | Canopy retracts, miner wins alone |
| 9 | Riding | bait → basket → gate | Original free-crocodile defeat, retry here alone |
| 9 | Riding | bait → pause → phone restart → basket → cage → gate | Both cross exactly once |
| 10 | Riding | cart → rocks → gate | Shelter stamp, no new reunion |
| 10 | Riding | shield → water → switch → gate | Reunion and lantern |
| 10 | Riding | switch → shield → water → gate | Same reunion |
| 10 | Alone | switch → shield → water → gate | Campaign win only |
| 10 | Riding | switch → water | Original steam loss, no campaign rollback |
| 10 | Riding | Retry before the first pull | Preserve passenger |
| 10 | Riding | switch → manual retry with confirmed abandonment | Retry 10 alone, retain all previous awards |

## Decide whether to keep it

Watch a few players try these rooms without coaching. Compare with ordinary 8–10 on different first-time players if possible. Look for three behaviors.

1. Before touching the cage, can the player point to what will happen to the basket and explain why?
2. When the miner wins alone, does the player choose to go back for the fox without being told to?
3. Does a player who loses the passenger still want to finish the room, or do they quit because the trip back feels too long?

Use local debug counters only if useful. Track first accepted pull, immediate losses, exact hints, deliberate escort reattempts and abandoned sessions. A longer pause can signal confusion. Pair observations with the player’s explanation. If the canopy is unclear, improve the mechanism before adding penalties. If repeating two rooms feels tedious, restart the escort at the last safe shelter. Expand beyond these three rooms only after seeing whether the choice matters.
