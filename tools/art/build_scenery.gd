extends SceneTree
## Grava o cenário em pixel art (Story 9.3): chão, transições e objetos da
## escola, do litoral/vila e das arenas. ATENÇÃO: rodar de novo SOBRESCREVE os
## PNGs que ele cria, inclusive os editados à mão. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_scenery.gd
##   godot --headless --path . --import

const School := preload("res://tools/art/scenery_school.gd")
const Coast := preload("res://tools/art/scenery_coast.gd")
const Arena := preload("res://tools/art/scenery_arena.gd")


func _init() -> void:
	School.build()
	Coast.build()
	Arena.build()
	quit()
