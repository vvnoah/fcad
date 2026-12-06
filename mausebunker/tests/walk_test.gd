# Headless check: build the bunker, let the player stand for 2 seconds, then walk west for 2.
#   godot --headless --path mausebunker --script tests/walk_test.gd
# ok = standing on the floor (didn't fall out of the world) and walking moved you west.
extends SceneTree

var main: Node
var frames := 0
var start: Vector3

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	var player: CharacterBody3D = main.get_children().filter(func(n): return n is CharacterBody3D)[0]
	if frames == 120:
		start = player.position
		print("ok   " if abs(start.y - 0.9) < 0.2 else "WRONG", " standing on the floor, y = ", start.y)
		Input.action_press("move_forward")
	if frames == 240:
		var moved := start.x - player.position.x
		print("ok   " if moved > 3.0 else "WRONG", " walked west ", snapped(moved, 0.1), " m")
		print("lamps: ", main.flicker.size(), " flickering")
		return true
	return false
