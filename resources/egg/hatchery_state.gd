class_name HatcheryState
extends Resource
## Ovos e incubadoras do jogador (Story 3.2), estado salvo no PlayerData.

## Todos os ovos do jogador: na mão (incubator_type = -1) ou incubados.
@export var eggs: Array[EggState] = []
## CreatureType.Type das incubadoras alugadas (cada uma choca 1 ovo por vez).
@export var rented_incubators: Array[int] = []
## O roubo do Dia 24 (Story 10.4; quem mexe é o EggTheft): o que sumiu ("" =
## nada), a espécie, se já voltou e o ovo do jogador enquanto está fora.
@export var theft: StringName = &""
@export var theft_species: StringName = &""
@export var theft_returned: bool = false
@export var stolen: EggState
