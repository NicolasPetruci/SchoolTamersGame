class_name SchoolEventData
extends Resource
## Evento da semana na escola (Story 4.5): cai em um período e dá um item ao
## aluno que participa. O id é o nome do arquivo em data/school_events/. Título e
## texto são chaves do ui.csv, como nos beats da história.

@export var id: StringName
@export var title_key: String
@export var text_key: String
@export var item_id: StringName
## Quantas unidades do item entram na bolsa ao participar (1 ou mais).
@export var item_amount: int = 1
