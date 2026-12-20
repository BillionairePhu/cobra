extends Control

const INK := Color("#081e17")
const GOLD := Color("#ffe438")
const CREAM := Color("#fff6da")
const BAR_WIDTH := 510.0

@onready var speed_button: Button = $Speed
@onready var font := get_theme_default_font()

var _mode := ""
var _score := 0
var _length := 0
var _goal := 0
var _scale := 1.0


func _ready() -> void:
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	_scale = clampf(size.x / 800.0, 0.1, 1.0)
	speed_button.scale = Vector2.ONE * _scale
	speed_button.position = Vector2(size.x - (speed_button.size.x + 16) * _scale, 16 * _scale)
	queue_redraw()


func update_speed(streak: int, required: int, fast: bool, paused: bool) -> void:
	speed_button.disabled = paused or streak < required
	speed_button.self_modulate = Color("#aaffff") if fast else Color.WHITE
	if streak < required:
		speed_button.text = "Speed locked   Mice %d/%d" % [streak, required]
	else:
		speed_button.text = "Speed"


func update_hud(score: int, length: int, target: int, level: int) -> void:
	_mode = "FREE MODE" if target == 0 else "LEVEL %d" % level
	_score = score
	_length = length
	_goal = target
	queue_redraw()


func _pill(rect: Rect2, color: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func _text(value: String, x: float, width: float, px: int, color: Color) -> void:
	var baseline := 23.0 + (font.get_ascent(px) - font.get_descent(px)) * 0.5
	draw_string(font, Vector2(x, baseline), value, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)


func _draw() -> void:
	draw_set_transform(Vector2(14, 14) * _scale, 0, Vector2.ONE * _scale)
	var width := BAR_WIDTH if _goal > 0 else BAR_WIDTH - 112.0
	_pill(Rect2(0, 3, width, 48), Color(0, 0, 0, 0.35), 17)
	_pill(Rect2(0, 0, width, 48), INK, 17)
	_pill(Rect2(4, 4, 116, 40), GOLD, 13)
	_text(_mode, 4, 116, 19 if _goal == 0 else 22, INK)
	_text("Length", 132, 68, 19, CREAM)
	if _goal > 0:
		var step := 104.0 / _goal
		for i in _goal:
			var color := GOLD if i < _length else Color("#406453")
			_pill(Rect2(212 + i * step, 17, step - 2, 14), color, 2)
		_text("%d/%d" % [_length, _goal], 319, 65, 23, GOLD)
	else:
		_text(str(_length), 202, 70, 23, GOLD)
	draw_line(Vector2(width - 119, 11), Vector2(width - 119, 37), Color("#406453"), 2)
	var star := PackedVector2Array()
	for i in 10:
		var radius := 13.0 if i % 2 == 0 else 6.5
		star.append(Vector2(width - 92, 24) + Vector2.UP.rotated(i * PI / 5) * radius)
	draw_colored_polygon(star, GOLD)
	_text(str(_score), width - 76, 66, 25, CREAM)
