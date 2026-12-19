extends ColorRect

signal mode_selected(free_mode: bool)

const GOLD := Color("#ffe438")
const INK := Color("#081e17")

@onready var menu: Control = $Menu
@onready var start: Button = $Menu/Start
@onready var font := get_theme_default_font()
var adventure: Button
var endless: Button


func _ready() -> void:
	for state in ["hover", "pressed"]:
		var style := start.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		style.bg_color = Color("#fff18a") if state == "hover" else Color("#efbd22")
		if state == "pressed":
			style.shadow_offset.y = 1
		start.add_theme_stylebox_override(state, style)
	adventure = _mode_button("ADVENTURE", 150)
	endless = _mode_button("FREE MODE", 520)
	adventure.pressed.connect(func(): mode_selected.emit(false))
	endless.pressed.connect(func(): mode_selected.emit(true))
	start.pressed.connect(show_modes)
	menu.draw.connect(_draw_menu)
	resized.connect(_fit_menu)
	_fit_menu()


func _mode_button(caption: String, x: float) -> Button:
	var button := start.duplicate() as Button
	button.text = caption
	button.position.x = x
	button.size.x = 330
	button.focus_mode = Control.FOCUS_ALL
	button.hide()
	menu.add_child(button)
	return button


func show_modes() -> void:
	show()
	start.hide()
	adventure.show()
	endless.show()
	adventure.grab_focus()
	menu.queue_redraw()


func handle_input(event: InputEvent) -> void:
	if start.visible and event.is_action_pressed("ui_accept"):
		show_modes()
	elif event.is_action_pressed("ui_cancel"):
		adventure.hide()
		endless.hide()
		start.show()
		menu.queue_redraw()


func _fit_menu() -> void:
	menu.scale = Vector2.ONE * minf(size.x / menu.size.x, size.y / menu.size.y)
	menu.position = (size - menu.size * menu.scale) * 0.5


func _draw_menu() -> void:
	if adventure.visible:
		for button in [adventure, endless]:
			var caption := "3 levels" if button == adventure else "Endless"
			var pos := Vector2(button.position.x, 453)
			menu.draw_string_outline(font, pos, caption, HORIZONTAL_ALIGNMENT_CENTER, 330, 30, 6, INK)
			menu.draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_CENTER, 330, 30)
	var title := "COBRA"
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 156).x
	var at := Vector2(480 - width / 2, 262)
	menu.draw_string_outline(font, at + Vector2(0, 9), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 156, 17, INK)
	menu.draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 156, 13, INK)
	menu.draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 156, GOLD)
	# Extend the foot of the A into a little snake.
	var nose := at + Vector2(width + 2, -15)
	var red := Color("#ff5058")
	menu.draw_line(nose, nose + Vector2(42, 0), red, 7, true)
	for dy in [-1, 1]:
		menu.draw_line(nose + Vector2(40, 0), nose + Vector2(55, dy * 10), red, 6, true)
	menu.draw_circle(nose + Vector2(4, 2), 22, INK, true, -1, true)
	menu.draw_circle(nose, 17, GOLD, true, -1, true)
	menu.draw_rect(Rect2(nose - Vector2(23, 14), Vector2(24, 29)), GOLD)
	for dy in [-1, 1]:
		menu.draw_circle(nose + Vector2(2, dy * 7), 4, INK, true, -1, true)
