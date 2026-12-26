extends RefCounted
## Shared art for the move strip. The paintings are the same props used on the
## boards. A new personal move without a dedicated crop uses a gold pin.

const ART := {
	"basket": "extras/basket", "bait": "level_109/fish", "cage": "level_109/bars",
	"gate": "shared/pin_gate", "key": "level_14/key", "cart": "level_106/cart",
	"pan": "extras/pan", "lava": "level_13/lava", "water": "level_13/water",
	"stop": "level_14/stone", "tray": "extras/tray", "bag": "extras/bag",
	"brake": "level_106/wheel", "ore": "level_106/ore", "chute": "extras/trough",
	"right": "shared/pin_gate", "left": "shared/pin_gate", "dock": "level_111/leaf",
	"pocket": "extras/net", "latch": "level_111/collar", "catch": "level_112/pawl",
	"scoop": "extras/tray", "sand": "level_112/sandbag", "bell": "level_109/bell",
	"pouch": "extras/bag", "guard": "level_113/anvil", "fuse": "level_113/barrel",
	"trolley": "level_113/bed", "sieve": "extras/net", "bucket": "level_114/bucket",
	"tip": "level_114/tap", "weir": "extras/gutter", "rocks": "level_15/boulder_2",
}
const GOLD := Color("ffca69")
const MINT := Color("81efd6")
const RUST := Color("ff9c78")
const MUTED := Color("9eafbd")

var _icons := {}


## Load only the paintings needed by this challenge, outside the draw callback.
func prepare(moves: Array) -> void:
	_icons.clear()
	for move: String in moves:
		_icons[move] = load("res://art/%s.png" % ART.get(move, "shared/pin_gate"))


static func plate(canvas: CanvasItem, rect: Rect2, fill: Color, rim: Color, radius: int, border := 3) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = rim
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	canvas.draw_style_box(style, rect)


## Fit a single centred line without relying on the system locale or mirroring.
static func words(canvas: CanvasItem, rect: Rect2, title: String, size: int, tint: Color) -> void:
	var font := Ui.FONT
	while size > 18 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > rect.size.x - 10:
		size -= 1
	var baseline := rect.get_center().y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
	canvas.draw_string(font, Vector2(rect.position.x, baseline), title, HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x, size, tint, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_LTR)


## Distinct borders and raised cards keep selection visible without relying on colour.
func paint(canvas: CanvasItem, box: Rect2, slot: int, move: String, selected: bool, current: bool, blocked: bool) -> void:
	var ink := Color("0b1724")
	var tone := RUST if blocked else (MINT if current else (GOLD if selected else MUTED))
	if selected or current:
		box.position.y -= 10.0
	plate(canvas, box, Color("48251e") if blocked else (Color("342719") if selected else ink),
		tone if selected or current or blocked else Color("46576b"), 22, 5 if current or selected else 2)
	var centre := box.get_center()
	var dot := Vector2(centre.x, box.position.y + 26)
	canvas.draw_circle(dot, 21, tone, true, -1, true)
	words(canvas, Rect2(dot - Vector2(24, 20), Vector2(48, 40)), str(slot), 32, ink)
	var icon: Texture2D = _icons[move]
	var extent := icon.get_size()
	extent *= minf((box.size.x - 26) / extent.x, 80.0 / extent.y)
	var icon_box := Rect2(centre - extent * 0.5, extent)
	if move == "right":
		icon_box.size.x *= -1
	canvas.draw_texture_rect(icon, icon_box, false)
	words(canvas, Rect2(box.position + Vector2(0, box.size.y - 50), Vector2(box.size.x, 42)),
		move.capitalize(), 36, tone if blocked or current or selected else Ui.CREAM)
