class_name CalendarState
extends Resource
## Estado salvo do calendário. Story 3.2: só o número do dia. A Story 4.2
## estendeu este mesmo estado com o período (manhã, tarde, noite), sem migrar
## o save: `period` é chave opcional, e save sem ela abre na manhã. A Story 4.3
## somou `last_exploration_day` (0 = nunca explorou), também opcional no save:
## sem ela, o jogador pode sair no primeiro dia.

enum Period { MANHA, TARDE, NOITE }

@export var day: int = 1
@export var period: int = Period.MANHA
@export var last_exploration_day: int = 0
