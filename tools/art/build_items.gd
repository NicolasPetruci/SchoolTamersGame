extends SceneTree
## Grava os ícones dos objetos (Story 9.6) em assets/art/items/, a partir de
## item_drawings.gd. ATENÇÃO: rodar de novo SOBRESCREVE os PNGs, inclusive o
## editado à mão. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_items.gd
##   godot --headless --path . --import

const Drawings := preload("res://tools/art/item_drawings.gd")
const DIR := "res://assets/art/items/"


func _init() -> void:
	var all := Drawings.all()
	for file_name: String in all:
		all[file_name].call().save(DIR + file_name + ".png")
	quit()
