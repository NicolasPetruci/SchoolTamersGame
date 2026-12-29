class_name StoryBeatData
extends Resource
## Beat da história (Story 4.4, AC 1): um momento marcado no calendário, em
## (dia, período). O id é o nome do arquivo em data/story/beats/ e é o que o save
## guarda (fired_beats). `title_key` e `text_key` são chaves do ui.csv, não texto,
## para o beat ser traduzido. `cutscene_id` fica reservado para o executor de
## cutscenes do Epic 10: nesta story ele só é guardado.

@export var id: StringName
@export var day: int = 1
@export var period: int = CalendarState.Period.MANHA
## Cena de data/story/cutscenes/; vazio = um diálogo com o título e o texto.
@export var cutscene_id: StringName
@export var title_key: String
@export var text_key: String
## Beats que precisam ter disparado antes deste. É a única condição por ora:
## flags de missão e de amizade chegam no Epic 6.
@export var requires_beats: Array[StringName] = []
## Lido pelo ScheduleGenerator da 4.5, que não sorteia aula em cima do beat.
@export var blocks_period: bool = false
## Com a luta perdida (StoryDirector.resolve_beat), o beat volta no dia seguinte,
## no mesmo período, em vez de se perder.
@export var retry_next_day: bool = false
## Além da data, o que o jogo precisa estar (StoryRules.CONDITIONS); vazio =
## nada. Se deixar de valer antes de o jogador ver, o beat sai da fila.
@export var condition: StringName = &""
