extends ColorRect

signal mode_selected(free_mode: bool, level: int)

const GOLD := Color("#ffe438")
const INK := Color("#081e17")

@onready var menu: Control = $Menu
@onready var start: Button = $Menu/Start
@onready var font := get_theme_default_font()
var adventure: Button
var endless: Button
var back: Button
var levels: Array[Button] = []
var unlocked := 0


func _ready() -> void:
	for state in ["hover", "pressed"]:
		var style := start.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		style.bg_color = Color("#fff18a") if state == "hover" else Color("#efbd22")
		if state == "pressed":
			style.shadow_offset.y = 1
		start.add_theme_stylebox_override(state, style)
	adventure = _button("ADVENTURE", 150, 330)
	endless = _button("FREE MODE", 520, 330)
	adventure.pressed.connect(_show_levels)
	endless.pressed.connect(mode_selected.emit.bind(true, 0))
	back = _button("", 26, 58)
	back.custom_minimum_size = Vector2.ZERO
	back.add_theme_font_size_override("font_size", 12)
	back.size = Vector2(58, 58)
	back.position.y = 26
	for state in ["normal", "hover", "pressed"]:
		var round_style := back.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		round_style.set_corner_radius_all(29)
		back.add_theme_stylebox_override(state, round_style)
	back.draw.connect(_draw_arrow)
	back.pressed.connect(_go_back)
	start.pressed.connect(show_modes)
	menu.draw.connect(_draw_menu)
	resized.connect(_fit_menu)
	_fit_menu()


func _button(caption: String, x: float, width: float) -> Button:
	var button := start.duplicate(0) as Button
	button.text = caption
	button.position.x = x
	button.size.x = width
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_color_override("font_focus_color", INK)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#fff6da")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(21)
	focus.set_expand_margin_all(3)
	button.add_theme_stylebox_override("focus", focus)
	button.hide()
	menu.add_child(button)
	return button


func setup_levels(count: int, last_unlocked: int) -> void:
	unlocked = last_unlocked
	for i in count:
		var button := _button("LEVEL %d" % (i + 1), 105 + i * 270, 250)
		var locked := start.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		locked.bg_color = Color("#8cbc81")
		button.add_theme_stylebox_override("disabled", locked)
		button.add_theme_color_override("font_disabled_color", INK)
		button.pressed.connect(mode_selected.emit.bind(false, i))
		levels.append(button)


func show_main_menu() -> void:
	show()
	start.show()
	back.hide()
	adventure.hide()
	endless.hide()
	for button in levels:
		button.hide()
	menu.queue_redraw()


func show_modes() -> void:
	show()
	start.hide()
	back.show()
	for button in levels:
		button.hide()
	adventure.show()
	endless.show()
	adventure.grab_focus()
	menu.queue_redraw()


func _show_levels() -> void:
	adventure.hide()
	endless.hide()
	for i in levels.size():
		var button := levels[i]
		button.disabled = i > unlocked
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
		button.show()
	levels[unlocked].grab_focus()
	menu.queue_redraw()


func _go_back() -> void:
	if adventure.visible:
		adventure.hide()
		endless.hide()
		back.hide()
		start.show()
		menu.queue_redraw()
	else:
		show_modes()


func handle_input(event: InputEvent) -> void:
	if start.visible and event.is_action_pressed("ui_accept"):
		show_modes()
	elif back.visible and event.is_action_pressed("ui_cancel"):
		_go_back()


func _draw_arrow() -> void:
	back.draw_line(Vector2(17, 29), Vector2(43, 29), INK, 7, true)
	back.draw_polyline(PackedVector2Array([Vector2(29, 16), Vector2(16, 29), Vector2(29, 42)]), INK, 7, true)


func _draw_lock(pos: Vector2) -> void:
	for color in [INK, GOLD]:
		menu.draw_arc(pos, 12, PI, TAU, 24, color, 14 if color == INK else 6, true)
	menu.draw_rect(Rect2(pos - Vector2(21, 4), Vector2(42, 32)), INK)
	menu.draw_rect(Rect2(pos - Vector2(17, 0), Vector2(34, 24)), GOLD)
	menu.draw_circle(pos + Vector2(0, 10), 5, INK)
	menu.draw_line(pos + Vector2(0, 10), pos + Vector2(0, 19), INK, 5)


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
	if start.visible:
		_draw_title("COBRA", 156, true)
	elif adventure.visible:
		_draw_title("CHOOSE MODE", 106, true, 0.65)
	else:
		_draw_title("CHOOSE LEVEL", 106, false)
		for button in levels:
			if button.disabled:
				_draw_lock(button.position + Vector2(button.size.x / 2, -26))


func _draw_title(title: String, px: int, snake_tip: bool, snake_scale: float = 1.0) -> void:
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2((480 if snake_tip else 500) - width / 2, 262 if start.visible else 222)
	menu.draw_string_outline(font, at + Vector2(0, 9), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 17, INK)
	menu.draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 13, INK)
	menu.draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD)
	if not snake_tip:
		return

	# Extend the last letter into a snake head.
	menu.draw_set_transform(at + Vector2(width, 0), 0, Vector2.ONE * snake_scale)
	var nose := Vector2(2, -15)
	var red := Color("#ff5058")
	menu.draw_line(nose, nose + Vector2(42, 0), red, 7, true)
	for dy in [-1, 1]:
		menu.draw_line(nose + Vector2(40, 0), nose + Vector2(55, dy * 10), red, 6, true)
	menu.draw_circle(nose + Vector2(4, 2), 22, INK, true, -1, true)
	menu.draw_circle(nose, 17, GOLD, true, -1, true)
	menu.draw_rect(Rect2(nose - Vector2(23, 14), Vector2(24, 29)), GOLD)
	for dy in [-1, 1]:
		menu.draw_circle(nose + Vector2(2, dy * 7), 4, INK, true, -1, true)
	menu.draw_set_transform(Vector2.ZERO)
