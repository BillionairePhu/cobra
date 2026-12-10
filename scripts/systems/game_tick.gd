class_name GameTick
extends Node

signal ticked(tick_index: int)

@export var tick_seconds: float = GameConstants.TICK_SECONDS
@export var autostart: bool = false

var tick_index: int = 0
var _timer: Timer


func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = tick_seconds
	_timer.one_shot = false
	_timer.timeout.connect(_on_timeout)
	add_child(_timer)
	if autostart:
		start()


func start() -> void:
	_timer.wait_time = tick_seconds
	_timer.paused = false
	_timer.start()


func pause() -> void:
	if _timer != null:
		_timer.paused = true


func resume() -> void:
	if _timer != null:
		_timer.paused = false


func stop() -> void:
	if _timer != null:
		_timer.stop()


func reset() -> void:
	stop()
	tick_index = 0


func is_running() -> bool:
	return _timer != null and not _timer.is_stopped() and not _timer.paused


func _on_timeout() -> void:
	tick_index += 1
	ticked.emit(tick_index)
