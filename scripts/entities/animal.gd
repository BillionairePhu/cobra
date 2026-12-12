class_name Animal
extends RefCounted

var id: int = 0
var kind: StringName = &"mouse"
var cells: Array[Vector2i] = []
var head: Vector2i = Vector2i.ZERO


func occupies(cell: Vector2i) -> bool:
	return cells.has(cell)
