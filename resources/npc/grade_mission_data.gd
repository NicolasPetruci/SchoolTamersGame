extends Resource
## Missão de grau de um NPC (Story 6.3, FR49): o que o aluno faz para passar do
## nível `level` ao seguinte. Mora dentro do .tres do NPC (NpcData.grade_missions);
## as falas ficam no .dialogue dele, nos cues g<level>_pedido, _espera e _feito.
## Entra por preload.

## Valor novo sempre no fim (salvo como int no .tres).
enum Kind { PRESENTE, PEGAR, LUTAR, TEMPO }

## Nível de partida: a missão aparece com os pontos travados neste nível.
@export var level: int = 1
@export var kind: Kind = Kind.TEMPO
## Chave do resumo que o Caderno mostra (ui.csv).
@export var summary_key: String = ""

@export_group("Presente")
@export var item_id: StringName = &""
@export var amount: int = 1

@export_group("Pegar algo")
## Mapa do objeto (NpcData.MAP_SCHOOL ou id de região).
@export var map_id: StringName = &""
@export var cell: Vector2i = Vector2i.ZERO
## Chave do nome do objeto (ui.csv). Ele não vira item da mochila.
@export var object_name_key: String = ""

@export_group("Lutar")
@export var species_id: StringName = &""
@export var species_level: int = 1
@export var team_size: int = 1
