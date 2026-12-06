class_name Switch
extends Node
## A light switch. Knows nothing about lamps: it only announces that it was flipped.
## The room decides who listens (see world/rooms/*.tscn, the [connection] lines).

signal toggled(is_on: bool)

@export var cell := Vector2i.ZERO
@export var is_on := false

func interact() -> String:
	is_on = not is_on
	toggled.emit(is_on)
	return "Click. The lights come on." if is_on else "Click. Darkness again."

func glyph() -> String:
	return "s"
