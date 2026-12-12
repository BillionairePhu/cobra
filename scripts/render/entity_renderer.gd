class_name EntityRenderer
extends Node2D

@onready var animals_view: Node2D = $Animals
@onready var snake_view: Node2D = $SnakeView


func render_all(snake: Snake, animals: Array[Animal]) -> void:
	render_animals(animals)
	render_snake(snake)


func render_animals(animals: Array[Animal]) -> void:
	_clear_children(animals_view)

	for animal: Animal in animals:
		for cell: Vector2i in animal.cells:
			var rect := ColorRect.new()
			rect.size = Vector2(GameConstants.CELL_SIZE)
			rect.position = Vector2(cell.x * GameConstants.CELL_SIZE.x, cell.y * GameConstants.CELL_SIZE.y)
			rect.color = _color_for_animal(animal.kind)
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			animals_view.add_child(rect)


func render_snake(snake: Snake) -> void:
	_clear_children(snake_view)

	for i in range(snake.body.size()):
		var segment: Vector2i = snake.body[i]
		var rect := ColorRect.new()
		rect.size = Vector2(GameConstants.CELL_SIZE)
		rect.position = Vector2(segment.x * GameConstants.CELL_SIZE.x, segment.y * GameConstants.CELL_SIZE.y)
		rect.color = Color(0.2, 0.85, 0.3) if i == 0 else Color(0.15, 0.65, 0.2)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		snake_view.add_child(rect)


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.free()


func _color_for_animal(kind: StringName) -> Color:
	match kind:
		Animal.KIND_MOUSE:
			return Color(0.7, 0.7, 0.7)
		Animal.KIND_FROG:
			return Color(0.2, 0.8, 0.4)
		Animal.KIND_RABBIT:
			return Color(0.85, 0.75, 0.6)
		Animal.KIND_HOG:
			return Color(0.6, 0.35, 0.25)
	return Color(1, 1, 1)
