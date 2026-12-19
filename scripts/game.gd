extends Node2D

var world_seed: int = 0
var occupancy: Occupancy
var game_state: GameState
var next_direction: Vector2i = GridUtils.RIGHT

var _camera_from: Vector2 = Vector2.ZERO
var _camera_to: Vector2 = Vector2.ZERO
var _camera_progress: float = 1.0

@onready var world: World = $World
@onready var animal_queue: AnimalQueue = $Entities/AnimalQueue
@onready var snake: Snake = $Entities/Snake
@onready var camera: Camera2D = $Camera2D
@onready var game_tick: GameTick = $GameTick
@onready var animal_spawner: AnimalSpawner = $AnimalSpawner
@onready var hud = $UI/HUD
@onready var start_screen = $UI/StartScreen
@onready var end_overlay = $UI/EndOverlay
@onready var end_game_sfx: AudioStreamPlayer = $EndGameSFX
@onready var on_turn_sfx: AudioStreamPlayer = $OnTurnSFX


func _ready() -> void:
	occupancy = Occupancy.new()
	game_state = GameState.new()
	_update_camera_zoom()
	get_viewport().size_changed.connect(_on_viewport_size_changed)

	start_screen.start_requested.connect(_start_new_game)
	hud.hide()
	snake.hide()
	world.reset(int(Time.get_unix_time_from_system()))
	world.render_visible_area(_get_visible_cell_rect())


func _on_viewport_size_changed() -> void:
	_update_camera_zoom()
	if game_state.state == GameState.State.READY:
		world.render_visible_area(_get_visible_cell_rect())
		return
	_render_all()


# Zooms the camera so the view shows about VISIBLE_CELLS cells on the
# limiting axis (the other axis shows a little more on wide/tall windows).
func _update_camera_zoom() -> void:
	var target := Vector2(GameConstants.VISIBLE_CELLS * GameConstants.CELL_SIZE)
	if target.x <= 0.0 or target.y <= 0.0:
		return
	var viewport_size := get_viewport_rect().size
	var zoom_value := minf(viewport_size.x / target.x, viewport_size.y / target.y)
	camera.zoom = Vector2(zoom_value, zoom_value)


func _process(delta: float) -> void:
	if _camera_progress >= 1.0:
		return

	var duration := maxf(GameConstants.TICK_SECONDS, 0.001)
	_camera_progress = minf(_camera_progress + delta / duration, 1.0)
	camera.position = _camera_from.lerp(_camera_to, _camera_progress)


func _unhandled_input(event: InputEvent) -> void:
	if game_state.state == GameState.State.READY:
		if event.is_action_pressed("ui_accept"):
			_start_new_game()
		return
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
	start_screen.hide()
	hud.show()
	snake.show()
	end_game_sfx.stop()
	on_turn_sfx.stop()
	world_seed = int(Time.get_unix_time_from_system())
	world.reset(world_seed)

	snake.reset(Vector2i.ZERO, GridUtils.RIGHT, GameConstants.START_LENGTH)
	next_direction = snake.direction

	occupancy.clear()
	occupancy.set_snake(snake.body)
	animal_spawner.reset(world_seed)

	game_state.reset()
	end_overlay.hide_overlay()
	_update_hud()

	game_tick.reset()
	_sync_camera(true)
	_render_all(true)
	game_tick.start()


func _try_set_direction(dir: Vector2i) -> void:
	# Prevent reversing against the currently committed snake direction.
	if not GridUtils.is_reverse(dir, snake.direction):
		next_direction = dir


func _on_ticked(_tick_index: int) -> void:
	if not game_state.is_playing():
		return

	# 1) Read buffered input direction.
	var previous_direction := snake.direction
	snake.set_direction(next_direction)
	var next_head := snake.next_head()

	# 2) Hazard collision.
	if world.is_hazard(next_head):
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
	if snake.direction != previous_direction:
		on_turn_sfx.play()
	next_direction = snake.direction

	# 7) Update occupancy.
	occupancy.set_snake(snake.body)

	# 8) Animal movement + spawning/despawning.
	_sync_camera()
	animal_spawner.tick(world.world_grid, occupancy, _get_visible_cell_rect())

	# 9) Win check.
	if snake.length() >= GameConstants.WIN_LENGTH:
		_trigger_win()
		return

	_render_all()
	_update_hud()


func _consume_animal(animal_id: int) -> void:
	if not occupancy.has_animal(animal_id):
		return
	occupancy.remove_animal(animal_id)
	game_state.add_score(1, snake.length() + 1)


func _trigger_game_over() -> void:
	game_tick.stop()
	game_state.lose(snake.length())
	end_game_sfx.play()
	end_overlay.show_result("You died", game_state.score, snake.length())
	_update_hud()


func _trigger_win() -> void:
	game_tick.stop()
	game_state.win(snake.length())
	end_overlay.show_result("You win!", game_state.score, snake.length())
	_update_hud()
	_render_all()


func _update_hud() -> void:
	hud.update_hud(game_state.score, snake.length(), GameConstants.WIN_LENGTH)


func _sync_camera(snap: bool = false) -> void:
	var head_pos := snake.head()
	var target := Vector2(head_pos.x * GameConstants.CELL_SIZE.x, head_pos.y * GameConstants.CELL_SIZE.y) + Vector2(GameConstants.CELL_SIZE) / 2.0

	if snap:
		camera.position = target
		_camera_from = target
		_camera_to = target
		_camera_progress = 1.0
		return

	_camera_from = camera.position
	_camera_to = target
	_camera_progress = 0.0


func _render_all(snap: bool = false) -> void:
	world.render_visible_area(_get_visible_cell_rect())
	animal_queue.render_animals(occupancy.get_animals())
	snake.sync(snap)


func _get_visible_cell_rect() -> Rect2i:
	var half := get_viewport_rect().size / (2.0 * camera.zoom)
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
