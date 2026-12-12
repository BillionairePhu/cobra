extends MarginContainer

@onready var label: Label = $Label


func update_hud(score: int, length: int, target: int) -> void:
	label.text = "Length: %d / %d   Score: %d" % [length, target, score]
