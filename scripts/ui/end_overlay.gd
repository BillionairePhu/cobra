extends CenterContainer

# Styled to match the start screen: dimmed field behind, gold outlined title,
# and the same yellow rounded buttons with a light focus ring.
const GOLD := Color("#ffe438")
const INK := Color("#081e17")
const BUTTON_INK := Color(0.063, 0.176, 0.125)
const DIM := Color(0.015, 0.115, 0.082, 0.69)

@onready var panel: PanelContainer = $Panel
@onready var vbox: VBoxContainer = $Panel/Margin/VBox
@onready var primary: Button = $Panel/Margin/VBox/Primary
@onready var modes: Button = $Panel/Margin/VBox/Modes

@onready var title_label: Label = $Panel/Margin/VBox/TitleLabel
@onready var score_label: Label = $Panel/Margin/VBox/ScoreLabel


func _ready() -> void:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	vbox.add_theme_constant_override("separation", 18)

	title_label.add_theme_font_size_override("font_size", 84)
	title_label.add_theme_color_override("font_color", GOLD)
	title_label.add_theme_color_override("font_outline_color", INK)
	title_label.add_theme_constant_override("outline_size", 26)
	title_label.add_theme_color_override("font_shadow_color", INK)
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 9)
	title_label.add_theme_constant_override("shadow_outline_size", 34)

	score_label.add_theme_font_size_override("font_size", 30)
	score_label.add_theme_color_override("font_outline_color", INK)
	score_label.add_theme_constant_override("outline_size", 12)

	modes.text = "CHOOSE MODE"
	for button in [primary, modes]:
		_style_button(button)
	# Room between the score line and the buttons.
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	vbox.add_child(gap)
	vbox.move_child(gap, primary.get_index())

	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM)


func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(330, 72)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 34)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, BUTTON_INK)
	var colors := {"normal": GOLD, "hover": Color("#fff18a"), "pressed": Color("#efbd22")}
	for state: String in colors:
		var style := StyleBoxFlat.new()
		style.bg_color = colors[state]
		style.set_border_width_all(4)
		style.border_color = Color(0.04, 0.14, 0.1)
		style.set_corner_radius_all(18)
		style.shadow_color = Color(0.03, 0.114, 0.086)
		style.shadow_size = 2
		style.shadow_offset = Vector2(0, 1 if state == "pressed" else 6)
		button.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#fff6da")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(21)
	focus.set_expand_margin_all(3)
	button.add_theme_stylebox_override("focus", focus)


func show_result(title: String, score: int, length: int, action: String) -> void:
	primary.text = action.to_upper()
	title_label.text = title
	score_label.text = "Score: %d   Length: %d" % [score, length]
	visible = true
	primary.grab_focus()


func hide_overlay() -> void:
	visible = false
