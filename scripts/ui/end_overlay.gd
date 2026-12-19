extends CenterContainer

@onready var primary: Button = $Panel/Margin/VBox/Primary
@onready var modes: Button = $Panel/Margin/VBox/Modes

@onready var title_label: Label = $Panel/Margin/VBox/TitleLabel
@onready var score_label: Label = $Panel/Margin/VBox/ScoreLabel


func show_result(title: String, score: int, length: int, action: String) -> void:
	primary.text = action
	title_label.text = title
	score_label.text = "Score: %d   Length: %d" % [score, length]
	visible = true
	primary.grab_focus()


func hide_overlay() -> void:
	visible = false
