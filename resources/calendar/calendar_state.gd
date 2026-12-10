class_name CalendarState
extends Resource
## Estado salvo do calendário. Story 3.2: só o número do dia. A Story 4.2
## estendeu este mesmo estado com o período (manhã, tarde, noite), sem migrar
## o save: `period` é chave opcional, e save sem ela abre na manhã. A Story 4.3
## somou `last_exploration_day` (0 = nunca explorou), também opcional no save:
## sem ela, o jogador pode sair no primeiro dia. A Story 4.4 somou
## `fired_beats`, `pending_beats` e `beat_retry_days` (beats da história), todos
## opcionais no save: sem eles, nenhum beat disparou nem está pendente.

enum Period { MANHA, TARDE, NOITE }

@export var day: int = 1
@export var period: int = Period.MANHA
@export var last_exploration_day: int = 0
## Beats que já dispararam (ids). O beat disparado não volta, a não ser pelo reagendamento.
@export var fired_beats: Array[StringName] = []
## Beats devidos fora da escola, esperando o aluno voltar ao hub.
@export var pending_beats: Array[StringName] = []
## Beat reagendado (retry_next_day): id -> dia em que volta a valer.
@export var beat_retry_days: Dictionary = {}
