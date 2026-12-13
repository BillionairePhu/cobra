class_name EntityRenderer
extends Node2D

const HEAD_TEXTURE: Texture2D = preload("res://assets/sprites/snake_head.png")
const STRAIGHT_TEXTURE: Texture2D = preload("res://assets/sprites/snake_body_straight.png")
const CORNER_TEXTURE: Texture2D = preload("res://assets/sprites/snake_body_corner.png")
const TAIL_TEXTURE: Texture2D = preload("res://assets/sprites/snake_tail.png")
const REVEAL_SHADER: Shader = preload("res://shaders/radial_reveal.gdshader")

# The corner sprite connects its right edge to its bottom edge at rotation 0.
const CORNER_OPEN_DIR_A: Vector2i = Vector2i.DOWN
const CORNER_OPEN_DIR_B: Vector2i = Vector2i.RIGHT

# Fraction of the tick after which the tail starts turning into a new lane.
const TAIL_TURN_START: float = 0.65


@onready var animals_view: Node2D = $Animals
@onready var snake_view: Node2D = $SnakeView

var _body_sprites: Array[Sprite2D] = []
var _head_sprite: Sprite2D
var _tail_sprite: Sprite2D
var _neck_material: ShaderMaterial
var _tail_material: ShaderMaterial

var _interpolation_progress: float = 1.0
var _head_from_pos: Vector2 = Vector2.ZERO
var _head_to_pos: Vector2 = Vector2.ZERO
var _head_from_rot: float = 0.0
var _head_to_rot: float = 0.0
var _tail_from_pos: Vector2 = Vector2.ZERO
var _tail_to_pos: Vector2 = Vector2.ZERO
var _tail_from_rot: float = 0.0
var _tail_to_rot: float = 0.0
var _neck_is_corner: bool = false
var _tail_is_corner: bool = false
var _neck_is_tail: bool = false
var _tail_cell: Vector2i = Vector2i.ZERO
var _has_pose: bool = false


func _ready() -> void:
	_ensure_sprites()


func _process(delta: float) -> void:
	if _interpolation_progress >= 1.0:
		return

	var duration := maxf(GameConstants.TICK_SECONDS, 0.001)
	_interpolation_progress = minf(_interpolation_progress + delta / duration, 1.0)
	_apply_pose(_interpolation_progress)


func render_all(snake: Snake, animals: Array[Animal], snap: bool = false) -> void:
	render_animals(animals)
	sync_snake(snake, snap)


func render_animals(animals: Array[Animal]) -> void:
	_clear_children(animals_view)

	for animal: Animal in animals:
		for cell: Vector2i in animal.cells:
			var rect := ColorRect.new()
			rect.size = Vector2(GameConstants.CELL_SIZE)
			rect.position = Vector2(cell.x * GameConstants.CELL_SIZE.x, cell.y * GameConstants.CELL_SIZE.y)
			rect.color = _color_for_animal(animal.kind)
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			animals_view.add_child(rect)


func sync_snake(snake: Snake, snap: bool = false) -> void:
	_ensure_sprites()

	var body: Array[Vector2i] = snake.body
	var count := body.size()
	if count == 0:
		return

	_ensure_body_sprites(count - 1)

	var new_tail_cell: Vector2i = body[count - 1]
	var old_tail_cell: Vector2i = new_tail_cell if (snap or not _has_pose) else _tail_cell

	# Body cells are pinned to their grid cells. Because the body is a moving
	# window over the path, all interior cells stay put; only the cell behind
	# the head is added and the old tail cell is dropped. This keeps corners
	# exactly where they belong instead of sliding through the cell.
	for j in range(count - 1):
		var i := j + 1
		var sprite := _body_sprites[j]
		sprite.visible = true
		sprite.material = null
		sprite.position = _cell_center(body[i])
		sprite.texture = _body_texture(body, i, old_tail_cell)
		sprite.rotation = _body_rotation(body, i, old_tail_cell)

	for j in range(count - 1, _body_sprites.size()):
		_body_sprites[j].visible = false

	_neck_is_corner = count >= 2 and _is_corner(body, 1, old_tail_cell)
	if not _body_sprites.is_empty():
		var neck_center := Vector2(1.0, 0.5)
		if _neck_is_corner:
			var neck_next_dir := _next_dir(body, 1, old_tail_cell)
			var neck_axis := _corner_body_axis(body[0] - body[1], neck_next_dir)
			neck_center = Vector2(1.0, 0.5) if neck_axis == 0 else Vector2(0.5, 1.0)
		_neck_material.set_shader_parameter("center", neck_center)
		_neck_material.set_shader_parameter("cut", 0.5)
		_body_sprites[0].material = _neck_material

	# The tail cell can be a corner when the tail is retracting around a bend.
	# Its arm toward the vacated cell is cut away as the tail slides in.
	var last_sprite_index := count - 2
	_tail_is_corner = count >= 2 and _is_corner(body, count - 1, old_tail_cell)
	_neck_is_tail = last_sprite_index == 0
	if _tail_is_corner:
		var last_prev_dir := body[count - 2] - body[count - 1]
		var last_next_dir := _next_dir(body, count - 1, old_tail_cell)
		var cut_axis := _corner_body_axis(last_prev_dir, last_next_dir)
		if _neck_is_tail:
			_neck_material.set_shader_parameter("cut_axis", cut_axis)
		else:
			_tail_material.set_shader_parameter("cut_axis", cut_axis)
			_tail_material.set_shader_parameter("cut", 0.5)
			_body_sprites[last_sprite_index].material = _tail_material
	_apply_reveal(0.0)

	# The head glides from the previous head cell (now body[1]) to body[0].
	var old_head_cell: Vector2i = body[1] if count >= 2 else body[0]
	var tail_rot := _tail_rotation(body)

	if snap or not _has_pose:
		_head_from_pos = _cell_center(old_head_cell)
		_head_from_rot = _rotation(body[0] - old_head_cell)
		_tail_from_pos = _cell_center(new_tail_cell)
		_tail_from_rot = tail_rot
	else:
		_head_from_pos = _head_sprite.position
		_head_from_rot = _head_sprite.rotation
		_tail_from_pos = _tail_sprite.position
		_tail_from_rot = _tail_sprite.rotation

	_head_to_pos = _cell_center(body[0])
	_head_to_rot = _rotation(body[0] - old_head_cell)
	_tail_to_pos = _cell_center(new_tail_cell)
	_tail_to_rot = tail_rot

	_head_sprite.texture = HEAD_TEXTURE
	_head_sprite.visible = true
	_head_sprite.position = _head_from_pos
	_head_sprite.rotation = _head_from_rot

	_tail_sprite.texture = TAIL_TEXTURE
	_tail_sprite.visible = true
	_tail_sprite.position = _tail_from_pos
	_tail_sprite.rotation = _tail_from_rot

	_tail_cell = new_tail_cell
	_interpolation_progress = 1.0 if snap else 0.0
	_has_pose = true
	_apply_pose(_interpolation_progress)


func _apply_pose(progress: float) -> void:
	# The head finishes its quarter turn early in the tick so it is already
	# pointing down the new lane while it slides out of the corner cell.
	var head_turn := _smoothstep(minf(progress / 0.3, 1.0))
	# The tail keeps its old heading while it slides out of the vacated cell,
	# then swings into the new heading at the end of the tick. This keeps the
	# retracting tube aligned with the path segment it is still inside.
	var tail_turn := _smoothstep(clampf((progress - TAIL_TURN_START) / (1.0 - TAIL_TURN_START), 0.0, 1.0))

	_head_sprite.position = _head_from_pos.lerp(_head_to_pos, progress)
	_head_sprite.rotation = lerp_angle(_head_from_rot, _head_to_rot, head_turn)

	_tail_sprite.position = _tail_from_pos.lerp(_tail_to_pos, progress)
	_tail_sprite.rotation = lerp_angle(_tail_from_rot, _tail_to_rot, tail_turn)

	_apply_reveal(progress)


func _apply_reveal(progress: float) -> void:
	_neck_material.set_shader_parameter("reveal", progress)

	if _tail_is_corner:
		# The arm toward the vacated cell is only needed to bridge the gap
		# until the tail's flat end has slid above the elbow (progress 0.34).
		# After that the tail tube covers the corner and the arm is cut back
		# to the body-side bar, so nothing is left poking out when it swings.
		var cut := 0.5 if progress < 0.34 else 0.15
		if _neck_is_tail:
			_neck_material.set_shader_parameter("cut", cut)
		else:
			_tail_material.set_shader_parameter("cut", cut)


func _ensure_sprites() -> void:
	if _head_sprite == null:
		_head_sprite = _make_sprite(HEAD_TEXTURE)
		_head_sprite.z_index = 2

	if _tail_sprite == null:
		_tail_sprite = _make_sprite(TAIL_TEXTURE)
		_tail_sprite.z_index = 1

	if _neck_material == null:
		_neck_material = ShaderMaterial.new()
		_neck_material.shader = REVEAL_SHADER

	if _tail_material == null:
		_tail_material = ShaderMaterial.new()
		_tail_material.shader = REVEAL_SHADER
		_tail_material.set_shader_parameter("reveal", 1.0)


func _ensure_body_sprites(count: int) -> void:
	while _body_sprites.size() < count:
		var sprite := _make_sprite(STRAIGHT_TEXTURE)
		if _body_sprites.is_empty():
			# The piece directly behind the head is the neck corner.
			sprite.material = _neck_material
		_body_sprites.append(sprite)


func _make_sprite(texture: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = true
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	snake_view.add_child(sprite)
	return sprite


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * GameConstants.CELL_SIZE.x, cell.y * GameConstants.CELL_SIZE.y) + Vector2(GameConstants.CELL_SIZE) / 2.0


func _rotation(dir: Vector2i) -> float:
	if dir == Vector2i.ZERO:
		return 0.0
	return Vector2(dir).angle()


func _body_texture(body: Array[Vector2i], index: int, old_tail_cell: Vector2i) -> Texture2D:
	if _is_corner(body, index, old_tail_cell):
		return CORNER_TEXTURE
	return STRAIGHT_TEXTURE


func _body_rotation(body: Array[Vector2i], index: int, old_tail_cell: Vector2i) -> float:
	var prev_dir := body[index - 1] - body[index]
	var next_dir := _next_dir(body, index, old_tail_cell)
	if next_dir == Vector2i.ZERO:
		return _rotation(prev_dir)
	if prev_dir == -next_dir:
		return _rotation(next_dir)
	return _corner_rotation(prev_dir, next_dir)


func _is_corner(body: Array[Vector2i], index: int, old_tail_cell: Vector2i) -> bool:
	var prev_dir := body[index - 1] - body[index]
	var next_dir := _next_dir(body, index, old_tail_cell)
	if next_dir == Vector2i.ZERO:
		return false
	return prev_dir != -next_dir


func _next_dir(body: Array[Vector2i], index: int, old_tail_cell: Vector2i) -> Vector2i:
	if index + 1 < body.size():
		return body[index + 1] - body[index]
	# Last cell: while the tail retracts there is still a real cell behind it.
	if old_tail_cell != body[index]:
		return old_tail_cell - body[index]
	# Growing / static tail: continue straight away from the body.
	return body[index] - body[index - 1]


func _tail_rotation(body: Array[Vector2i]) -> float:
	if body.size() < 2:
		return 0.0
	return _rotation(body[body.size() - 2] - body[body.size() - 1])


func _corner_rotation(dir_a: Vector2i, dir_b: Vector2i) -> float:
	for quarters in range(4):
		var a := _rotate_cw(CORNER_OPEN_DIR_A, quarters)
		var b := _rotate_cw(CORNER_OPEN_DIR_B, quarters)
		if (a == dir_a and b == dir_b) or (a == dir_b and b == dir_a):
			return quarters * PI / 2.0
	return 0.0


# Returns 0 when `next_dir` maps to the sprite's local +X (right) edge, or 1
# when it maps to the local +Y (bottom) edge. Callers pass the edge they want
# as `next_dir`: the body-side edge for the neck, the vacated-cell arm for the
# tail cut.
func _corner_body_axis(prev_dir: Vector2i, next_dir: Vector2i) -> int:
	for quarters in range(4):
		var a := _rotate_cw(CORNER_OPEN_DIR_A, quarters)
		var b := _rotate_cw(CORNER_OPEN_DIR_B, quarters)
		if b == next_dir and a == prev_dir:
			return 0
		if a == next_dir and b == prev_dir:
			return 1
	return 0


func _rotate_cw(dir: Vector2i, quarters: int) -> Vector2i:
	var rotated := dir
	for _i in range(quarters):
		rotated = Vector2i(-rotated.y, rotated.x)
	return rotated


func _smoothstep(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.free()


func _color_for_animal(kind: StringName) -> Color:
	match kind:
		Animal.KIND_MOUSE:
			return Color(0.7, 0.7, 0.7)
		Animal.KIND_FROG:
			return Color(0.2, 0.8, 0.4)
		Animal.KIND_RABBIT:
			return Color(0.85, 0.75, 0.6)
		Animal.KIND_HOG:
			return Color(0.6, 0.35, 0.25)
	return Color(1, 1, 1)
