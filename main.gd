extends Control

const GAME_FONT := preload("res://fonts/LiberationMono-Regular.ttf")
const MAP_ROWS := [
	"##############################",
	"#..............#.............#",
	"#..Z...........|.............#",
	"#..............|.............#",
	"#......!.......|......o......#",
	"#..............|.............#",
	"#..o...........=.............#",
	"#..............|.............#",
	"#..............|.......!.....#",
	"#..............|.............#",
	"#..............#.............#",
	"#............................#",
	"##############################",
]
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const TILE_SIZE := Vector2(14.5, 29.0)
const MOVE_SPEED := 5.0

var world: Array = []
var player := Vector2(3.5, 6.5)
var facing := 1
var energy := 5
var litter := 3
var conversations := 0
var message := "A quiet street. The little things still need doing."
var map_label: Label
var map_view: Control
var player_marker: Label
var status_label: Label
var message_label: Label

func _ready() -> void:
	for row in MAP_ROWS:
		var cells: Array[String] = []
		for x in range(row.length()):
			cells.append(row.substr(x, 1))
		world.append(cells)
	_build_ui()
	_render()
	set_process(true)

func _build_ui() -> void:
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 12)
	outer.add_theme_font_override("font", GAME_FONT)
	outer.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(outer)
	outer.add_theme_constant_override("margin_left", 24)
	outer.add_theme_constant_override("margin_top", 24)
	outer.add_theme_constant_override("margin_right", 24)
	outer.add_theme_constant_override("margin_bottom", 24)

	var title := Label.new()
	title.text = "PEUKENNEUKER  /  LITTLE ACTS"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#d9b879"))
	outer.add_child(title)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color("#d9e2d0"))
	outer.add_child(status_label)

	map_view = Control.new()
	map_view.custom_minimum_size = Vector2(MAP_ROWS[0].length() * TILE_SIZE.x, MAP_ROWS.size() * TILE_SIZE.y)
	map_view.mouse_filter = Control.MOUSE_FILTER_STOP
	map_view.gui_input.connect(_on_map_gui_input)
	outer.add_child(map_view)
	map_label = Label.new()
	map_label.text = "\n".join(MAP_ROWS)
	map_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_label.add_theme_font_size_override("font_size", 24)
	map_label.add_theme_color_override("font_color", Color("#d9e2d0"))
	map_label.add_theme_font_override("font", GAME_FONT)
	map_label.add_theme_constant_override("line_spacing", 1)
	map_view.add_child(map_label)
	player_marker = Label.new()
	player_marker.text = "@"
	player_marker.add_theme_font_size_override("font_size", 24)
	player_marker.add_theme_color_override("font_color", Color("#e8c98c"))
	player_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_view.add_child(player_marker)

	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 17)
	message_label.add_theme_color_override("font_color", Color("#e8c98c"))
	outer.add_child(message_label)

	var help := Label.new()
	help.text = "Move: ZQSD / arrows     Look: HJKL or click     E: interact in front     Esc: quit"
	help.add_theme_font_size_override("font_size", 14)
	help.add_theme_color_override("font_color", Color("#91a18e"))
	outer.add_child(help)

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
	if motion.length_squared() > 0.0:
		motion = motion.normalized()
		var next_position := player + motion * MOVE_SPEED * delta
		if _can_occupy(next_position):
			player = next_position
		elif _can_occupy(Vector2(next_position.x, player.y)):
			player.x = next_position.x
		elif _can_occupy(Vector2(player.x, next_position.y)):
			player.y = next_position.y
		_render()
	player_marker.position = player * TILE_SIZE - Vector2(TILE_SIZE.x * 0.5, TILE_SIZE.y * 0.5)

func _can_occupy(position: Vector2) -> bool:
	var cell := Vector2i(floori(position.x), floori(position.y))
	if cell.x < 0 or cell.y < 0 or cell.y >= world.size() or cell.x >= world[0].size():
		return false
	var tile: String = world[cell.y][cell.x]
	return tile != "#" and tile != "|"

func _on_map_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var offset: Vector2 = event.position - player * TILE_SIZE
		if absf(offset.x) > absf(offset.y):
			facing = 1 if offset.x > 0 else 3
		else:
			facing = 2 if offset.y > 0 else 0
		_render()

func _interact() -> void:
	var target: Vector2i = Vector2i(floori(player.x), floori(player.y)) + DIRECTIONS[facing]
	if target.x < 0 or target.y < 0 or target.y >= world.size() or target.x >= world[0].size():
		return
	var tile: String = world[target.y][target.x]
	match tile:
		"!":
			world[target.y][target.x] = "."
			litter += 1
			message = "You pocket a cigarette butt. One small patch of pavement feels cared for."
		"o":
			if energy <= 0:
				message = "You're too drained to talk. Find somewhere quiet and sleep."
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
		"Z":
			energy = 5
			message = "You sleep, and wake with a little more room for the world. Energy restored."
		"_":
			message = "Just an empty spot."
		"#":
			message = "Solid wall."
		".":
			message = "Nothing here needs your attention right now."
	_render()

func _render() -> void:
	var rows: Array[String] = []
	for y in range(world.size()):
		var line := ""
		for x in range(world[y].size()):
			line += str(world[y][x])
		rows.append(line)
	map_label.text = "\n".join(rows)
	if is_instance_valid(player_marker):
		player_marker.position = player * TILE_SIZE - Vector2(TILE_SIZE.x * 0.5, TILE_SIZE.y * 0.5)
	status_label.text = "Energy  %s   |   Cigarette butts picked up  %d   |   Chats  %d" % ["●".repeat(energy) + "○".repeat(5 - energy), litter, conversations]
	message_label.text = message
