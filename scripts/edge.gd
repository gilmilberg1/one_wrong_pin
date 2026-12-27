class_name Edge
extends Line2D
## The dark edge that every painted thing has, behind a rope or a chain that runs
## along points. Add it to the line itself.


func _init(wider := 5.0) -> void:
	width = wider
	default_color = Color(0.03, 0.02, 0.02, 0.8)
	joint_mode = LINE_JOINT_ROUND
	antialiased = true
	show_behind_parent = true


func _process(_delta: float) -> void:
	points = (get_parent() as Line2D).points


func _enter_tree() -> void:
	width += (get_parent() as Line2D).width
