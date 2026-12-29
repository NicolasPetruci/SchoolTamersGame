extends RefCounted
## Story 10.7: um "idioma" de mentira, o português com 30% a mais em cada texto,
## para achar tela que corta antes de a tradução crescer. Vai num locale que o
## jogo não tem. Entra por preload.

const LOCALE := "fr"
const GROWTH := 0.3
const FILLER := "amo ria "


static func install() -> Translation:
	var translation := Translation.new()
	translation.locale = LOCALE
	for path: String in ["res://data/localization/ui.csv", "res://data/localization/dialogue.csv"]:
		var file := FileAccess.open(path, FileAccess.READ)
		file.get_csv_line()
		while not file.eof_reached():
			var row := file.get_csv_line()
			if row.size() > 1:
				translation.add_message(row[0], longer(row[1]))
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale(LOCALE)
	return translation


static func longer(text: String) -> String:
	var extra := ceili(text.length() * GROWTH)
	if extra == 0:
		return text
	return text + " " + FILLER.repeat(extra / FILLER.length() + 1).left(extra).strip_edges()
