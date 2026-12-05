extends Control

const GAME_FONT := preload("res://fonts/LiberationMono-Regular.ttf")
# The house, from docs/floorplan.jpg. # wall  - window  | closed door  = open door
# : outside court (enclosed: only way in or out is the entry door)  D bureau  T table  h chair  ~ carpet  o person  ! cigarette butt
# The kitchen (left) is dark: its lights and switch live in world/rooms/kitchen.tscn.
const MAP_ROWS := [
	"            ##################",
	"            #:!::::::::::::::#",
	"            #:::::o::::::::::#",
	"            #:::::::::::::!::#",
	"#############-------#|########",
	"#......DDDD.........|..#      ",
	"#|####........~~~~..####      ",
	"#....#..TT...~~~~~~.#         ",
	"#....#.hTTh.~~hTTh~~#         ",
	"#....#..TT..~~~~~~~~#         ",
	"#....|.......o~~~~~.#         ",
	"#....#........~~~~..#         ",
	"######--------------#         ",
]
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const MAP_FONT_SIZE := 22
const MOVE_SPEED := 5.0
const SOLID := ["#", "|", "-", " ", "D", "T", "h", "o"]   # you can't walk into these
const ROOM_SCENE := preload("res://world/rooms/kitchen.tscn")

var world: Array = []
var room: Room             # lights + switches; see world/rooms/kitchen.tscn
var tile := Vector2.ZERO   # size of one map character, measured from the font in _ready()
var player := Vector2(21.5, 5.5)   # in the entry, just in from the court
var facing := 1            # index into DIRECTIONS: 0 up, 1 right, 2 down, 3 left
var energy := 5
var litter := 0
var conversations := 0
var held := Vector2.ZERO   # direction held on the on-screen D-pad
var message := "Home. The little things still need doing."
var touch := false
var map_label: Label
var map_view: Control
var player_marker: Label
var facing_marker: Label
var status_label: Label
var message_label: Label
var rotate_hint: Control
var touch_buttons := {}    # name -> TouchScreenButton

func _ready() -> void:
	for row in MAP_ROWS:
		var cells: Array[String] = []
		for x in range(row.length()):
			cells.append(row.substr(x, 1))
		world.append(cells)
	room = ROOM_SCENE.instantiate()
	add_child(room)
	# Measure one character instead of hardcoding it, so @ lines up with the map exactly.
	tile = Vector2(GAME_FONT.get_char_size("#".unicode_at(0), MAP_FONT_SIZE).x, GAME_FONT.get_height(MAP_FONT_SIZE))
	touch = touch or DisplayServer.is_touchscreen_available()   # tests can switch it on
	_build_ui()
	if touch:
		_build_touch_controls()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_render()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held = Vector2.ZERO   # a finger lifted while the tab was hidden must not keep walking

# ---------------------------------------------------------------- layout
#  ┌ title ─────────────── status ┐
#  │          ┌──────┐            │
#  │          │ map  │            │     landscape: map in the middle,
#  │  ▲       └──────┘            │     D-pad bottom-left, E bottom-right
#  │ ◄ ►       message        (E) │     (touch only, floating on top)
#  │  ▼                           │
#  └──────────────────────────────┘
func _build_ui() -> void:
	# One theme font for everything. Per-node font overrides don't reach child nodes, and
	# on the web there are no system fonts to fall back on, so symbols like ▲ ● need this.
	theme = Theme.new()
	theme.default_font = GAME_FONT

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label("PEUKENNEUKER", 16, Color("#d9b879"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	status_label = _label("", 14, Color("#d9e2d0"))
	top.add_child(status_label)

	map_view = Control.new()
	map_view.custom_minimum_size = tile * Vector2(MAP_ROWS[0].length(), MAP_ROWS.size())
	map_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_view.mouse_filter = Control.MOUSE_FILTER_STOP
	map_view.gui_input.connect(_on_map_gui_input)
	column.add_child(map_view)
	map_label = _label("", MAP_FONT_SIZE, Color("#d9e2d0"))
	map_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.add_child(map_label)
	player_marker = _marker("@")
	facing_marker = _marker("^")
	facing_marker.add_theme_color_override("font_color", Color("#7fc4d9"))

	message_label = _label("", 15, Color("#e8c98c"))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.custom_minimum_size.x = map_view.custom_minimum_size.x
	message_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(message_label)

	if not touch:
		var help := _label("Move: ZQSD / arrows   Look: HJKL or click   E: interact   Esc: quit", 13, Color("#91a18e"))
		help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(help)

	# Shown on phones held upright: the layout is made for landscape.
	rotate_hint = ColorRect.new()
	(rotate_hint as ColorRect).color = Color("#141a17")
	rotate_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rotate_hint.visible = false
	add_child(rotate_hint)
	var hint := _label("Turn your phone sideways", 28, Color("#d9b879"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotate_hint.add_child(hint)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

# A one-character label exactly one tile big, centred, so it can rotate around its middle.
func _marker(glyph: String) -> Label:
	var label := _label(glyph, MAP_FONT_SIZE, Color("#e8c98c"))
	label.size = tile
	label.pivot_offset = tile / 2
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_view.add_child(label)
	return label

func _on_viewport_resized() -> void:
	var view := get_viewport_rect().size
	rotate_hint.visible = touch and view.x < view.y
	if touch:
		_place_touch_controls(view)

# ---------------------------------------------------------------- touch controls
# TouchScreenButton (not Button) because it is multi-touch: walk with one thumb
# and press E with the other, like mobile game controls.
func _build_touch_controls() -> void:
	var dirs := {"up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT, "down": Vector2.DOWN}
	var glyphs := {"up": "▲", "left": "◄", "right": "►", "down": "▼"}
	for key in dirs:
		var dir: Vector2 = dirs[key]
		var button := _touch_button(glyphs[key], 64.0)
		button.passby_press = true   # slide your thumb from one arrow to the next
		button.pressed.connect(func(): held += dir)
		button.released.connect(func(): held -= dir)
		touch_buttons[key] = button
	var act := _touch_button("E", 96.0)
	act.pressed.connect(_interact)
	touch_buttons["act"] = act

func _place_touch_controls(view: Vector2) -> void:
	var pad := Vector2(120, view.y - 110)   # centre of the D-pad
	var step := 68.0
	touch_buttons["up"].position = pad + Vector2(0, -step)
	touch_buttons["down"].position = pad + Vector2(0, step)
	touch_buttons["left"].position = pad + Vector2(-step, 0)
	touch_buttons["right"].position = pad + Vector2(step, 0)
	touch_buttons["act"].position = Vector2(view.x - 110, view.y - 110)

# A round-cornered, see-through square with a glyph. The node's position is its centre.
func _touch_button(glyph: String, side: float) -> TouchScreenButton:
	var button := TouchScreenButton.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(side, side)
	button.shape = shape
	var face := Panel.new()
	face.theme = theme   # TouchScreenButton is a Node2D, which stops the theme (font) from reaching its children
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.85, 0.89, 0.82, 0.18)
	style.border_color = Color(0.85, 0.89, 0.82, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	face.add_theme_stylebox_override("panel", style)
	face.position = -Vector2(side, side) / 2
	face.size = Vector2(side, side)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	var label := _label(glyph, int(side * 0.4), Color("#e8e2d0"))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_child(label)
	button.pressed.connect(func(): face.modulate = Color(1.6, 1.6, 1.6))
	button.released.connect(func(): face.modulate = Color.WHITE)
	add_child(button)
	return button

# ---------------------------------------------------------------- input + movement
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_H: facing = 3
		KEY_J: facing = 2
		KEY_K: facing = 0
		KEY_L: facing = 1
		KEY_E: _interact()
		KEY_ESCAPE: get_tree().quit()

func _process(delta: float) -> void:
	var motion := Vector2.ZERO
	if Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_UP): motion.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): motion.y += 1.0
	if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT): motion.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): motion.x += 1.0
	motion += held                      # on-screen D-pad
	if motion.length_squared() > 0.0:
		motion = motion.normalized()
		# Face the way you walk (strongest axis wins), so E hits what's ahead.
		if absf(motion.x) > absf(motion.y):
			facing = 1 if motion.x > 0 else 3
		else:
			facing = 0 if motion.y < 0 else 2
		var next_position := player + motion * MOVE_SPEED * delta
		if _can_occupy(next_position):
			player = next_position
		elif _can_occupy(Vector2(next_position.x, player.y)):
			player.x = next_position.x
		elif _can_occupy(Vector2(player.x, next_position.y)):
			player.y = next_position.y
	_place_markers()

# @ sits on the player; ^ circles around it, pointing where you face.
func _place_markers() -> void:
	var centre := player * tile
	player_marker.position = centre - tile / 2
	var dir := Vector2(DIRECTIONS[facing])
	facing_marker.position = centre + dir * Vector2(tile.x * 0.9, tile.y * 0.6) - tile / 2
	facing_marker.rotation = facing * PI / 2   # 0 up, 90° right, 180° down, 270° left

func _can_occupy(spot: Vector2) -> bool:
	var cell := Vector2i(floori(spot.x), floori(spot.y))
	if cell.x < 0 or cell.y < 0 or cell.y >= world.size() or cell.x >= world[0].size():
		return false
	var tile_char: String = world[cell.y][cell.x]
	return not tile_char in SOLID

func _on_map_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var offset: Vector2 = event.position - player * tile
		if absf(offset.x) > absf(offset.y):
			facing = 1 if offset.x > 0 else 3
		else:
			facing = 2 if offset.y > 0 else 0

func _interact() -> void:
	var target: Vector2i = Vector2i(floori(player.x), floori(player.y)) + DIRECTIONS[facing]
	if target.x < 0 or target.y < 0 or target.y >= world.size() or target.x >= world[0].size():
		return
	var thing := room.thing_at(target)   # a switch or lamp handles E itself
	if thing:
		message = thing.interact()
		_render()
		return
	var tile_char: String = world[target.y][target.x]
	match tile_char:
		"!":
			world[target.y][target.x] = "."
			litter += 1
			message = "You pocket a cigarette butt. One small patch of pavement feels cared for."
		"o":
			if energy <= 0:
				message = "You're too drained to talk. Find a chair and sit for a while."
			else:
				energy -= 1
				conversations += 1
				message = "You stop for a chat. They tell you about the rain coming in. (−1 energy)"
		"|":
			world[target.y][target.x] = "="
			message = "The old door swings open."
		"=":
			world[target.y][target.x] = "|"
			message = "You close the door behind you."
		"h":
			energy = 5
			message = "You sit down for a while. A little more room for the world again. Energy restored."
		"#":
			message = "Solid wall."
		"-":
			message = "A window. Outside, the light is changing."
		"D":
			message = "Your bureau. Papers waiting for a better day."
		"T":
			message = "A table. Room for more than one."
		"~":
			message = "The carpet in the living area. Soft underfoot."
		":":
			message = "The outside court. Tiles, a drain, a bit of sky."
		".":
			message = "Nothing here needs your attention right now."
	_render()

func _render() -> void:
	# Things (lamps, switches) are drawn over the map; unlit cells are drawn blank.
	var rows: Array[String] = []
	for y in world.size():
		var row := ""
		for x in world[y].size():
			var cell := Vector2i(x, y)
			var thing := room.thing_at(cell)
			if thing:
				row += thing.glyph()
			elif room.is_lit(cell):
				row += world[y][x]
			else:
				row += " "
		rows.append(row)
	map_label.text = "\n".join(rows)
	_place_markers()
	status_label.text = "Energy %s   Butts %d   Chats %d" % ["●".repeat(energy) + "○".repeat(5 - energy), litter, conversations]
	message_label.text = message
