extends SceneTree
## Gera o tema do projeto e o tema do papel a partir dos tokens (Story 9.1):
## `godot --headless --path . -s tools/build_theme.gd`. O tema fica em arquivo para
## ser o `gui/theme/custom` do projeto; a ferramenta evita que o .tres e os tokens
## se descolem (o teste do tema compara os dois).

const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")


func _initialize() -> void:
	var failed := false
	for entry in [[UiTheme.build_night(), UiTheme.NIGHT_PATH], [UiTheme.build_paper(), UiTheme.PAPER_PATH]]:
		var error := ResourceSaver.save(entry[0], entry[1])
		print("%s: %s" % [entry[1], error_string(error)])
		failed = failed or error != OK
	quit(1 if failed else 0)
