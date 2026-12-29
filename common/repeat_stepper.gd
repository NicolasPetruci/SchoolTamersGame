extends RefCounted
## Passo por célula com repetição que acelera enquanto a direção fica apertada
## (Story 9.8). Entra por preload.

const FIRST_DELAY := 0.32
const START_INTERVAL := 0.14
const MIN_INTERVAL := 0.05
const SPEEDUP := 0.82

var _direction := Vector2i.ZERO
var _wait := 0.0
var _interval := START_INTERVAL


func reset() -> void:
	_direction = Vector2i.ZERO


## O passo a dar neste quadro (ZERO = nenhum).
func update(direction: Vector2i, delta: float) -> Vector2i:
	if direction != _direction:
		_direction = direction
		_wait = FIRST_DELAY
		_interval = START_INTERVAL
		return direction
	if direction == Vector2i.ZERO:
		return Vector2i.ZERO
	_wait -= delta
	if _wait > 0.0:
		return Vector2i.ZERO
	_wait = _interval
	_interval = maxf(MIN_INTERVAL, _interval * SPEEDUP)
	return direction
