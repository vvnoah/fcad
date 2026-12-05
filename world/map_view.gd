class_name MapView
extends Control
## Draws the map as solid colour squares, then the things on top (lamps, switches draw
## themselves), then you. It only draws: the game state lives in main.gd, which calls
## queue_redraw() whenever something changes.
##
## The map is still written as text in main.gd (one character per tile). The characters
## are the data; COLORS below decides how each one looks.

const COLORS := {
	"#": Color("#3b403b"),   # wall
	"-": Color("#7fb3c8"),   # window
	"|": Color("#8a5a32"),   # closed door
	"=": Color("#3a2a1c"),   # open door: a dark gap
	":": Color("#7d8a74"),   # outside court tiles
	".": Color("#c9b99a"),   # floor
	"~": Color("#9c4f46"),   # carpet
	"D": Color("#5e4129"),   # bureau
	"T": Color("#7a5532"),   # table
	"h": Color("#b08552"),   # chair
	"B": Color("#d8d3c4"),   # bed
}
const DARK := Color("#161b18")     # a floor tile no light reaches
const PERSON := Color("#4f7a5a")
const BUTT := Color("#e07a3c")
const YOU := Color("#e8c98c")
const FACING := Color("#7fc4d9")

var main: Node        # the game (main.gd): world, room, player, facing
var tile := 16.0      # side of one square, in pixels; main.gd sets it to fit the screen

# The colour a tile is drawn with. Public so tests can check what you'd see.
func color_at(cell: Vector2i) -> Color:
	if not main.room.is_lit(cell):
		return DARK
	return COLORS.get(main.ground_at(cell), COLORS["."])

func _draw() -> void:
	var size_v := Vector2(tile, tile)
	for y in main.world.size():
		for x in main.world[y].size():
			var c: String = main.world[y][x]
			if c == " ":
				continue   # outside the house and the court: nothing to draw
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(x, y) * tile, size_v)
			draw_rect(rect, color_at(cell))
			if not main.room.is_lit(cell):
				continue   # you can't see people or butts in the dark
			match c:
				"o": draw_circle(rect.get_center(), tile * 0.38, PERSON)
				"!": draw_rect(Rect2(rect.get_center() - Vector2(tile * 0.3, tile * 0.08), Vector2(tile * 0.6, tile * 0.16)), BUTT)
	for thing in main.room.get_children():   # lamps, switches: each knows how it looks
		thing.draw_on(self, Rect2(Vector2(thing.cell) * tile, size_v))
	# You: a dot that stays put, and a pointer that circles it to show where you face.
	draw_circle(main.player * tile, tile * 0.36, YOU)
	var dir := Vector2(main.DIRECTIONS[main.facing])
	var tip := facing_tip()
	var side := dir.orthogonal() * tile * 0.32
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * tile * 0.4 + side, tip - dir * tile * 0.4 - side]), FACING)

# Where the pointer's tip is: just outside your dot, in the direction you face.
func facing_tip() -> Vector2:
	return main.player * tile + Vector2(main.DIRECTIONS[main.facing]) * tile * 0.95
