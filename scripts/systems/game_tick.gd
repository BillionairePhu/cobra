class_name GameTick
extends Node

signal ticked(tick_index: int)

@export var autostart: bool = false

var tick_index: int = 0

@onready var _timer: Timer = $Timer


func _ready() -> void:
	_timer.wait_time = GameConstants.TICK_SECONDS
	_timer.one_shot = false
	if autostart:
		start()


func start() -> void:
	_timer.wait_time = GameConstants.TICK_SECONDS
	_timer.paused = false
	_timer.start()


func set_interval(seconds: float) -> void:
	# Keep the current move at the same fraction when switching speeds.
	var remaining := _timer.time_left / _timer.wait_time
	if remaining > 0.0:
		_timer.start(seconds * remaining)
	_timer.wait_time = seconds


func pause() -> void:
	_timer.paused = true


func resume() -> void:
	_timer.paused = false


func stop() -> void:
	_timer.stop()


func reset() -> void:
	stop()
	tick_index = 0


func is_running() -> bool:
	return not _timer.is_stopped() and not _timer.paused


func _on_timeout() -> void:
	tick_index += 1
	ticked.emit(tick_index)
