class_name HedgehogAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/hedgehog.png")


func _init() -> void:
	kind = KIND_HEDGEHOG


func _draw() -> void:
	_draw_sprite(SPRITE, GridUtils.UP)
