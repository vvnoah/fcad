extends Control

const GAME_FONT := preload("res://fonts/LiberationMono-Regular.ttf")
# The house, from docs/floorplan.jpg. # wall  - window  | closed door  = open door
# : outside court (enclosed: only way in or out is the entry door)  D bureau  T table  h chair  ~ carpet  B bed
# o person  ! cigarette butt.  Entry → hallway (east) → bedroom (south-east).
# The kitchen (left) is dark: its lights and switch live in world/rooms/kitchen.tscn.
const MAP_ROWS := [
	"            ##################",
	"            #:!::::::::::::::#",
	"            #:::::o::::::::::#",
	"            #:::::::::::::!::#",
	"#############-------#|########",
	"#......DDDD.........|..|.....#",
	"#|####........~~~~..########|#",
	"#....#..TT...~~~~~~.#........#",
	"#....#.hTTh.~~hTTh~~#........#",
	"#....#..TT..~~~~~~~~#.....BB.#",
	"#....|.......o~~~~~.#.....BB.#",
	"#....#........~~~~..#.....BB.#",
	"######--------------##########",
]
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const MOVE_SPEED := 5.0
const SOLID := ["#", "|", "-", " ", "D", "T", "h", "o", "B"]   # you can't walk into these
# The day: game time in minutes since midnight. 3 game minutes per real second, so a
# day from 08:00 to 23:00 takes about 5 minutes. Butts keep landing in the court.
const DAY_START := 8 * 60
const BEDTIME := 20 * 60          # from now on the bed ends the day; before, it's a nap
const FALL_ASLEEP := 23 * 60      # stay up this late and you fall asleep where you stand
const MINUTES_PER_SECOND := 3.0
const NAP_MINUTES := 120
const BUTT_EVERY := 45            # minutes between new butts in the court
const MAX_BUTTS := 8              # the court never gets messier than this
const ROOM_SCENE := preload("res://world/rooms/kitchen.tscn")
const OBJECTS := ["o", "!"]   # stand on a floor; ground_at() finds which floor
# What E says about things that only need looking at.
const LOOK := {
	"#": "Solid wall.",
	"-": "A window. Outside, the light is changing.",
	"D": "Your bureau. Papers waiting for a better day.",
	"T": "A table. Room for more than one.",
	"~": "The carpet in the living area. Soft underfoot.",
	":": "The outside court. Tiles, a drain, a bit of sky.",
	".": "Nothing here needs your attention right now.",
}

var world: Array = []
var room: Room             # lights + switches; see world/rooms/kitchen.tscn
var player := Vector2(21.5, 5.5)   # in the entry, just in from the court
var facing := 1            # index into DIRECTIONS: 0 up, 1 right, 2 down, 3 left
var energy := 5
var litter := 0
var conversations := 0
var held := Vector2.ZERO   # direction held on the on-screen D-pad
var day := 1
var minutes := float(DAY_START)
var next_butt := DAY_START + BUTT_EVERY
var day_over := false      # true while the end-of-day card is shown
var rng := RandomNumberGenerator.new()
var day_card: Control      # the end-of-day summary, over the map
var day_card_label: Label
var message := "Home. The little things still need doing."
var touch := false
var map_view: MapView      # draws the map in solid colours; see world/map_view.gd
var view_3d := true        # 3D house with a minimap; M or the 2D/3D button switches to the flat map
var house: House3D         # the same map in 3D; see world/house_3d.gd
var minimap: MapView       # small 2D map in the corner while in 3D
var spacer: Control        # in 3D, pushes the message to the bottom of the screen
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
	touch = touch or DisplayServer.is_touchscreen_available()   # tests can switch it on
	_build_ui()
	if touch:
		_build_touch_controls()
	move_child(rotate_hint, -1)   # "turn your phone" covers everything, the card too
	get_viewport().size_changed.connect(_on_viewport_resized)
	rng.randomize()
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

	map_view = MapView.new()
	map_view.main = self
	map_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_view.mouse_filter = Control.MOUSE_FILTER_STOP
	map_view.gui_input.connect(_on_map_gui_input)
	column.add_child(map_view)
	spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	message_label = _label("", 15, Color("#e8c98c"))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(message_label)

	# The end-of-day card: hidden until you go to bed (or fall asleep).
	day_card = PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#141a17e6")
	card_style.border_color = Color("#d9b879")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(10)
	card_style.set_content_margin_all(20)
	day_card.add_theme_stylebox_override("panel", card_style)
	day_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	day_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	day_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	day_card.mouse_filter = Control.MOUSE_FILTER_STOP
	day_card.gui_input.connect(_on_day_card_input)
	day_card.visible = false
	add_child(day_card)
	day_card_label = _label("", 16, Color("#e8e2d0"))
	day_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_card.add_child(day_card_label)

	if not touch:
		var help := _label("Move: ZQSD / arrows   Look: HJKL or click   E: interact   M: 2D/3D   Esc: quit", 13, Color("#91a18e"))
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

	# The 3D house, behind everything else. Made last because it borrows map_view's colours.
	house = House3D.new()
	house.main = self
	add_child(house)
	move_child(house, 0)
	# The minimap: the same 2D map, small, top-right. Tap it for the full 2D map.
	minimap = MapView.new()
	minimap.main = self
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed: set_view_3d(false))
	add_child(minimap)
	move_child(minimap, margin.get_index() + 1)   # above the 3D view and the text, below the day card

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 5)                   # dark edge: readable over 3D
	label.add_theme_color_override("font_outline_color", Color("#141a17"))
	return label

func _on_viewport_resized() -> void:
	_fit(get_viewport_rect().size)

## Switch between the 3D house (with minimap) and the full flat 2D map.
func set_view_3d(on: bool) -> void:
	view_3d = on
	if touch_buttons.has("view"):
		touch_buttons["view"].get_child(0).get_child(0).text = "2D" if on else "3D"   # shows where it takes you
	_on_viewport_resized()
	_render()

# Make the squares as big as the screen allows: leave room for the title and message
# above and below, and on touch screens for the D-pad and E button left and right.
func _fit(view: Vector2) -> void:
	var cols: int = MAP_ROWS[0].length()
	var free := Vector2(view.x - (500.0 if touch else 24.0), view.y - 150.0)
	map_view.tile = floorf(clampf(minf(free.x / cols, free.y / MAP_ROWS.size()), 8.0, 48.0))
	map_view.custom_minimum_size = map_view.tile * Vector2(cols, MAP_ROWS.size())
	message_label.custom_minimum_size.x = maxf(map_view.custom_minimum_size.x, 320.0)
	map_view.queue_redraw()
	# 3D: the house fills the screen and the map shrinks to the top-right corner.
	map_view.visible = not view_3d
	spacer.visible = view_3d
	house.visible = view_3d
	minimap.visible = view_3d
	minimap.tile = floorf(clampf(minf(view.x * 0.3 / cols, view.y * 0.28 / MAP_ROWS.size()), 4.0, 12.0))
	minimap.size = minimap.tile * Vector2(cols, MAP_ROWS.size())
	minimap.position = Vector2(view.x - minimap.size.x - 12, 40)
	minimap.queue_redraw()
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
	var view := _touch_button("2D" if view_3d else "3D", 56.0)
	view.pressed.connect(func(): set_view_3d(not view_3d))
	touch_buttons["view"] = view

func _place_touch_controls(view: Vector2) -> void:
	var pad := Vector2(120, view.y - 110)   # centre of the D-pad
	var step := 68.0
	touch_buttons["up"].position = pad + Vector2(0, -step)
	touch_buttons["down"].position = pad + Vector2(0, step)
	touch_buttons["left"].position = pad + Vector2(-step, 0)
	touch_buttons["right"].position = pad + Vector2(step, 0)
	touch_buttons["act"].position = Vector2(view.x - 110, view.y - 110)
	touch_buttons["view"].position = Vector2(52, 92)   # top-left, under the title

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
		KEY_M: set_view_3d(not view_3d)
		KEY_ESCAPE: get_tree().quit()

func _process(delta: float) -> void:
	if day_over:
		return   # the end-of-day card is up: the world waits for you
	_pass_time(delta * MINUTES_PER_SECOND)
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
	_redraw_maps()

# The floor under a person or a butt: the tile to its left (court, carpet or floor).
func ground_at(cell: Vector2i) -> String:
	var c: String = world[cell.y][cell.x]
	if c in OBJECTS and cell.x > 0:
		return ground_at(cell - Vector2i(1, 0))
	return c

func _can_occupy(spot: Vector2) -> bool:
	var cell := Vector2i(floori(spot.x), floori(spot.y))
	if cell.x < 0 or cell.y < 0 or cell.y >= world.size() or cell.x >= world[0].size():
		return false
	var tile_char: String = world[cell.y][cell.x]
	return not tile_char in SOLID

func _on_map_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var offset: Vector2 = event.position - player * map_view.tile
		if absf(offset.x) > absf(offset.y):
			facing = 1 if offset.x > 0 else 3
		else:
			facing = 2 if offset.y > 0 else 0

func _interact() -> void:
	if day_over:
		_start_day()
		return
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
			world[target.y][target.x] = ground_at(target - Vector2i(1, 0))   # court stays court
			litter += 1
			message = "You pocket a cigarette butt. One small patch of pavement feels cared for."
		"o":
			if energy <= 0:
				message = "You're too drained to talk. Go to bed, or sit for a moment."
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
			energy = mini(energy + 1, 5)
			message = "You sit down for a moment. A little more room for the world. (+1 energy)"
		"B":
			if minutes >= BEDTIME:
				_end_day("You go to bed.")
				return
			energy = 5
			_pass_time(NAP_MINUTES)
			message = "You nap, and wake with a little more room for the world. Energy restored."
		_:
			message = LOOK.get(tile_char, "")
	_render()

# ---------------------------------------------------------------- the day
# Move the clock on. New butts land in the court every BUTT_EVERY minutes; at
# FALL_ASLEEP the day ends wherever you are. The status line updates once a game minute.
func _pass_time(amount: float) -> void:
	var shown := int(minutes)
	minutes += amount
	while minutes >= next_butt:
		_drop_butt()
		next_butt += BUTT_EVERY
	if minutes >= FALL_ASLEEP:
		_end_day("You nod off where you stand.")
	elif shown < BEDTIME and minutes >= BEDTIME:
		message = "It's getting dark out. Bed whenever you're ready."
		_render()
	elif int(minutes) != shown:
		_render()

# Someone flicks a butt over the wall: it lands on a random bare court tile.
func _drop_butt() -> void:
	var free: Array[Vector2i] = []
	var butts := 0
	for y in world.size():
		for x in world[y].size():
			if world[y][x] == "!": butts += 1
			if world[y][x] == ":" and Vector2i(x, y) != Vector2i(player.floor()):
				free.append(Vector2i(x, y))
	if butts >= MAX_BUTTS or free.is_empty():
		return
	var cell: Vector2i = free[rng.randi_range(0, free.size() - 1)]
	world[cell.y][cell.x] = "!"

func butts_in_court() -> int:
	var n := 0
	for row in world:
		n += row.count("!")
	return n

func _end_day(how: String) -> void:
	day_over = true
	held = Vector2.ZERO
	var left := butts_in_court()
	var verdict := "The court is clean. Maybe nobody notices. That's fine too." if left == 0 \
		else "%d butt%s still in the court. Tomorrow is another day." % [left, "" if left == 1 else "s"]
	day_card_label.text = "%s\n\nDay %d is done.\n\nButts picked up: %d\nChats: %d\n\n%s\n\n[ E ] or tap: a new morning" % [how, day, litter, conversations, verdict]
	day_card.visible = true
	_render()

func _on_day_card_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_start_day()

func _start_day() -> void:
	day += 1
	minutes = DAY_START
	next_butt = DAY_START + BUTT_EVERY
	energy = 5
	litter = 0
	conversations = 0
	day_over = false
	day_card.visible = false
	message = "Day %d. Morning light through the windows." % day
	_render()

func clock_text() -> String:
	var m := int(minutes)
	return "%02d:%02d" % [m / 60 % 24, m % 60]

func _redraw_maps() -> void:
	map_view.queue_redraw()
	minimap.queue_redraw()

func _render() -> void:
	_redraw_maps()
	status_label.text = "Day %d %s   Energy %s   Butts %d   Chats %d" % [day, clock_text(), "●".repeat(energy) + "○".repeat(5 - energy), litter, conversations]
	message_label.text = message
