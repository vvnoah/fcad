# console.gd — a command line for testing, like Minecraft's chat.
#
#   Laptop:  press / or T, type "time set day", Enter.  Esc closes it.
#   Phone:   the TIME button top-right jumps to the next part of the day.
# Commands go to daynight.gd (time ...). Add more later by adding words there or here.
extends CanvasLayer

var daynight: Node          # set by main.gd
var player: Node            # paused while you type, so W A S D don't walk
var line := LineEdit.new()
var answer := Label.new()
const UI = preload("res://ui.gd")
# Top-right, one row of round icons (right to left): ☀ peaceful mode · clock: next part of the day · ⚙ keys (keys.gd)
var sun_button := UI.IconButton.new("sun", UI.SMALL_RADIUS)   # glows while peaceful
var button := UI.IconButton.new("clock", UI.SMALL_RADIUS)
var answer_left := 0.0      # seconds until the answer fades


func _ready() -> void:
	line.placeholder_text = "time set day"
	line.visible = false
	line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	line.offset_left = 12; line.offset_right = -250; line.offset_top = 12; line.offset_bottom = 52
	line.text_submitted.connect(_run)
	add_child(line)

	answer.position = Vector2(14, 58)
	answer.add_theme_color_override("font_color", Color(0.99, 0.85, 0.14))   # logo yellow
	add_child(answer)

	sun_button.place_from_top_right(Vector2(-48, 48))
	sun_button.tooltip_text = "peaceful mode"
	sun_button.lit = UI.peaceful
	sun_button.down.connect(func(): get_parent().toggle_peace())
	add_child(sun_button)

	button.place_from_top_right(Vector2(-124, 48))
	button.tooltip_text = "time of day"
	button.down.connect(func(): _say(daynight.next_part()))
	add_child(button)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or line.visible:
		return
	if event.physical_keycode == KEY_SLASH or event.physical_keycode == KEY_T:
		_open()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if line.visible and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()


func _open() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # free the mouse to type
	player.set_physics_process(false)
	line.visible = true
	line.text = ""
	line.call_deferred("grab_focus")              # after this key, or the "t" lands in the box


func _close() -> void:
	line.visible = false
	line.release_focus()
	player.set_physics_process(true)
	# a click on the game captures the mouse again (player.gd)


func _run(text: String) -> void:
	if text.strip_edges().trim_prefix("/").to_lower() == "peace":
		_close()
		get_parent().toggle_peace()
		return
	_say(daynight.command(text))
	_close()


func _say(text: String) -> void:
	answer.text = text
	answer_left = 3.0


func _process(delta: float) -> void:
	answer_left -= delta
	answer.visible = answer_left > 0.0
