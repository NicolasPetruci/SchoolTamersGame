class_name Dice
extends RefCounted

static func roll(sides: int) -> int:
	return randi() % sides + 1
