class_name Stat
extends Resource

@export var max_value: int = 0
@export var current_value: int = 0

func _init(p_max: int = 0, p_current: int = -1) -> void:
	max_value = p_max
	current_value = p_current if p_current >= 0 else p_max

func is_empty() -> bool:
	return current_value <= 0

func is_full() -> bool:
	return current_value >= max_value

func modify(amount: int) -> void:
	current_value = clampi(current_value + amount, 0, max_value)

func set_max(new_max: int, keep_ratio: bool = false) -> void:
	if keep_ratio and max_value > 0:
		var ratio := float(current_value) / float(max_value)
		max_value = new_max
		current_value = roundi(max_value * ratio)
	else:
		max_value = new_max
		current_value = mini(current_value, max_value)

## Usado em level up: aumenta o maximo e cura a mesma quantidade (nao muda proporcao).
func increase_max(amount: int) -> void:
	if amount == 0:
		return
	max_value += amount
	current_value += amount
