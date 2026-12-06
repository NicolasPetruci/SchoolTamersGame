class_name GrowthData
extends Resource

## Quanto cada energia aumenta a cada level up desta criatura. Cada criatura
## pode ter taxas diferentes (ex: uma criatura de mana cresce em mana, uma de
## ki cresce em ki, etc — o resto fica 0). Vida e Vigor por nivel sao iguais
## para toda especie e ficam no BalanceConfig (Story 3.5).
@export var mana_per_level: int = 0
@export var ki_per_level: int = 0
@export var usos_per_level: int = 0
@export var runas_per_level: int = 0
@export var bruxarias_per_level: int = 0
@export var feiticarias_per_level: int = 0
