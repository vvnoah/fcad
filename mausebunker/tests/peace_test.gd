# Headless check of peaceful mode: build the bunker with peaceful on and see that
# it's a still morning, the lamp post became a tree, and nothing flickers.
#   godot --headless --path mausebunker --script tests/peace_test.gd
extends SceneTree

var main: Node
var frames := 0

func _initialize() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	scene.get_script().peaceful = true      # static var: the switch the ☀ button flips
	main = scene
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	if frames < 60:
		return false
	var dn = main.daynight
	print("ok   " if dn.hour == 9.5 and dn.speed == 0.0 else "WRONG", " morning that stays: ", dn.clock())
	print("ok   " if main.flicker.is_empty() else "WRONG", " nothing flickers (", main.flicker.size(), ")")
	var trunks := main.get_children().filter(func(n): return n is StaticBody3D and n.get_child(0).mesh is CylinderMesh)
	print("ok   " if trunks.size() == 1 else "WRONG", " a tree in the courtyard (", trunks.size(), " trunk)")
	return true
