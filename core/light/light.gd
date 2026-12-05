class_name Light
extends Node
## A lamp on the map. Knows nothing about switches: anything can call set_on().

@export var cell := Vector2i.ZERO   # where it stands on the map
@export var radius := 4.5           # how many tiles it lights up
@export var is_on := false

func set_on(value: bool) -> void:
	is_on = value

# How a lamp looks: a soft glow around it when on, a grey bulb when off.
func draw_on(canvas: CanvasItem, rect: Rect2) -> void:
	var centre := rect.get_center()
	if is_on:
		canvas.draw_circle(centre, rect.size.x * 0.75, Color(1, 0.9, 0.5, 0.25))
	canvas.draw_circle(centre, rect.size.x * 0.3, Color("#f5d76e") if is_on else Color("#6c706c"))

func interact() -> String:
	return "A lamp. The switch must be somewhere nearby."
