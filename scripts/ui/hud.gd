extends MarginContainer

@onready var label: Label = $Label


func update_hud(score: int, length: int, target: int, level: int, paused: bool = false) -> void:
	if target == 0:
		label.text = "Free Mode    Length: %d    Score: %d" % [length, score]
	else:
		label.text = "Level %d    Length: %d / %d    Score: %d" % [level, length, target, score]
	if paused:
		label.text += "    Paused (P to resume)"
