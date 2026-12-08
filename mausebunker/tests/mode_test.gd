# Headless check of switching between normal and peaceful mode:
#   the console commands ("peaceful", "normal", "mode", "peace") and the two round buttons in the ⚙ menu
#   godot --headless --path mausebunker --script tests/mode_test.gd
# Switching builds the bunker again (a new main scene), so the test looks up the current scene each time.
extends SceneTree

var frames := 0

func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	main.get_script().peaceful = false
	root.add_child(main)
	current_scene = main                     # so reload_current_scene() knows what to build again

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "WRONG", " ", what)

func main() -> Node:
	return current_scene

func _process(_delta: float) -> bool:
	frames += 1
	match frames:
		10:
			check(not main().peaceful and not main().monsters.is_empty(), "start: normal mode, with a monster")
			check(main().keys._gear.visible, "the ⚙ is there")
			check(main().keys._modes["normal"].lit and not main().keys._modes["peaceful"].lit, "in the menu, 👻 glows")
			main().console._run("peaceful")
		30:
			check(main().peaceful and main().monsters.is_empty(), "typed 'peaceful': peaceful, no monster")
			check(main().keys._modes["peaceful"].lit, "in the menu, ☀ glows now")
			main().console._run("peaceful")
		50:
			check(main().peaceful, "'peaceful' again: stays peaceful")
			main().console._run("mode")
			check(main().console.answer.text == "peaceful", "'mode' says which: " + main().console.answer.text)
			main().keys.open(true)
			check(paused, "the menu pauses the game")
			main().keys._modes["normal"].down.emit()      # tap 👻
		70:
			check(not main().peaceful and not main().monsters.is_empty(), "tapped 👻 in the menu: normal again")
			check(not paused, "and the game runs (not paused)")
			main().console._run("/mode peaceful")
		90:
			check(main().peaceful, "'/mode peaceful' works too")
			main().console._run("peace")
		110:
			check(not main().peaceful, "'peace' switches back to normal")
			return true
	return false
