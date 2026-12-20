extends MarginContainer

@onready var label: Label = $Label
@onready var speed_button: Button = $Speed


func update_speed(streak: int, required: int, fast: bool, paused: bool) -> void:
	speed_button.disabled = paused or streak < required
	speed_button.self_modulate = Color("#aaffff") if fast else Color.WHITE
	if streak < required:
		speed_button.text = "Speed locked   Mice %d/%d" % [streak, required]
	else:
		speed_button.text = "Speed"


func update_hud(score: int, length: int, target: int, level: int, paused: bool = false) -> void:
	if target == 0:
		label.text = "Free Mode    Length: %d    Score: %d" % [length, score]
	else:
		label.text = "Level %d    Length: %d / %d    Score: %d" % [level, length, target, score]
	if paused:
		label.text += "    Paused (P or Esc to resume)"
