extends "res://scenes/combat/combat.gd"
## Luta de teste sem arena nem turnos: fica parada ou, com `instant_outcome`,
## acaba dentro do próprio start_combat (o inimigo agiu primeiro e venceu).

## Outcome com que a luta acaba na hora; -1 = fica parada.
@export var instant_outcome := -1


func start_combat(_player_creatures: Array[CreatureData], _enemy_creatures: Array[CreatureData]) -> void:
	if instant_outcome >= 0:
		outcome = instant_outcome as Outcome
		finished.emit(outcome == Outcome.VITORIA)
