class_name HedgehogAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/hedgehog.png")


func _init() -> void:
	kind = KIND_HEDGEHOG


func _draw() -> void:
	# Mark both edible cells without stretching the sprite.
	var size := Vector2(GameConstants.CELL_SIZE)
	var center := (Vector2(head) + Vector2(0.5, 1.0)) * size
	draw_set_transform(center, 0.0, Vector2(0.94, 1.8))
	draw_circle(Vector2.ZERO, size.x * 0.5, Color(0.04, 0.12, 0.06, 0.32))
	_draw_sprite(SPRITE, GridUtils.UP)
