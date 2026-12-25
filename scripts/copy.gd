class_name Copy
extends RefCounted
## Every sentence the expeditions say, in one place and in the language of the
## rest of the game. Translate here. Saves and rules use IDs, never these words.
## The words for a loss are still in Hud.LOSS_TEXT.

## What the first hint points at: a physical relation, never a ring. By board and
## by the best thing that can still be reached.
const CLUES := {
	101: {"relic": "ONLY THE GATE IS IN HIS WAY", "exit": "ONLY THE GATE IS IN HIS WAY"},
	102: {"relic": "WATER TURNS FIRE INTO STONE", "exit": "WATER TURNS FIRE INTO STONE"},
	13: {"relic": "HOT LAVA WASHES SOMETHING LOOSE", "exit": "WHO STAYS WHEN THE FLOOR GETS HOT?"},
	15: {"relic": "WHAT JUMPS UP WHERE THE STONES LAND?", "exit": "EVEN A GIANT MOVES FOR FALLING STONES"},
	14: {"relic": "TWO THINGS COME DOWN THE SAME CHUTE", "exit": "THE PRESS HAS ONE TOOTH LEFT"},
	106: {"relic": "THE CART CAN CARRY MORE THAN ORE", "exit": "WHAT KEEPS THE CART ON THE PLANKS?"},
	17: {"relic": "COLD DROPS CAN STILL TURN A WHEEL", "exit": "THE IRON IS AS HOT AS THE TANK"},
	108: {"fox": "GIVE IT SOMEWHERE DRY TO LAND", "relic": "GIVE IT SOMEWHERE DRY TO LAND", "exit": "ONE WAVE TAKES LOOSE THINGS ALONG"},
	109: {"fox": "WHAT HOLDS UP THE LANDING?", "relic": "WHAT HOLDS UP THE LANDING?", "exit": "HE FOLLOWS HIS NOSE"},
	110: {"fox": "THE BLUE PAWS LEAD BELOW", "relic": "THE WATER CAN ONLY TURN ONE WHEEL", "exit": "THE RAIL SHOWS WHERE HE WILL WALK"},
	111: {"relic": "SMALL THINGS SLIP THROUGH AN OPEN PACK", "exit": "THE KEY FALLS WHERE HE STANDS"},
	112: {"relic": "THE DUST ONLY LIES STILL ON AN EVEN SCALE", "exit": "ONE MARK IS SAFE, TWO ARE TOO MANY"},
	113: {"relic": "COUNT WHAT IS STILL LEFT AFTER IGNITION", "exit": "COUNT WHAT IS STILL LEFT AFTER IGNITION"},
	114: {"relic": "WHAT FLOATS GOES WHERE THE WATER GOES", "exit": "ONLY A FULL BUCKET IS HEAVY ENOUGH"},
	115: {"relic": "A BASKET HANGS BETWEEN TWO THINGS", "exit": "TWO GUARDS, TWO DIFFERENT FEARS"},
	16: {"relic": "AMBER FLOATS, BUT NOT IN STONE", "exit": "THEY HAVE TO MEET IN THE MIDDLE"},
	117: {"relic": "THE EMPTY FERRY PASSES SOMETHING", "exit": "ONE FERRY, TWO PASSENGERS"},
	118: {"relic": "WHERE WILL THE KEY SWING?", "exit": "SOMEBODY HAS TO STAY ON THE LIFT"},
	119: {"relic": "A LOCKER NEEDS A FLOOR AND AN ANCHOR", "exit": "THE FIRE COUNTS EVERY MOVE"},
	120: {"relic": "WITH THE KEY IN THE PACK, A HAND IS FREE", "exit": "WHAT DOES THE SECOND PLATE CLOSE?"},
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


## What a hint has to admit when something better is out of reach. secret is true
## while a hidden way is still open, which the hint keeps to itself.
static func left(goal: String, s: Dictionary, secret: bool) -> String:
	if goal == "exit" and s.fox == "camp":
		return "THE FOX WENT HOME, THE EXIT IS STILL THERE"
	if goal == "exit":
		return "THE WAY OUT IS OPEN" if secret else "ONLY THE EXIT IS STILL REACHABLE"
	if goal == "relic" and s.level in ExpeditionRules.FOX_ROOMS and s.fox == "camp":
		return "THE FOX WENT HOME, THE AMBER IS STILL HERE"
	return ""


static func gold(amount: int) -> String:
	return "%d GOLD" % amount
