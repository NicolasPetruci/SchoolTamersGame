class_name GrowthData
extends Resource

## Quanto vida/vigor/cada energia aumenta a cada level up desta criatura.
## Cada criatura pode ter taxas diferentes (ex: uma criatura de mana cresce
## em mana, uma de ki cresce em ki, etc — o resto fica 0).
@export var vida_per_level: int = 2
@export var vigor_per_level: int = 1
@export var mana_per_level: int = 0
@export var ki_per_level: int = 0
@export var usos_per_level: int = 0
@export var runas_per_level: int = 0
@export var bruxarias_per_level: int = 0
@export var feiticarias_per_level: int = 0
