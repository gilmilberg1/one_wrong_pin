class_name Copy
extends RefCounted
## Every sentence the expeditions say, in one place and in the language of the
## rest of the game. Translate here. Saves and rules use IDs, never these words.
## The words for a loss are still in Hud.LOSS_TEXT.

## What the first hint points at: a physical relation, never a ring. By board and
## by the best thing that can still be reached.
const CLUES := {
	101: {"exit": "ONLY THE GATE IS IN HIS WAY"},
	102: {"exit": "WATER TURNS FIRE INTO STONE"},
	13: {"exit": "WHO STAYS WHEN THE FLOOR GETS HOT?"},
	15: {"exit": "EVEN A GIANT MOVES FOR FALLING STONES"},
	14: {"find": "WHAT SHOOK LOOSE NEEDS A PLACE TO LAND", "exit": "THE PRESS HAS ONE TOOTH LEFT"},
	106: {"exit": "WHAT KEEPS THE CART ON THE PLANKS?"},
	17: {"exit": "THE IRON IS AS HOT AS THE TANK"},
	108: {"fox": "GIVE IT SOMEWHERE DRY TO LAND", "exit": "ONE WAVE TAKES LOOSE THINGS ALONG"},
	109: {"fox": "WHAT HOLDS UP THE LANDING?", "exit": "HE FOLLOWS HIS NOSE"},
	110: {"fox": "THE BLUE PAWS LEAD BELOW", "find": "THE WATER CAN ONLY TURN ONE WHEEL", "exit": "THE RAIL SHOWS WHERE HE WILL WALK"},
	111: {"exit": "THE KEY FALLS WHERE HE STANDS"},
	112: {"exit": "ONE MARK IS SAFE, TWO ARE TOO MANY"},
	113: {"exit": "COUNT WHAT IS STILL LEFT AFTER IGNITION"},
	114: {"exit": "ONLY A FULL BUCKET IS HEAVY ENOUGH"},
	115: {"find": "ONE BANG CAN DO TWO JOBS", "exit": "TWO GUARDS, TWO DIFFERENT FEARS"},
	16: {"exit": "THEY HAVE TO MEET IN THE MIDDLE"},
	117: {"exit": "ONE FERRY, TWO PASSENGERS"},
	118: {"exit": "SOMEBODY HAS TO STAY ON THE LIFT"},
	119: {"exit": "THE FIRE COUNTS EVERY MOVE"},
	120: {"exit": "WHAT DOES THE SECOND PLATE CLOSE?"},
}
## Why no rescue is left although nobody lost yet.
const STUCK := {
	113: "NOT ENOUGH TEETH ARE LEFT", 119: "NOT ENOUGH TEETH ARE LEFT",
	115: "THE BARS BLOCK THE SIDE TRACK", 16: "THE BOWL IS OPEN, NOTHING CAN MIX",
}
const FOX := {
	"riding": "THE FOX COMES ALONG", "camp": "THE FOX WENT BACK TO CAMP",
	"shelter": "THE FOX IS SAFE IN THE SHELTER", "reunion": "THE FOX IS HOME",
}


## The words of a clue. goal is what can still be reached.
static func clue(board: int, goal: String) -> String:
	var words: Dictionary = CLUES[board]
	return words.get(goal, words.exit)


## What a hint has to admit when something better is out of reach.
static func left(goal: String, s: Dictionary) -> String:
	return "THE FOX WENT HOME, THE EXIT IS STILL THERE" if goal != "fox" and s.fox == "camp" else ""


## Why the last win has a dark star.
static func missed(flaws: Array) -> String:
	match flaws:
		["mistake"]:
			return "A MISTAKE COST ONE STAR"
		["hint"]:
			return "A HINT COST ONE STAR"
		["mistake", "hint"]:
			return "A MISTAKE AND A HINT COST TWO STARS"
	return ""


static func gold(amount: int) -> String:
	return "%d GOLD" % amount
