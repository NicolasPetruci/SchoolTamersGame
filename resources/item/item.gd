class_name ItemData
extends Resource

## Id estável do item, igual ao nome do arquivo em data/items/ (o validador
## confere). É o que vai para o save (Story 4.1): nunca o caminho do .tres.
@export var id: StringName = &""

@export var item_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var max_stack: int = 99
