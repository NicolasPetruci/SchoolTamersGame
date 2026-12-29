class_name ItemData
extends Resource

const Loc := preload("res://common/loc.gd")

## Id estável do item, igual ao nome do arquivo em data/items/ (o validador
## confere). É o que vai para o save (Story 4.1): nunca o caminho do .tres.
@export var id: StringName = &""

@export var item_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var max_stack: int = 99


## O que a loja e a Bolsa mostram do item; o equipamento soma o bônus (Story 5.5).
func detail_text() -> String:
	return Loc.t(description)
