extends Node2D

const TILE_SOURCE_ID: int = 0

var world_seed: int = 0
var world_grid: WorldGrid
var snake: Snake
var next_direction: Vector2i = GridUtils.RIGHT

@onready var terrain_layer: TileMapLayer = $World/TerrainLayer
@onready var snake_view: Node2D = $Entities/SnakeView
@onready var camera: Camera2D = $Camera2D
@onready var game_tick: GameTick = $GameTick


func _ready() -> void:
	world_seed = int(Time.get_unix_time_from_system())
	world_grid = WorldGrid.new(world_seed)
	snake = Snake.new()
	snake.reset(Vector2i.ZERO, GridUtils.RIGHT, GameConstants.START_LENGTH)
	next_direction = snake.direction

	_setup_tileset()
	game_tick.ticked.connect(_on_ticked)
	game_tick.start()

	_sync_camera()
	_render_all()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_up"):
		_try_set_direction(GridUtils.UP)
	elif event.is_action_pressed("move_down"):
		_try_set_direction(GridUtils.DOWN)
	elif event.is_action_pressed("move_left"):
		_try_set_direction(GridUtils.LEFT)
	elif event.is_action_pressed("move_right"):
		_try_set_direction(GridUtils.RIGHT)


func _try_set_direction(dir: Vector2i) -> void:
	# Prevent reversing against the currently committed snake direction.
	if not GridUtils.is_reverse(dir, snake.direction):
		next_direction = dir


func _on_ticked(_tick_index: int) -> void:
	snake.set_direction(next_direction)
	snake.advance()
	next_direction = snake.direction

	_sync_camera()
	_render_all()


func _sync_camera() -> void:
	var head := snake.head()
	camera.position = Vector2(head.x * GameConstants.CELL_SIZE.x, head.y * GameConstants.CELL_SIZE.y) + Vector2(GameConstants.CELL_SIZE) / 2.0


func _render_all() -> void:
	_render_terrain()
	_render_snake()


func _render_terrain() -> void:
	terrain_layer.clear()
	var visible_rect := _get_visible_cell_rect()
	for y in range(visible_rect.position.y, visible_rect.end.y + 1):
		for x in range(visible_rect.position.x, visible_rect.end.x + 1):
			var cell := Vector2i(x, y)
			var tile_type := world_grid.get_tile(cell)
			terrain_layer.set_cell(cell, TILE_SOURCE_ID, _atlas_coords_for_tile(tile_type))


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
