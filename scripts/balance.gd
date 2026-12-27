class_name Balance
extends Resource
## Every number of the expedition economy, in whole gold. Tune the values in
## logic/balance.tres and raise the revision, nothing else holds a copy.

@export var revision := 3
## Loose gold a trip starts with. There is no fee.
@export var seed_gold := 25
@export var first_failure := 8
@export var later_failure := 12
@export var clue := 3
@export var reveal := 5
@export var survival := 15
## For a rescue with all three stars.
@export var third_star := 5
## A bonus room: gold for the rescue, and the most that speed can add.
@export var bonus_win := 50
@export var bonus_speed := 25
## Vault totals that unlock a finish, in the order of Expedition.FINISHES.
@export var finish_at: Array[int] = [100, 200, 300, 400, 500]
