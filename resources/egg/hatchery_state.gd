class_name HatcheryState
extends Resource
## Ovos e incubadoras do jogador (Story 3.2), estado salvo no PlayerData.

## Todos os ovos do jogador: na mão (incubator_type = -1) ou incubados.
@export var eggs: Array[EggState] = []
## CreatureType.Type das incubadoras alugadas (cada uma choca 1 ovo por vez).
@export var rented_incubators: Array[int] = []
