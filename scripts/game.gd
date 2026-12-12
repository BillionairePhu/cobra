extends Node2D

const TILE_SOURCE_ID: int = 0

var world_seed: int = 0
var world_grid: WorldGrid
var snake: Snake
var occupancy: Occupancy
var game_state: GameState
var next_direction: Vector2i = GridUtils.RIGHT
var _next_animal_id: int = 1

@onready var terrain_layer: TileMapLayer = $World/TerrainLayer
@onready var snake_view: Node2D = $Entities/SnakeView
@onready var animals_view: Node2D = $Entities/Animals
@onready var camera: Camera2D = $Camera2D
@onready var game_tick: GameTick = $GameTick
@onready var hud = $UI/HUD
@onready var end_overlay = $UI/EndOverlay


func _ready() -> void:
	world_grid = WorldGrid.new()
	snake = Snake.new()
	occupancy = Occupancy.new()
	game_state = GameState.new()

	_setup_tileset()
	game_tick.ticked.connect(_on_ticked)
	_start_new_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_start_new_game()
		return

	if not game_state.is_playing():
		return

	if event.is_action_pressed("move_up"):
		_try_set_direction(GridUtils.UP)
	elif event.is_action_pressed("move_down"):
		_try_set_direction(GridUtils.DOWN)
	elif event.is_action_pressed("move_left"):
		_try_set_direction(GridUtils.LEFT)
	elif event.is_action_pressed("move_right"):
		_try_set_direction(GridUtils.RIGHT)


func _start_new_game() -> void:
	world_seed = int(Time.get_unix_time_from_system())
	world_grid.clear()
	world_grid.world_seed = world_seed

	snake.reset(Vector2i.ZERO, GridUtils.RIGHT, GameConstants.START_LENGTH)
	next_direction = snake.direction

	occupancy.clear()
	occupancy.set_snake(snake.body)
	_next_animal_id = 1
	_spawn_test_animals()

	game_state.reset()
	end_overlay.hide_overlay()
	_update_hud()

	game_tick.reset()
	_sync_camera()
	_render_all()
	game_tick.start()


func _try_set_direction(dir: Vector2i) -> void:
	# Prevent reversing against the currently committed snake direction.
	if not GridUtils.is_reverse(dir, snake.direction):
		next_direction = dir


func _on_ticked(_tick_index: int) -> void:
	if not game_state.is_playing():
		return

	# 1) Read buffered input direction.
	snake.set_direction(next_direction)
	var next_head := snake.next_head()

	# 2) Hazard collision.
	if world_grid.is_hazard(next_head):
		_trigger_game_over()
		return

	# 3) Animal collision (determines growth for this tick).
	var eaten_animal_id := occupancy.get_animal_id_at(next_head)
	var will_grow := eaten_animal_id != -1 or snake.pending_growth > 0

	# 4) Self collision (tail may vacate only if not growing this tick).
	if will_grow:
		if snake.occupies(next_head):
			_trigger_game_over()
			return
	else:
		if snake.occupies_except_tail(next_head):
			_trigger_game_over()
			return

	# 5) Consume prey.
	if eaten_animal_id != -1:
		_consume_animal(eaten_animal_id)

	# 6) Advance snake.
	snake.advance(eaten_animal_id != -1)
	next_direction = snake.direction

	# 7) Update occupancy.
	occupancy.set_snake(snake.body)

	# 8) Win check.
	if snake.length() >= GameConstants.WIN_LENGTH:
		_trigger_win()
		return

	_sync_camera()
	_render_all()
	_update_hud()


func _consume_animal(animal_id: int) -> void:
	if not occupancy.has_animal(animal_id):
		return
	occupancy.remove_animal(animal_id)
	game_state.add_score(1, snake.length() + 1)


func _spawn_test_animals() -> void:
	# Temporary Phase 5 test prey: static mice placed near start.
	# Replaced by AnimalSpawner in Phase 6.
	var offsets: Array[Vector2i] = [
		Vector2i(3, 0),
		Vector2i(5, -2),
		Vector2i(-4, 3),
		Vector2i(6, 4),
		Vector2i(-3, -5),
		Vector2i(2, 6),
		Vector2i(-6, -1),
		Vector2i(8, 1),
	]
	for offset: Vector2i in offsets:
		var cell: Vector2i = snake.head() + offset
		if world_grid.is_hazard(cell) or not occupancy.is_free(cell):
			continue
		var animal := Animal.new()
		animal.id = _next_animal_id
		_next_animal_id += 1
		animal.kind = &"mouse"
		animal.cells = [cell]
		animal.head = cell
		occupancy.add_animal(animal)


func _trigger_game_over() -> void:
	game_tick.stop()
	game_state.lose(snake.length())
	end_overlay.show_result("You died", game_state.score, snake.length())
	_update_hud()


func _trigger_win() -> void:
	game_tick.stop()
	game_state.win(snake.length())
	end_overlay.show_result("You win!", game_state.score, snake.length())
	_update_hud()
	_sync_camera()
	_render_all()


func _update_hud() -> void:
	hud.update_hud(game_state.score, snake.length(), GameConstants.WIN_LENGTH)


func _sync_camera() -> void:
	var head_pos := snake.head()
	camera.position = Vector2(head_pos.x * GameConstants.CELL_SIZE.x, head_pos.y * GameConstants.CELL_SIZE.y) + Vector2(GameConstants.CELL_SIZE) / 2.0


func _render_all() -> void:
	_render_terrain()
	_render_animals()
	_render_snake()


func _render_terrain() -> void:
	terrain_layer.clear()
	var visible_rect := _get_visible_cell_rect()
	for y in range(visible_rect.position.y, visible_rect.end.y + 1):
		for x in range(visible_rect.position.x, visible_rect.end.x + 1):
			var cell := Vector2i(x, y)
			var tile_type := world_grid.get_tile(cell)
			terrain_layer.set_cell(cell, TILE_SOURCE_ID, _atlas_coords_for_tile(tile_type))


func _render_animals() -> void:
	for child in animals_view.get_children():
		child.queue_free()

	for animal: Animal in occupancy.get_animals():
		for cell: Vector2i in animal.cells:
			var rect := ColorRect.new()
			rect.size = Vector2(GameConstants.CELL_SIZE)
			rect.position = Vector2(cell.x * GameConstants.CELL_SIZE.x, cell.y * GameConstants.CELL_SIZE.y)
			rect.color = _color_for_animal(animal.kind)
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			animals_view.add_child(rect)


func _render_snake() -> void:
	for child in snake_view.get_children():
		child.queue_free()

	for i in range(snake.body.size()):
		var segment: Vector2i = snake.body[i]
		var rect := ColorRect.new()
		rect.size = Vector2(GameConstants.CELL_SIZE)
		rect.position = Vector2(segment.x * GameConstants.CELL_SIZE.x, segment.y * GameConstants.CELL_SIZE.y)
		rect.color = Color(0.2, 0.85, 0.3) if i == 0 else Color(0.15, 0.65, 0.2)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		snake_view.add_child(rect)


func _get_visible_cell_rect() -> Rect2i:
	var viewport_size := get_viewport_rect().size
	var half := viewport_size / 2.0
	var top_left_world := camera.position - half
	var bottom_right_world := camera.position + half
	var margin := 2

	var min_cell := Vector2i(
		floori(top_left_world.x / GameConstants.CELL_SIZE.x) - margin,
		floori(top_left_world.y / GameConstants.CELL_SIZE.y) - margin
	)
	var max_cell := Vector2i(
		floori(bottom_right_world.x / GameConstants.CELL_SIZE.x) + margin,
		floori(bottom_right_world.y / GameConstants.CELL_SIZE.y) + margin
	)
	return Rect2i(min_cell, max_cell - min_cell)


func _setup_tileset() -> void:
	var image := Image.create(GameConstants.CELL_SIZE.x * 4, GameConstants.CELL_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.36, 0.62, 0.28, 1.0)) # grass
	image.fill_rect(Rect2i(GameConstants.CELL_SIZE.x, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.18, 0.45, 0.18, 1.0)) # bush
	image.fill_rect(Rect2i(GameConstants.CELL_SIZE.x * 2, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.45, 0.45, 0.48, 1.0)) # rock
	image.fill_rect(Rect2i(GameConstants.CELL_SIZE.x * 3, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.22, 0.42, 0.82, 1.0)) # pond

	var texture := ImageTexture.create_from_image(image)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = GameConstants.CELL_SIZE
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	source.create_tile(Vector2i(2, 0))
	source.create_tile(Vector2i(3, 0))

	var tileset := TileSet.new()
	tileset.tile_size = GameConstants.CELL_SIZE
	tileset.add_source(source, TILE_SOURCE_ID)
	terrain_layer.tile_set = tileset


func _atlas_coords_for_tile(tile_type: GridTypes.TileType) -> Vector2i:
	match tile_type:
		GridTypes.TileType.GRASS:
			return Vector2i(0, 0)
		GridTypes.TileType.BUSH:
			return Vector2i(1, 0)
		GridTypes.TileType.ROCK:
			return Vector2i(2, 0)
		GridTypes.TileType.POND:
			return Vector2i(3, 0)
	return Vector2i(0, 0)


func _color_for_animal(kind: StringName) -> Color:
	match kind:
		&"mouse":
			return Color(0.7, 0.7, 0.7)
		&"frog":
			return Color(0.2, 0.8, 0.4)
		&"rabbit":
			return Color(0.85, 0.75, 0.6)
		&"hog":
			return Color(0.6, 0.35, 0.25)
	return Color(1, 1, 1)
