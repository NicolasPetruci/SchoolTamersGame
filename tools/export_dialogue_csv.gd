extends SceneTree
## Junta as falas de todos os .dialogue em data/localization/dialogue.csv
## (Story 6.1), sem perder as traduções já preenchidas. Uso:
##   godot --headless --path . -s tools/export_dialogue_csv.gd
## Depois, importar o projeto para atualizar o .translation.


func _initialize() -> void:
	## Só depois do primeiro quadro os autoloads que o compilador usa existem.
	_export.call_deferred()


func _export() -> void:
	## load em vez de preload: o script compila antes das classes do addon.
	var csv: GDScript = load("res://systems/social/dialogue_csv.gd")
	var rows: Array = csv.build_rows(csv.DIALOGUE_DIR, csv.read_rows())
	var error: Error = csv.write_rows(rows)
	if error != OK:
		printerr("Nao gravei %s: %s" % [csv.CSV_PATH, error_string(error)])
		quit(1)
		return
	print("%s: %d falas." % [csv.CSV_PATH, rows.size() - 1])
	quit()
