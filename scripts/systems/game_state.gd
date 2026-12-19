class_name GameState
extends RefCounted

signal score_changed(score: int, length: int)
signal game_over(score: int, length: int)
signal game_won(score: int, length: int)
signal state_changed()

enum State {
	READY,
	PLAYING,
	WON,
	LOST,
}

var state: State = State.READY
var score: int = 0


func reset() -> void:
	state = State.PLAYING
	score = 0
	state_changed.emit()


func is_playing() -> bool:
	return state == State.PLAYING


func add_score(amount: int, snake_length: int) -> void:
	score += amount
	score_changed.emit(score, snake_length)


func win(snake_length: int) -> void:
	if state != State.PLAYING:
		return
	state = State.WON
	game_won.emit(score, snake_length)
	state_changed.emit()


func lose(snake_length: int) -> void:
	if state != State.PLAYING:
		return
	state = State.LOST
	game_over.emit(score, snake_length)
	state_changed.emit()
