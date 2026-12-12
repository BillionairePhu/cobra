extends CenterContainer

@onready var title_label: Label = $Panel/Margin/VBox/TitleLabel
@onready var score_label: Label = $Panel/Margin/VBox/ScoreLabel


func show_result(title: String, score: int, length: int) -> void:
	title_label.text = title
	score_label.text = "Score: %d   Length: %d" % [score, length]
	visible = true


func hide_overlay() -> void:
	visible = false
