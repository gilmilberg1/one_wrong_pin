extends RefCounted
## Offline M3 catalog. Keep only the starting conditions and the missed run.
## Keys are stable invitation IDs. Their order starts with the three tutorials.
## The QA fixture contains answers and must never be a runtime dependency.

const RUNS := {
	"swap-09-1": [109, "riding", "basket bait cage gate"],
	"swap-03-1": [13, "none", "pan lava water gate"],
	"swap-13-1": [113, "none", "pouch key guard fuse trolley gate"],
	"swap-03-2": [13, "none", "lava water pan gate"],
	"swap-05-1": [14, "none", "stop key tray gate"],
	"swap-06-1": [106, "none", "bag brake ore gate"],
	"swap-06-2": [106, "none", "brake ore bag gate"],
	"swap-07-1": [17, "none", "chute water right left"],
	"swap-07-2": [17, "none", "water right chute left"],
	"swap-11-1": [111, "none", "dock pocket gate key latch"],
	"swap-11-2": [111, "none", "dock gate key pocket latch"],
	"swap-12-1": [112, "none", "catch right scoop sand left bell"],
	"swap-12-2": [112, "none", "catch right sand left scoop bell"],
	"swap-14-1": [114, "none", "sieve water bucket gate tip"],
	"swap-14-2": [114, "none", "bucket sieve water gate tip"],
	"swap-14-3": [114, "none", "bucket water gate sieve tip"],
	"swap-14-4": [114, "none", "sieve weir water gate"],
	"swap-14-5": [114, "none", "weir water sieve gate"],
	"swap-15-1": [115, "none", "basket bait cage cart rocks gate"],
	"swap-15-2": [115, "none", "cart bait basket cage rocks gate"],
	"swap-15-3": [115, "none", "cart bait rocks basket cage gate"],
	"swap-15-4": [115, "none", "cart bait cage rocks basket gate"],
}


## Return an independent list in presentation order.
static func ids() -> Array:
	return RUNS.keys()


## Expand an ID to an isolated input for the engine. Unknown IDs return {}.
static func lookup(id: String) -> Dictionary:
	if not RUNS.has(id):
		return {}
	var row: Array = RUNS[id]
	return {"board": row[0], "entry": row[1], "moves": Array(row[2].split(" "))}
