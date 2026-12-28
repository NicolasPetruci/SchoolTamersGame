extends SceneTree
## Desenha a arte de exemplo (Story 9.2) a partir de matrizes de letras com
## paleta e grava os PNGs em assets/art/. O jogo só lê o PNG: este script existe
## para refazer o desenho. ATENÇÃO: rodar de novo SOBRESCREVE os PNGs que ele
## cria, inclusive os editados à mão. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_art.gd
##   godot --headless --path . --import

const CREATURES := "res://assets/art/creatures/"
const STUDENTS := "res://assets/art/students/"
const TILES := "res://assets/art/tiles/"

## Contorno escuro, luz de cima à esquerda, poucas cores por sprite.
const DRAGON := {
	"o": "#1b1026", "p": "#8a55c4", "l": "#b98ae6", "d": "#5a3488", "b": "#efd3a4",
	"h": "#f4ecd8", "e": "#ffe45c", "s": "#ff8a2a", "y": "#ffe45c",
}

## Macho: dois chifres altos, asa aberta para trás e rabo com brasa na ponta.
const DRAGON_MALE: Array[String] = [
	"......oo....oo..",
	"......ohho.ohho.",
	".......ohhoohho.",
	"..o.....ohlllho.",
	".odo...olllpppo.",
	".oddo.olpppppppo",
	".odldoopppppeepo",
	".odlldoppppppppo",
	".odlllodpppoooo.",
	"..odddodppobbo..",
	"...oooopppbbbo..",
	".os..opppdbbbo..",
	".oys.olppdbbpo..",
	".odo.oppddpppo..",
	"..oddodpo.odpo..",
	"...oooooo.oooo..",
]

## Fêmea: sem chifres, orelhas em leque caídas, asa recolhida e um rabo longo que
## sobe enrolado com a brasa lá em cima.
const DRAGON_FEMALE: Array[String] = [
	"..oo............",
	".oyso...........",
	"osyyso..........",
	".osso.....ooooo.",
	"..odo...oolllppo",
	"..odo..odolppppo",
	".odo...oddppppeo",
	".odo..oddopppppo",
	".odo...oo.opppoo",
	".odo....oolpbo..",
	".odo...olppbbbo.",
	".oddo..olppbbbo.",
	"..oddoolpdbbbpo.",
	"...oddddpddbppo.",
	"....ooodpooodpo.",
	".......ooo..ooo.",
]

const STUDENT := {
	"o": "#1d1420", "H": "#6b3f22", "h": "#a4683a", "s": "#f0c096", "S": "#c88a68",
	"e": "#241a2e", "r": "#c2483f", "R": "#8c2f33", "g": "#f2c14e", "p": "#3d4a75",
	"k": "#4a3326", "m": "#d9e2ee", "M": "#8b97ad",
}

## Frente: o punho da espada aparece por cima do ombro esquerdo.
const STUDENT_FRONT: Array[String] = [
	".....oooooo.....",
	"....ohhhhHHo....",
	"...ohhhHHHHHo...",
	"...ohHsssHHHo...",
	"...oHsssssSHo...",
	".o.oHsesseSHo...",
	"ogo.osssssSo....",
	".ogooorrggooo...",
	"..omorrrggrrRo..",
	"..osoRrrrrrRoso.",
	"..ooogggggggooo.",
	"....opppRpppo...",
	"....oppoooppo...",
	"....oppo.oppo...",
	"....okko.okko...",
	"....oooo.oooo...",
]

## Costas: cabelo cheio e a lâmina atravessada.
const STUDENT_BACK: Array[String] = [
	".....oooooo.....",
	"....ohhhhHHo....",
	"...ohhhHHHHHo.o.",
	"...ohhHHHHHHoogo",
	"...ohHHHHHHHogo.",
	"...oHHHHHHHHgo..",
	"....oHHHHHHogo..",
	"...oorrrrrmMoo..",
	"..orrrrrrmMrrRo.",
	"..osoRrrmMrRoso.",
	"..oooggmMggggoo.",
	"....opmMRpppo...",
	"....omMoooppo...",
	"....oMpo.oppo...",
	"....okko.okko...",
	"....oooo.oooo...",
]

## Areia do litoral: três variações do mesmo chão. Cada lista é [x, y, letra]
## sobre a areia lisa; as marcas ficam longe da borda para não desenhar a grade.
const SAND := {"a": "#dcc58c", "d": "#c6ab71", "l": "#eddcab", "w": "#fbf3dc", "r": "#a58f6c"}
const SAND_MARKS: Array = [
	[[8, 6, "d"], [9, 6, "d"], [13, 3, "l"], [20, 9, "d"], [21, 9, "d"], [15, 11, "l"], [24, 7, "l"], [17, 6, "d"], [11, 9, "l"]],
	[[10, 7, "w"], [11, 7, "w"], [10, 8, "r"], [11, 8, "r"], [19, 4, "d"], [20, 4, "d"], [22, 10, "l"], [14, 12, "d"], [6, 8, "l"]],
	[[18, 8, "r"], [19, 8, "r"], [18, 7, "l"], [12, 5, "d"], [13, 5, "d"], [23, 8, "d"], [15, 2, "l"], [9, 10, "d"], [16, 13, "l"]],
]

const FRAME := 16


func _init() -> void:
	for dir: String in [CREATURES, STUDENTS, TILES]:
		DirAccess.make_dir_recursive_absolute(dir)
	_save(_creature_idle(), CREATURES + "dragao_do_fim_filhote_idle.png")
	_save(_student_idle(), STUDENTS + "humano_espadachim_idle.png")
	_save(_student_walk(), STUDENTS + "humano_espadachim_walk.png")
	_save(_sand(), TILES + "litoral_areia.png")
	quit()


## 4 quadros: parado, respirando, parado com a brasa trocada, respirando idem.
func _creature_idle() -> Image:
	var sheet := Image.create_empty(FRAME * 4, FRAME * 2, false, Image.FORMAT_RGBA8)
	var rows := [DRAGON_MALE, DRAGON_FEMALE]
	for row in rows.size():
		var base: Array[String] = _fixed(rows[row])
		var breathing := _breathe(base, 9)
		var frames := [base, breathing, _flicker(base), _flicker(breathing)]
		for i in frames.size():
			_paint(sheet, Vector2i(i, row) * FRAME, frames[i], DRAGON)
	return sheet


func _student_idle() -> Image:
	var sheet := Image.create_empty(FRAME * 2, FRAME * 2, false, Image.FORMAT_RGBA8)
	var rows := [STUDENT_FRONT, STUDENT_BACK]
	for row in rows.size():
		var base: Array[String] = _fixed(rows[row])
		_paint(sheet, Vector2i(0, row) * FRAME, base, STUDENT)
		_paint(sheet, Vector2i(1, row) * FRAME, _breathe(base, 10), STUDENT)
	return sheet


## 4 quadros: um pé no ar (corpo 1 px abaixo), passando, o outro pé, passando.
func _student_walk() -> Image:
	var sheet := Image.create_empty(FRAME * 4, FRAME * 2, false, Image.FORMAT_RGBA8)
	var rows := [STUDENT_FRONT, STUDENT_BACK]
	for row in rows.size():
		var base: Array[String] = _fixed(rows[row])
		var low := _breathe(base, 11)
		var frames := [_step(low, true), base, _step(low, false), base]
		for i in frames.size():
			_paint(sheet, Vector2i(i, row) * FRAME, frames[i], STUDENT)
	return sheet


## Linhas com exatamente 16 letras (uma a mais é cortada, para o quadro não vazar).
func _fixed(source: Array) -> Array[String]:
	var result: Array[String] = []
	for line: String in source:
		result.append(line.rpad(FRAME, ".").left(FRAME))
	assert(result.size() == FRAME)
	return result


## As linhas acima de `until` descem 1 px: o peito "enche" e os pés ficam.
func _breathe(base: Array[String], until: int) -> Array[String]:
	var result := base.duplicate()
	result[0] = ".".repeat(FRAME)
	for y in range(1, until + 1):
		result[y] = base[y - 1]
	return result


## A brasa do rabo pisca trocando o laranja pelo amarelo (só à esquerda: os
## olhos, à direita, não piscam).
func _flicker(base: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for line in base:
		var head := line.left(7).replace("s", "#").replace("y", "s").replace("#", "y")
		result.append(head + line.substr(7))
	return result


## Um pé levantado 1 px (o da esquerda ou o da direita do desenho).
func _step(base: Array[String], left: bool) -> Array[String]:
	var result := base.duplicate()
	var from := 0 if left else 8
	for y in range(12, FRAME):
		var below: String = base[y + 1].substr(from, 8) if y + 1 < FRAME else "........"
		result[y] = below + base[y].substr(8) if left else base[y].left(8) + below
	return result


func _paint(image: Image, origin: Vector2i, rows: Array[String], palette: Dictionary) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var key := rows[y][x]
			if key != ".":
				assert(palette.has(key), "cor desconhecida: " + key)
				image.set_pixel(origin.x + x, origin.y + y, Color(palette[key]))


## Losango 2:1 que encaixa sem fresta nem sobreposição: larguras 2, 6, ..., 30 e
## de volta.
static func in_diamond(x: int, y: int) -> bool:
	var k := y if y < 8 else 15 - y
	var half := 2 * k + 1
	return x >= 16 - half and x < 16 + half


func _sand() -> Image:
	var image := Image.create_empty(32 * SAND_MARKS.size(), 16, false, Image.FORMAT_RGBA8)
	for variant in SAND_MARKS.size():
		for y in 16:
			for x in 32:
				if in_diamond(x, y):
					image.set_pixel(variant * 32 + x, y, Color(SAND["a"]))
		for mark: Array in SAND_MARKS[variant]:
			assert(in_diamond(mark[0], mark[1]))
			image.set_pixel(variant * 32 + mark[0], mark[1], Color(SAND[mark[2]]))
	return image


func _save(image: Image, path: String) -> void:
	var error := image.save_png(path)
	assert(error == OK)
	print("gravado ", path, " ", image.get_size())
