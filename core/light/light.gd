class_name Light
extends Node
## A lamp on the map. Knows nothing about switches: anything can call set_on().

@export var cell := Vector2i.ZERO   # where it stands on the map
@export var radius := 4.5           # how many tiles it lights up
@export var is_on := false

func set_on(value: bool) -> void:
	is_on = value

func glyph() -> String:
	return "*" if is_on else "+"

func interact() -> String:
	return "A lamp. The switch must be somewhere nearby."
