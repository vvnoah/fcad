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

# How a switch looks: a small plate with a lever, up when on.
func draw_on(canvas: CanvasItem, rect: Rect2) -> void:
	var plate := rect.grow(-rect.size.x * 0.25)
	canvas.draw_rect(plate, Color("#e6e2d6"))
	var lever := Rect2(plate.position + Vector2(plate.size.x * 0.35, 0), Vector2(plate.size.x * 0.3, plate.size.y * 0.5))
	if not is_on:
		lever.position.y += plate.size.y * 0.5
	canvas.draw_rect(lever, Color("#3b403b"))
