# Headless check of grime.gd: streaks, stains and signs are there, land in the same place every time,
# and peaceful mode stays clean (signs yes, streaks and stains no).
#   godot --headless --path mausebunker --script tests/grime_test.gd
extends SceneTree

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "WRONG", " ", what)

func build(peace: bool) -> Node:
	var scene: Node = load("res://main.tscn").instantiate()
	scene.get_script().peaceful = peace
	root.add_child(scene)
	return scene

# The scene only builds itself once it is in the tree, so each step waits a few frames.
var scene: Node
var frames := 0
var first: Vector3
var stain: Vector3

func _initialize() -> void:
	scene = build(false)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 3:
		var g = scene.grime
		check(g.streaks.size() > 20, "water streaks on the walls: %d" % g.streaks.size())
		check(g.stains.size() > 5, "stains on the floor: %d" % g.stains.size())
		check(g.signs.size() >= 20 and g.signs.size() % 2 == 0, "signs, two per doorway: %d" % g.signs.size())
		check(scene.concrete.albedo_texture != null and scene.concrete.uv1_triplanar, "concrete has a texture, projected in world space")
		first = g.streaks[0].position
		stain = g.stains[0].position
		scene.free()
		scene = build(false)
	if frames == 6:
		check(scene.grime.streaks[0].position == first and scene.grime.stains[0].position == stain, "same places on the next visit (fixed seed)")
		scene.free()
		scene = build(true)
	if frames == 9:
		check(scene.grime.streaks.is_empty() and scene.grime.stains.is_empty(), "peace: no streaks or stains")
		check(not scene.grime.signs.is_empty(), "peace: the signs stay")
		scene.get_script().peaceful = false
		print("all done")
		return true
	return false
