# ui.gd — how everything on screen looks: one style, icons instead of words.
#
# Every button and meter in the game is made here, so they all match:
#   UI.use_style(peaceful)          once at the start: colours for peace (warm) or horror (cold), and Godot's
#                                   default look (labels, the keys menu, the console line) restyled to match
#   UI.IconButton.new("crank")      a round button with an icon drawn in code; works with several fingers at once
#   UI.Meter.new("light", colour)   a thin bar with an icon in front of it
#   UI.arc_slot(i, n)               where button i of n sits: in an arc around the jump button, bottom-right,
#                                   where the right thumb already is, so the middle of the screen stays free
#   UI.draw_icon(...)               the icons themselves, made of circles and lines (like the sounds: no files)
extends RefCounted

const UI = preload("res://ui.gd")   # the file itself: lets the button and meter classes below use the colours

static var peaceful := false

# --- colours: peace is warm and sunny, horror is the bunker (concrete, lamp amber, alarm red) ---------------
static func ink() -> Color:          # icons and text
	return Color(1.0, 0.95, 0.85) if peaceful else Color(0.84, 0.86, 0.8)

static func accent() -> Color:       # something that is on or held
	return Color(0.99, 0.85, 0.14) if peaceful else Color(1.0, 0.68, 0.25)

static func back() -> Color:         # behind buttons and meters: dark glass, so it reads on sky and on concrete
	return Color(0.12, 0.09, 0.05, 0.42) if peaceful else Color(0.04, 0.05, 0.04, 0.5)


## Once, before anything is drawn: restyle Godot's own default theme, so every Label, Button and text line
## in the game (also the keys menu and the console) gets the same look without setting it one by one.
static func use_style(is_peaceful: bool) -> void:
	peaceful = is_peaceful
	var theme := ThemeDB.get_default_theme()
	theme.set_color("font_color", "Label", ink())
	theme.set_color("font_outline_color", "Label", Color(0.3, 0.2, 0.1, 0.9) if peaceful else Color(0, 0, 0, 0.6))   # peace: readable on white walls
	theme.set_constant("outline_size", "Label", 5)          # readable on bright sky and dark walls alike
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = back() if state != "pressed" else accent().darkened(0.5)
		box.set_corner_radius_all(14)
		box.set_content_margin_all(10)
		box.border_color = Color(ink(), 0.5 if state == "hover" else 0.22)
		box.set_border_width_all(0 if state == "focus" else 1)
		if state == "focus":
			box.draw_center = false
		theme.set_stylebox(state, "Button", box)
		if state in ["normal", "focus"]:
			theme.set_stylebox(state, "LineEdit", box)
	for name in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(name, "Button", ink())
	theme.set_color("font_pressed_color", "Button", accent())
	theme.set_color("font_color", "LineEdit", ink())


## Button i of n: its centre, measured from the bottom-right corner of the screen.
## The jump button sits at (-120, -120); the others fan out from left (180°) to straight up (270°).
## Sizes are in game units: the screen is always 648 units high, and a phone held sideways is ~390 points high,
## so 1 point = 1.66 units. A thumb needs 44 points = 73 units across.
const BUTTON_RADIUS := 38.0   # 76 units = 46 points across
const SMALL_RADIUS := 32.0    # the top-right row (sun, clock, gear): used less, 38 points

static func arc_slot(i: int, n: int) -> Vector2:
	var radius := 165.0 if n <= 4 else 205.0          # far enough apart that buttons never touch
	var angle := deg_to_rad(180.0 + 90.0 * i / max(1, n - 1))
	return Vector2(-120, -120) + Vector2(cos(angle), sin(angle)) * radius


# --- a round button with an icon --------------------------------------------------------------------------
class IconButton extends Control:
	signal down          # finger or mouse pressed on it
	signal up            # let go (also when the finger slid off first)
	var icon := ""
	var radius := BUTTON_RADIUS
	var lit := false     # drawn in the accent colour: the light is on, sneaking is on…
	var _held := false
	var _finger := -1    # which finger holds it, so a second finger elsewhere doesn't let go of it

	func _init(icon_name: String, size_radius := BUTTON_RADIUS) -> void:
		icon = icon_name
		radius = size_radius
		size = Vector2.ONE * radius * 2
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE

	## Put its centre at `centre`, measured from the bottom-right corner: it stays there when the phone turns.
	func place_from_bottom_right(centre: Vector2) -> void:
		set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		offset_left = centre.x - radius; offset_right = centre.x + radius
		offset_top = centre.y - radius; offset_bottom = centre.y + radius

	func place_from_top_right(centre: Vector2) -> void:
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = centre.x - radius; offset_right = centre.x + radius
		offset_top = centre.y - radius; offset_bottom = centre.y + radius

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _finger == -1:
				_finger = event.index
				_press(true)
			elif not event.pressed and event.index == _finger:
				_finger = -1
				_press(false)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_press(event.pressed)
			accept_event()

	func _press(is_down: bool) -> void:
		if is_down == _held:
			return
		_held = is_down
		queue_redraw()
		if is_down:
			down.emit()
		else:
			up.emit()

	func _draw() -> void:
		var centre := size / 2
		var on := _held or lit
		draw_circle(centre, radius, UI.accent().darkened(0.55) if _held else UI.back())
		draw_arc(centre, radius - 1, 0, TAU, 40, Color(UI.accent() if on else UI.ink(), 0.7 if on else 0.25), 1.5, true)
		UI.draw_icon(self, icon, centre, radius * 0.5, UI.accent() if on else UI.ink())


# --- a thin meter with an icon in front ---------------------------------------------------------------------
class Meter extends Control:
	var icon := ""
	var bar := ProgressBar.new()

	func _init(icon_name: String, colour: Color) -> void:
		icon = icon_name
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(220, 30)
		bar.show_percentage = false
		bar.position = Vector2(40, 9)
		bar.size = Vector2(180, 12)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = colour
		fill.set_corner_radius_all(6)
		bar.add_theme_stylebox_override("fill", fill)
		var empty := StyleBoxFlat.new()
		empty.bg_color = UI.back()
		empty.set_corner_radius_all(6)
		bar.add_theme_stylebox_override("background", empty)
		add_child(bar)

	func _draw() -> void:
		UI.draw_icon(self, icon, Vector2(15, 15), 13.0, UI.ink())

	## Fade in when there is something to show, out when not (noise when you're quiet, breath when it's full).
	func fade(show: bool, delta: float) -> void:
		modulate.a = move_toward(modulate.a, 1.0 if show else 0.0, delta * 3.0)


# --- the icons: s is half their size, everything is measured in s so they scale -----------------------------
static func draw_icon(canvas: CanvasItem, name: String, c: Vector2, s: float, colour: Color) -> void:
	var w: float = max(1.5, s * 0.18)                   # line width
	match name:
		"light":     # a light bulb
			canvas.draw_circle(c + Vector2(0, -0.25) * s, s * 0.55, colour)
			canvas.draw_rect(Rect2(c + Vector2(-0.28, 0.32) * s, Vector2(0.56, 0.2) * s), colour)
			canvas.draw_rect(Rect2(c + Vector2(-0.2, 0.6) * s, Vector2(0.4, 0.18) * s), colour)
		"crank":     # a turning arrow around a handle
			canvas.draw_arc(c, s * 0.7, deg_to_rad(20), deg_to_rad(300), 24, colour, w, true)
			var tip_angle := deg_to_rad(300)
			var at := c + Vector2(cos(tip_angle), sin(tip_angle)) * s * 0.7
			var along := Vector2(-sin(tip_angle), cos(tip_angle))      # the way the arrow turns
			var out := Vector2(cos(tip_angle), sin(tip_angle))
			canvas.draw_colored_polygon(PackedVector2Array([at + along * s * 0.4,
				at - out * s * 0.3, at + out * s * 0.3]), colour)
			canvas.draw_circle(c, s * 0.18, colour)
		"run":       # two chevrons: fast
			for dx in [-0.35, 0.25]:
				canvas.draw_polyline(PackedVector2Array([c + Vector2(dx - 0.25, -0.55) * s,
					c + Vector2(dx + 0.25, 0) * s, c + Vector2(dx - 0.25, 0.55) * s]), colour, w * 1.2, true)
		"sneak":     # two bare footprints, one ahead of the other: walking softly
			for foot in [Vector2(-0.38, 0.25), Vector2(0.38, -0.3)]:
				var f: Vector2 = c + foot * s
				canvas.draw_colored_polygon(_oval(f, s * 0.2, s * 0.3), colour)                # the ball and sole
				canvas.draw_colored_polygon(_oval(f + Vector2(0, 0.42) * s, s * 0.14, s * 0.13), colour)   # heel
				for toe in 3:                                                                   # three toes
					canvas.draw_circle(f + Vector2(-0.13 + 0.13 * toe, -0.4 + abs(toe - 1) * 0.04) * s, s * 0.07, colour)
		"flash":     # a lightning bolt
			var points := PackedVector2Array()
			for p in [Vector2(0.15, -1), Vector2(-0.5, 0.1), Vector2(-0.05, 0.1), Vector2(-0.2, 1),
					Vector2(0.5, -0.15), Vector2(0.05, -0.15)]:
				points.append(c + p * s * 0.85)
			canvas.draw_colored_polygon(points, colour)
		"jump":      # an arrow up
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-0.55, -0.05) * s, c + Vector2(0, -0.6) * s,
				c + Vector2(0.55, -0.05) * s]), colour, w * 1.2, true)
			canvas.draw_line(c + Vector2(0, -0.55) * s, c + Vector2(0, 0.65) * s, colour, w * 1.2, true)
		"sun":       # peaceful mode
			canvas.draw_circle(c, s * 0.38, colour)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8)
				canvas.draw_line(c + d * s * 0.6, c + d * s * 0.92, colour, w, true)
		"clock":     # the time of day
			canvas.draw_arc(c, s * 0.8, 0, TAU, 32, colour, w, true)
			canvas.draw_line(c, c + Vector2(0, -0.5) * s, colour, w, true)
			canvas.draw_line(c, c + Vector2(0.38, 0.1) * s, colour, w, true)
		"gear":      # the keys menu
			canvas.draw_arc(c, s * 0.48, 0, TAU, 24, colour, s * 0.3, true)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8 + PI / 8)
				canvas.draw_line(c + d * s * 0.55, c + d * s * 0.9, colour, s * 0.28)
		"noise":     # sound going out
			canvas.draw_circle(c + Vector2(-0.6, 0) * s, s * 0.16, colour)
			for r in [0.45, 0.85, 1.25]:
				canvas.draw_arc(c + Vector2(-0.6, 0) * s, s * r, -PI / 4, PI / 4, 10, colour, w, true)
		"breath":    # puffs of wind
			for row in [[-0.45, 0.5], [0.0, 0.85], [0.45, 0.3]]:
				canvas.draw_line(c + Vector2(-0.85, row[0]) * s, c + Vector2(row[1], row[0]) * s, colour, w, true)
			canvas.draw_arc(c + Vector2(0.85, -0.2) * s, s * 0.25, PI / 2, PI * 2, 12, colour, w, true)
		"sick":      # a germ
			canvas.draw_circle(c, s * 0.42, colour)
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6)
				canvas.draw_line(c + d * s * 0.4, c + d * s * 0.75, colour, w, true)
				canvas.draw_circle(c + d * s * 0.8, s * 0.13, colour)
		"ghost":     # normal mode: something haunts the bunker
			var body := PackedVector2Array()
			for i in 13:                                       # the round head, left to right over the top
				var a := PI + PI * i / 12.0
				body.append(c + Vector2(cos(a) * 0.62, -0.1 + sin(a) * 0.62) * s)
			for p in [Vector2(0.62, 0.75), Vector2(0.41, 0.55), Vector2(0.2, 0.75), Vector2(0.0, 0.55),
					Vector2(-0.2, 0.75), Vector2(-0.41, 0.55), Vector2(-0.62, 0.75)]:   # the wavy hem
				body.append(c + p * s)
			canvas.draw_colored_polygon(body, colour)
			for eye in [-0.24, 0.24]:
				canvas.draw_circle(c + Vector2(eye, -0.15) * s, s * 0.13, Color(0.08, 0.08, 0.1))
		"play":      # back to the game
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, -0.6) * s, c + Vector2(0.6, 0) * s,
				c + Vector2(-0.4, 0.6) * s]), colour)
		"reset":     # back to the standard keys: an arrow turning back
			canvas.draw_arc(c, s * 0.62, deg_to_rad(-200), deg_to_rad(60), 24, colour, w, true)
			var start := c + Vector2.from_angle(deg_to_rad(-200)) * s * 0.62
			canvas.draw_colored_polygon(PackedVector2Array([start + Vector2(-0.3, 0.05) * s,
				start + Vector2(0.3, 0.05) * s, start + Vector2(0, -0.35) * s]), colour)
		"look":      # arrows left and right: drag to turn
			for side in [-1.0, 1.0]:
				canvas.draw_polyline(PackedVector2Array([c + Vector2(side * 0.55, -0.35) * s,
					c + Vector2(side * 0.95, 0) * s, c + Vector2(side * 0.55, 0.35) * s]), colour, w, true)
			canvas.draw_line(c + Vector2(-0.9, 0) * s, c + Vector2(0.9, 0) * s, colour, w, true)


static func _oval(centre: Vector2, half_width: float, half_height: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16
		points.append(centre + Vector2(cos(a) * half_width, sin(a) * half_height))
	return points
