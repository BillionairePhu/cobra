class_name Snake
extends Node2D

# --- Model -----------------------------------------------------------------

var body: Array[Vector2i] = []  # index 0 = head
var direction: Vector2i = GridUtils.RIGHT
var pending_growth: int = 0
var alive: bool = true


func reset(start_pos: Vector2i, start_dir: Vector2i = GridUtils.RIGHT, start_length: int = GameConstants.START_LENGTH) -> void:
	body.clear()
	direction = start_dir if GridUtils.is_cardinal(start_dir) else GridUtils.RIGHT
	pending_growth = 0
	alive = true

	var safe_length: int = maxi(start_length, 2)
	for i in range(safe_length):
		body.append(start_pos - direction * i)

	_trail.clear()
	_behind = tail() - direction
	_last_tail = tail()
	_progress = 1.0
	max_progress = 1.0
	if _recoil_tween != null:
		_recoil_tween.kill()
	if _eating_tween != null:
		_eating_tween.kill()
	if _dizzy_tween != null:
		_dizzy_tween.kill()
	var mat := material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("head_tex", normal_head_tex)
	position = Vector2.ZERO
	stop_dizzy()


func head() -> Vector2i:
	return body[0]


func tail() -> Vector2i:
	return body[body.size() - 1]


func length() -> int:
	return body.size()


func next_head() -> Vector2i:
	return head() + direction


func set_direction(next: Vector2i) -> bool:
	if not GridUtils.is_cardinal(next):
		return false
	if GridUtils.is_reverse(next, direction):
		return false
	direction = next
	return true


func queue_growth(amount: int = 1) -> void:
	pending_growth += maxi(amount, 0)


func advance(will_grow: bool = false) -> void:
	if not alive or body.is_empty():
		return

	if will_grow:
		pending_growth += 1

	var new_head := next_head()
	body.insert(0, new_head)

	if pending_growth > 0:
		pending_growth -= 1
	else:
		body.pop_back()


# The cell the tail would slide into if the snake were pushed backwards.
func cell_behind() -> Vector2i:
	return _behind


# Slides the whole snake one cell back along its own path (used when it
# bumps into a hedgehog). Keeps the current direction.
func push_back() -> void:
	if body.size() < 2:
		return
	body.pop_front()
	body.append(_behind)
	_behind = tail() + (tail() - body[body.size() - 2])
	_last_tail = tail()
	# Face the way the new head actually points, so the next step can never
	# turn straight back into the neck.
	direction = head() - body[1]


# Visual recoil: draw the snake where it was and ease it back to its cells.
func recoil(from_offset: Vector2) -> void:
	if _recoil_tween != null:
		_recoil_tween.kill()
	position = from_offset
	_recoil_tween = create_tween()
	_recoil_tween.tween_property(self, "position", Vector2.ZERO, RECOIL_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func occupies(cell: Vector2i) -> bool:
	return body.has(cell)


func occupies_except_tail(cell: Vector2i) -> bool:
	for i in range(body.size() - 1):
		if body[i] == cell:
			return true
	return false


func hits_self(cell: Vector2i) -> bool:
	return occupies_except_tail(cell)


func segments() -> Array[Vector2i]:
	return body.duplicate()


# --- Rendering -------------------------------------------------------------

const BEND_STEPS := 16
const RECOIL_SECONDS := 0.3
var _recoil_tween: Tween
var _trail: Array[Vector2i] = []
var _behind: Vector2i
var _last_tail: Vector2i
var _progress := 1.0
var max_progress := 1.0
var move_seconds := GameConstants.TICK_SECONDS
var _growing := false

var normal_head_tex: Texture2D = preload("res://assets/sprites/snake/snake_head.png")
var eating_tex_1: Texture2D = preload("res://assets/sprites/snake/snake_head_eating_1.png")
var eating_tex_2: Texture2D = preload("res://assets/sprites/snake/snake_head_eating_2.png")
var _eating_tween: Tween

@onready var dizzy_effect: AnimatedSprite2D = $DizzyEffect


func play_eating_animation() -> void:
	if _eating_tween != null and _eating_tween.is_running():
		_eating_tween.kill()
	var mat := material as ShaderMaterial
	if mat == null:
		return
	var half_tick := move_seconds * 0.5
	mat.set_shader_parameter("head_tex", eating_tex_1)
	_eating_tween = create_tween()
	_eating_tween.tween_callback(func(): mat.set_shader_parameter("head_tex", eating_tex_2)).set_delay(half_tick * 0.5)
	_eating_tween.tween_callback(func(): mat.set_shader_parameter("head_tex", normal_head_tex)).set_delay(half_tick)


var _dizzy_tween: Tween

func play_dizzy(duration: float = -1.0) -> void:
	if _dizzy_tween != null and _dizzy_tween.is_running():
		_dizzy_tween.kill()
	if dizzy_effect != null:
		var head_center := Vector2(head() * GameConstants.CELL_SIZE) + Vector2(GameConstants.CELL_SIZE) / 2.0
		dizzy_effect.position = head_center - position + Vector2(0, -2)
		dizzy_effect.visible = true
		dizzy_effect.play("stun-in")

	_dizzy_tween = create_tween()
	_dizzy_tween.tween_callback(func():
		if dizzy_effect != null and dizzy_effect.animation == "stun-in":
			dizzy_effect.play("stun")
	).set_delay(0.3)

	if duration > 0:
		_dizzy_tween.tween_callback(func():
			if dizzy_effect != null:
				dizzy_effect.play("stun-out")
		).set_delay(duration)
		_dizzy_tween.tween_callback(func():
			stop_dizzy()
		).set_delay(duration + 0.54)


func stop_dizzy() -> void:
	if dizzy_effect != null:
		dizzy_effect.stop()
		dizzy_effect.visible = false


func stop_halfway() -> void:
	max_progress = 0.5


func sync(snap: bool = false) -> void:
	# Keep the vacated cell and its incoming direction until the tip clears it.
	var previous_tail := _last_tail
	_last_tail = tail()
	_growing = snap or previous_tail == tail()
	_trail = body.duplicate()
	if not _growing:
		_trail.append(previous_tail)
	_trail.append(_behind)
	if not _growing:
		_behind = previous_tail
	_progress = 1.0 if snap else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _progress < max_progress:
		_progress = minf(max_progress, _progress + delta / move_seconds)
		queue_redraw()

	if dizzy_effect != null and dizzy_effect.visible and not _trail.is_empty():
		var prev_cell := Vector2(_trail[1] if _trail.size() > 1 else _trail[0]) + Vector2(0.5, 0.5)
		var curr_cell := Vector2(_trail[0]) + Vector2(0.5, 0.5)
		var head_center := prev_cell.lerp(curr_cell, _progress) * Vector2(GameConstants.CELL_SIZE)
		dizzy_effect.position = head_center + Vector2(0, -2)


# A cross-section of the skin, measured in cells from the nose.
func _section(points: PackedVector2Array, uvs: PackedVector2Array, center: Vector2,
		back: Vector2, distance: float) -> void:
	var side := back.orthogonal() * 0.5
	points.append((center - side) * Vector2(GameConstants.CELL_SIZE))
	points.append((center + side) * Vector2(GameConstants.CELL_SIZE))
	uvs.append(Vector2(distance, 0))
	uvs.append(Vector2(distance, 1))


func _draw() -> void:
	if _trail.is_empty():
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var curve_data := PackedColorArray()
	var start := 1.0 - _progress
	var span := float(_trail.size() - 2)
	# Stop the path at the tail's wide end. The taper follows its tangent
	# instead of wrapping the last cell around a corner.
	var tail_base := span - 1.0 if _growing else span - 1.0 - _progress
	# A two-cell snake normally has no body between its head and tail.
	# Borrow length from both ends to reveal the bend during a turn.
	var cap_length := 1.0
	if body.size() == 2 and not _growing and _trail[0] - _trail[1] != _trail[1] - _trail[2]:
		var extension := _progress * (1.0 - _progress)
		start -= extension
		tail_base += extension
		cap_length -= extension
	var skin_length := 2.0 + tail_base - start
	(material as ShaderMaterial).set_shader_parameter("skin_length", skin_length)
	var tail_pos := Vector2.ZERO
	var tail_back := Vector2.ZERO

	# Walk from neck to tail base. Each cell joins two edge midpoints with
	# a straight line or a tangent quarter circle of radius half a cell.
	for i in range(1, _trail.size() - 1):
		var a := maxf(0.0, start - (i - 1))
		var b := minf(1.0, tail_base - (i - 1))
		# At length two, head and tail share a single cross-section.
		if a >= 1.0 or b < a or (b == a and not points.is_empty()):
			continue
		var cell := Vector2(_trail[i]) + Vector2(0.5, 0.5)
		var incoming := Vector2(_trail[i] - _trail[i - 1])
		var outgoing := Vector2(_trail[i + 1] - _trail[i])
		var bend := incoming.angle_to(outgoing)
		var steps := 1 if incoming == outgoing else BEND_STEPS
		for j in range(steps + 1):
			if b == a and j > 0:
				break
			# Duplicate the shared edge so each bend has its own texture coordinates.
			if j == 0 and not points.is_empty() and steps == 1:
				continue
			var t := lerpf(a, b, float(j) / steps)
			var back := incoming.rotated(bend * t)
			var pos := cell + incoming * (t - 0.5)
			if steps > 1:
				pos = cell + (outgoing - incoming - outgoing.rotated(bend * t)) * 0.5
			tail_pos = pos
			tail_back = back
			if points.is_empty():
				_section(points, uvs, pos - back * cap_length, back, 0.0)
				curve_data.append_array(PackedColorArray([Color.BLACK, Color.BLACK]))
			_section(points, uvs, pos, back, float(i) + t - start)
			for k in range(points.size() - 2, points.size()):
				if steps == 1:
					curve_data.append(Color.BLACK)
					continue
				# The 32px curve artwork is centered in its cell (16/32).
				var local := points[k] / Vector2(GameConstants.CELL_SIZE) - cell
				var uv := Vector2(-local.dot(incoming), local.dot(outgoing)) + Vector2(0.5, 0.5)
				var weight := smoothstep(0.0, 0.2, minf(t, 1.0 - t))
				curve_data.append(Color(uv.x, uv.y, weight))

	_section(points, uvs, tail_pos + tail_back * cap_length, tail_back, skin_length)
	curve_data.append_array(PackedColorArray([Color.BLACK, Color.BLACK]))
	var indices := PackedInt32Array()
	for k in range(0, points.size() - 2, 2):
		indices.append_array(PackedInt32Array([k, k + 1, k + 2, k + 2, k + 1, k + 3]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices,
			points, curve_data, uvs)
