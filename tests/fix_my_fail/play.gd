extends SceneTree
## Headless pass-and-play preview. Print an incident, then run with two slots.
## godot --headless --path . --script tests/fix_my_fail/play.gd -- swap-09-1 1 2
## No scene, rendering, campaign writes, solution file, or network required.

const Session = preload("res://logic/fix_my_fail/session.gd")


## Show just the played actions and the visible result, never the solving pair.
func describe(label: String, trace: Dictionary) -> void:
	var end: Dictionary = trace.frames.back()
	print(label, " | ", " > ".join(trace.moves.slice(0, trace.accepted)))
	print("  ", trace.outcome, " | stars ", trace.stars, " | relic ", end.relic, " | fox ", end.fox)
	if trace.blocked_slot:
		print("  Cannot play slot ", trace.blocked_slot, ": ", trace.moves[trace.blocked_slot - 1])
	if not trace.reason.is_empty():
		print("  ", trace.reason)


## Exit 0 for a preview or a solved run, 1 for a miss, 2 for invalid arguments.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 1 and args[0] == "list":
		print(" ".join(Session.Catalog.ids()))
		quit()
		return
	var id := args[0] if args.size() > 0 else "swap-09-1"
	var session := Session.new()
	var error := session.start_catalog(id)
	if not error.is_empty() or args.size() not in [0, 1, 3]:
		print("Usage: -- list | ID [FIRST SECOND]")
		quit(2)
		return
	var state := session.view()
	print(id, " | board ", state.board, " | passenger ", state.entry)
	describe("Original", session.replay())
	for i in state.cards.size():
		print(i + 1, ". ", state.cards[i])
	if args.size() < 3:
		print("Swap two moves. Run again with -- ", id, " FIRST SECOND")
		quit()
		return
	if not args[1].is_valid_int() or not args[2].is_valid_int() or not session.select(int(args[1])) or not session.select(int(args[2])) or not session.view().can_play:
		print("Choose two different card numbers from the list.")
		quit(2)
		return
	var attempt := session.submit()
	describe("Replay", attempt)
	quit(0 if attempt.outcome == "solved" else 1)
