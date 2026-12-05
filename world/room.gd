class_name Room
extends Node
## A room: an area of the map plus the things in it (lights, switches) as child nodes.
## The area is dark, except near a light that is on. Outside the area it's always light.

@export var area := Rect2i()   # x, y, width, height in map cells

func thing_at(cell: Vector2i) -> Node:
	for thing in get_children():
		if thing.cell == cell:
			return thing
	return null

func is_lit(cell: Vector2i) -> bool:
	if not area.has_point(cell):
		return true
	for thing in get_children():
		if thing is Light and thing.is_on and Vector2(cell - thing.cell).length() <= thing.radius:
			return true
	return false
