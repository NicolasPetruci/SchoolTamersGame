class_name CalendarState
extends Resource
## Estado salvo do calendário. Story 3.2: só o número do dia. A Story 4.2
## estendeu este mesmo estado com o período (manhã, tarde, noite), sem migrar
## o save: `period` é chave opcional, e save sem ela abre na manhã. A Story 4.3
## somou `last_exploration_day` (0 = nunca explorou), também opcional no save:
## sem ela, o jogador pode sair no primeiro dia. A Story 4.4 somou
## `fired_beats`, `pending_beats` e `beat_retry_days` (beats da história), todos
## opcionais no save: sem eles, nenhum beat disparou nem está pendente. A Story
## 4.5 somou a grade da semana (`schedule_week`, `lessons`, `seen_disciplines`,
## `week_event`), também opcionais no save: sem eles, a semana atual ainda não
## tem grade e o jogo gera uma ao abrir o hub. A Story 4.6 somou as advertências
## (`warnings`, `warnings_seen`, `detention_until`, `detention_announced`), também
## opcionais no save: sem elas, 0 advertências e nenhuma punição. A Story 5.7
## somou `region_warnings_seen`, também opcional: sem ela, nenhum aviso de região
## foi visto.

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
## Semana da grade guardada em `lessons` (0 = ainda sem grade).
@export var schedule_week: int = 0
## As aulas da semana, ordenadas por (dia, período).
@export var lessons: Array[ScheduledLesson] = []
## Disciplinas de quiz de XP já sorteadas neste ciclo; esvazia quando todas passam.
@export var seen_disciplines: Array[StringName] = []
## O evento da semana; nulo se não coube nenhum.
@export var week_event: ScheduledEvent = null
## Advertências do ano letivo (0 a `warnings_limit`). Trava no limite durante a punição.
@export var warnings: int = 0
## Quantas advertências o hub já contou ao jogador (para avisar só das novas).
@export var warnings_seen: int = 0
## Último dia da punição (0 = nenhuma). Com `day` acima dele, falta o jogador escolher a criatura.
@export var detention_until: int = 0
## O hub já explicou a punição ao jogador.
@export var detention_announced: bool = false
## Aviso de fechamento já visto (Story 5.7): id da região -> o menor já fechado
## pelo jogador (7, 3 ou 1).
@export var region_warnings_seen: Dictionary = {}
