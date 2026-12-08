# Screenshots of the on-screen buttons and meters, the way a phone shows them (needs a screen, not --headless):
#   godot --path mausebunker --script tests/ui_shot.gd                 → tests/out/ui-phone.png   (peaceful mode)
#   godot --path mausebunker --script tests/ui_shot.gd -- horror       → tests/out/ui-phone-horror.png
#   godot --path mausebunker --script tests/ui_shot.gd -- laptop       → tests/out/ui-laptop.png  (no touch buttons)
#   … add  menu  to any of these: the ⚙ settings menu open             → tests/out/ui-…-menu.png
# "Phone" = an iPhone held sideways (844 x 390 points, see the size below). A laptop has no touchscreen, so its touch buttons stay hidden:
# this script switches them on by hand, to see what the phone sees.
extends SceneTree

var main: Node
var frames := 0
var phone := true
var name_of_shot := "ui-phone"

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	phone = not words.has("laptop")
	name_of_shot = "ui-phone" if phone else "ui-laptop"
	var main_script = load("res://main.gd")
	main_script.peaceful = not words.has("horror")         # peaceful is a static var: set it before the bunker is built
	if words.has("horror"):
		name_of_shot += "-horror"
	if words.has("menu"):
		name_of_shot += "-menu"
	# The game stretches to 648 units of height (project.godot: canvas_items + expand, base 1152 x 648),
	# so an iPhone sideways (844 x 390 points) is 648 * 844 / 390 = 1402 units wide: the same picture, smaller.
	root.size = Vector2i(1402, 648) if phone else Vector2i(1280, 720)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 5 and phone:
		show_touch_buttons(main)
	if frames == 50 and OS.get_cmdline_user_args().has("menu"):
		main.keys.open(true)
		for part in main.keys.keyboard_part:
			part.visible = not phone                # a phone has no keys to set
	if frames == 5:
		main.player.position = main.centre(26, 7, 1.0)      # the start, looking west down the corridor
		main.player.yaw = deg_to_rad(90)
	if frames == 60:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
		root.get_viewport().get_texture().get_image().save_png("res://tests/out/%s.png" % name_of_shot)
		print("saved tests/out/%s.png" % name_of_shot)
		return true
	return false

## Everything a touchscreen would show: the thumb pads (controls.gd) and the buttons (hidden when there is no touch).
func show_touch_buttons(node: Node) -> void:
	for child in node.get_children():
		# the round icon buttons of ui.gd; the gear (keys menu) is for keyboards only, phones never show it
		if "icon" in child and child is Control and not child.visible and child.icon != "gear":
			child.visible = true
		if child.get_script() and str(child.get_script().resource_path).ends_with("controls.gd"):
			child.visible = true
		show_touch_buttons(child)
