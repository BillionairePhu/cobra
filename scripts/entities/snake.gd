class_name Snake
extends RefCounted

var body: Array[Vector2i] = []  # index 0 = head
var direction: Vector2i = GridUtils.RIGHT
var pending_growth: int = 0
var alive: bool = true


func reset(start_pos: Vector2i, start_dir: Vector2i = GridUtils.RIGHT, length: int = GameConstants.START_LENGTH) -> void:
	body.clear()
	direction = start_dir if GridUtils.is_cardinal(start_dir) else GridUtils.RIGHT
	pending_growth = 0
	alive = true

	var safe_length: int = maxi(length, 2)
	for i in range(safe_length):
		body.append(start_pos - direction * i)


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
