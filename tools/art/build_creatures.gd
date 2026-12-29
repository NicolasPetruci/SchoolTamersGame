extends SceneTree
## Grava as criaturas (Story 9.4): um `<especie>[_<estagio>]_idle.png` por
## desenho, macho na linha de cima e fêmea na de baixo. ATENÇÃO: rodar de novo
## SOBRESCREVE os PNGs, inclusive os editados à mão. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_creatures.gd
##   godot --headless --path . --import

const Tools := preload("res://tools/art/sheet_tools.gd")
const ArtCanvas := preload("res://tools/art/art_canvas.gd")
const Starters := preload("res://tools/art/creature_starters.gd")
const Common := preload("res://tools/art/creature_common.gd")
const Coast := preload("res://tools/art/creature_coast.gd")

const DIR := "res://assets/art/creatures/"


func _init() -> void:
	for group: Dictionary in [Starters.ART, Common.ART, Coast.ART]:
		for art_name: String in group:
			Tools.save(_sheet(group[art_name]), DIR + art_name + "_idle.png")
		print("criaturas: ", group.size())
	quit()


## 4 quadros: parado, respirando, parado com o brilho trocado, respirando.
## `m` = linhas do macho (a última nos pés); `f` = o que muda na fêmea, por
## linha do quadro; `cut` = até onde o corpo desce ao respirar; `glow` = as duas
## letras que piscam.
func _sheet(art: Dictionary) -> Image:
	var male := Tools.frame(art["m"])
	var female := Tools.patch(male, art["f"])
	var rows: Array = []
	for base: Image in [male, female]:
		var frames: Array = []
		var glow: Array = art.get("glow", [])
		var low := Tools.breathe(base, art.get("cut", 11))
		var lit := base if glow.is_empty() else Tools.swapped(base, glow[0], glow[1])
		for image: Image in [base, low, lit, low]:
			frames.append(_outlined(image))
		rows.append(frames)
	return Tools.sheet(rows)


func _outlined(source: Image) -> Image:
	var canvas := ArtCanvas.new(Tools.FRAME, Tools.FRAME)
	canvas.image.blit_rect(source, Rect2i(0, 0, Tools.FRAME, Tools.FRAME), Vector2i.ZERO)
	canvas.outline()
	return canvas.image
