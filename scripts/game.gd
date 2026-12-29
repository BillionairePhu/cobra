extends Node2D

@export var debug: bool = false

const LEVEL_GOALS := [6, 12, GameConstants.WIN_LENGTH]
# Map chunks farther than this (in chunks, per axis) from the snake's head are
# dropped each tick. They regenerate identically from the seed if revisited.
# 3 chunks = 48 cells, well beyond the view, despawn ring and rabbit awareness.
const CHUNK_UNLOAD_RADIUS := 3
var progress_path := "user://adventure.cfg"
var free_mode := false
const MICE_REQUIRED := 3
const FAST_SPEED := 1.5
var mouse_streak := 0
var fast := false
var level := 0

var world_seed: int = 0
var occupancy: Occupancy
var game_state: GameState
var next_direction: Vector2i = GridUtils.RIGHT
var paused := false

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
@onready var pause_overlay = $UI/PauseOverlay
@onready var end_game_sfx: AudioStreamPlayer = $EndGameSFX
@onready var on_turn_sfx: AudioStreamPlayer = $OnTurnSFX
@onready var bite_sfx: AudioStreamPlayer = $BiteSFX
@onready var hedgehog_bump_sfx: AudioStreamPlayer = $HedgehogBumpSFX


func _ready() -> void:
	occupancy = Occupancy.new()
	game_state = GameState.new()
	_update_camera_zoom()
	get_viewport().size_changed.connect(_on_viewport_size_changed)

	var progress := ConfigFile.new()
	var unlocked := 0
	if progress.load(progress_path) == OK:
		unlocked = clampi(int(progress.get_value("adventure", "unlocked", 0)), 0, LEVEL_GOALS.size() - 1)
	start_screen.setup_levels(LEVEL_GOALS.size(), unlocked)
	start_screen.mode_selected.connect(_select_mode)
	end_overlay.primary.pressed.connect(_continue_game)
	end_overlay.modes.pressed.connect(_return_to_modes)
	pause_overlay.resume.pressed.connect(_resume_game)
	pause_overlay.main_menu.pressed.connect(_return_to_main_menu)
	hud.speed_button.pressed.connect(_toggle_speed)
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

	var duration := snake.move_seconds
	_camera_progress = minf(_camera_progress + delta / duration, 1.0)
	camera.position = _camera_from.lerp(_camera_to, _camera_progress)


func _unhandled_input(event: InputEvent) -> void:
	if game_state.state == GameState.State.READY:
		start_screen.handle_input(event)
		return
	if event.is_action_pressed("restart"):
		_continue_game()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if paused or game_state.is_playing():
			_toggle_pause()
		elif event.is_action_pressed("ui_cancel"):
			_return_to_modes()
		return

	if not game_state.is_playing() or paused:
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_toggle_speed()
	elif event.is_action_pressed("move_up"):
		_try_set_direction(GridUtils.UP)
	elif event.is_action_pressed("move_down"):
		_try_set_direction(GridUtils.DOWN)
	elif event.is_action_pressed("move_left"):
		_try_set_direction(GridUtils.LEFT)
	elif event.is_action_pressed("move_right"):
		_try_set_direction(GridUtils.RIGHT)


func _return_to_modes() -> void:
	_teardown_current_game()
	start_screen.show_modes()


func _return_to_main_menu() -> void:
	_teardown_current_game()
	start_screen.show_main_menu()


func _teardown_current_game() -> void:
	game_tick.stop()
	paused = false
	end_game_sfx.stop()
	end_overlay.hide_overlay()
	pause_overlay.hide_overlay()
	game_state.state = GameState.State.READY
	hud.hide()
	snake.hide()
	animal_queue.hide()


func _select_mode(endless: bool, selected_level: int) -> void:
	free_mode = endless
	level = selected_level
	_start_new_game()


func _continue_game() -> void:
	if game_state.state == GameState.State.WON:
		level = (level + 1) % LEVEL_GOALS.size()
	_start_new_game()


func _start_new_game() -> void:
	paused = false
	mouse_streak = 0
	fast = false
	snake.move_seconds = GameConstants.TICK_SECONDS
	start_screen.hide()
	animal_queue.show()
	hud.show()
	snake.show()
	end_game_sfx.stop()
	on_turn_sfx.stop()
	world_seed = int(Time.get_unix_time_from_system())
	world.reset(world_seed, WorldConfig.for_level(level))

	snake.reset(Vector2i.ZERO, GridUtils.RIGHT, GameConstants.START_LENGTH)
	next_direction = snake.direction

	occupancy.clear()
	occupancy.set_snake(snake.body)
	animal_spawner.reset(world_seed, free_mode)
	if debug:
		animal_spawner.spawn_debug_animals(world.world_grid, occupancy, snake.head())

	game_state.reset()
	end_overlay.hide_overlay()
	pause_overlay.hide_overlay()
	_update_hud()

	game_tick.reset()
	_sync_camera(true)
	_render_all(true)
	game_tick.start()


# Pauses or resumes the tick clock. Pause is only offered while playing.
func _toggle_pause() -> void:
	if paused:
		_resume_game()
	elif game_state.is_playing():
		_pause_game()


func _pause_game() -> void:
	paused = true
	game_tick.pause()
	pause_overlay.show_overlay()
	_update_hud()


func _resume_game() -> void:
	paused = false
	pause_overlay.hide_overlay()
	game_tick.resume()
	_update_hud()


func _toggle_speed() -> void:
	if not free_mode or paused or not game_state.is_playing() or mouse_streak < MICE_REQUIRED:
		return
	fast = not fast
	snake.move_seconds = GameConstants.TICK_SECONDS / (FAST_SPEED if fast else 1.0)
	game_tick.set_interval(snake.move_seconds)
	_update_hud()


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
		snake.advance(false)
		snake.stop_halfway()
		occupancy.set_snake(snake.body)
		_sync_camera()
		_render_all()
		_trigger_game_over_delayed()
		return

	# 3) Animal collision (determines growth for this tick).
	var eaten_animal_id := occupancy.get_animal_id_at(next_head)
	var hit_animal: Animal = occupancy.get_animal(eaten_animal_id)
	if hit_animal is HedgehogAnimal:
		# Hedgehogs are spiky: the snake bounces off instead of eating them.
		_bounce_off_hedgehog(hit_animal as HedgehogAnimal)
		return
	var will_grow := eaten_animal_id != -1 or snake.pending_growth > 0

	# 4) Self collision (tail may vacate only if not growing this tick).
	if will_grow:
		if snake.occupies(next_head):
			snake.advance(will_grow)
			snake.stop_halfway()
			occupancy.set_snake(snake.body)
			_sync_camera()
			_render_all()
			_trigger_game_over_delayed()
			return
	else:
		if snake.occupies_except_tail(next_head):
			snake.advance(will_grow)
			snake.stop_halfway()
			occupancy.set_snake(snake.body)
			_sync_camera()
			_render_all()
			_trigger_game_over_delayed()
			return

	# 5) Consume prey.
	if eaten_animal_id != -1:
		# The bite adds one segment now. A rabbit keeps the tail in place
		# for one more move so the second segment follows the existing path.
		if hit_animal is RabbitAnimal:
			snake.queue_growth()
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
	animal_spawner.tick(world.world_grid, occupancy, _get_visible_cell_rect(), snake.head())
	world.world_grid.unload_far_chunks(GridUtils.cell_to_chunk(snake.head()), CHUNK_UNLOAD_RADIUS)

	# 9) Win check.
	if not free_mode and snake.length() >= LEVEL_GOALS[level]:
		_trigger_win()
		return

	_render_all()
	_update_hud()


func _bounce_off_hedgehog(hedgehog: HedgehogAnimal) -> void:
	hedgehog_bump_sfx.play()
	snake.play_dizzy(snake.move_seconds)
	hedgehog.hop()
	# The way the head was last travelling (it may differ from a fresh turn).
	var heading := snake.head() - snake.body[1]
	var behind := snake.cell_behind()
	var can_slide := not world.is_hazard(behind) \
			and occupancy.get_animal_id_at(behind) == -1 \
			and not snake.occupies(behind)
	if can_slide:
		snake.push_back()
		occupancy.set_snake(snake.body)
	else:
		snake.direction = heading
	next_direction = snake.direction

	_sync_camera()
	animal_spawner.tick(world.world_grid, occupancy, _get_visible_cell_rect(), snake.head())
	world.render_visible_area(_get_visible_cell_rect())
	animal_queue.render_animals(occupancy.get_animals())
	snake.sync(true)
	# Start drawn one cell forward (or partly, if it could not slide) so it
	# looks like it bumped the hedgehog and got knocked back.
	var push := Vector2(heading * GameConstants.CELL_SIZE)
	snake.recoil(push if can_slide else push * 0.4)
	_update_hud()


func _consume_animal(animal_id: int) -> void:
	if not occupancy.has_animal(animal_id):
		return
	if free_mode and mouse_streak < MICE_REQUIRED:
		var is_mouse := occupancy.get_animal(animal_id).kind == Animal.KIND_MOUSE
		mouse_streak = mouse_streak + 1 if is_mouse else 0
	occupancy.remove_animal(animal_id)
	bite_sfx.play()
	snake.play_eating_animation()
	game_state.add_score(1, snake.length() + 1)


func _trigger_game_over_delayed() -> void:
	game_tick.stop()
	snake.play_dizzy()
	await get_tree().create_timer(snake.move_seconds * 0.5).timeout
	_trigger_game_over()


func _trigger_game_over() -> void:
	game_tick.stop()
	game_state.lose(snake.length())
	end_game_sfx.play()
	end_overlay.show_result("You died", game_state.score, snake.length(), "Retry")
	_update_hud()


func _trigger_win() -> void:
	game_tick.stop()
	game_state.win(snake.length())
	var final_level := level == LEVEL_GOALS.size() - 1
	if not final_level and level + 1 > start_screen.unlocked:
		start_screen.unlocked = level + 1
		var progress := ConfigFile.new()
		progress.set_value("adventure", "unlocked", level + 1)
		if progress.save(progress_path) != OK:
			push_warning("Could not save Adventure progress.")
	var title := "Adventure complete!" if final_level else "Level %d complete!" % (level + 1)
	end_overlay.show_result(title, game_state.score, snake.length(), "Play again" if final_level else "Next level")
	_update_hud()
	_render_all()


func _update_hud() -> void:
	hud.speed_button.visible = free_mode and game_state.is_playing()
	hud.update_speed(mouse_streak, MICE_REQUIRED, fast, paused)
	hud.update_hud(game_state.score, snake.length(), 0 if free_mode else LEVEL_GOALS[level], level + 1)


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
