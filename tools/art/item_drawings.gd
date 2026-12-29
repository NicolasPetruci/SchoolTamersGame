extends RefCounted
## Os desenhos dos objetos (Story 9.6), um por nome de arquivo, em 24x24 com a
## paleta do ArtCanvas. Cada um se reconhece pela FORMA, não só pela cor: os
## frascos das três poções são diferentes e os adornos cruzam o suporte (medalhão
## ou ninho) com o símbolo do tipo. A borda de 1 px fica livre para o contorno.
## Só as ferramentas usam isto; o jogo lê os PNGs.

const ArtCanvas := preload("res://tools/art/art_canvas.gd")
const SIZE := 24

## Símbolo de cada tipo de criatura, 7x7, "#" = traço.
const SYMBOLS := {
	"bestas": [".##.##.", ".##.##.", "#.....#", "#.###.#", ".#####.", ".#####.", "..#.#.."],
	"celestiais": ["...#...", "...#...", ".#####.", "#######", "..###..", ".##.##.", ".#...#."],
	"draconicos": ["#.....#", "##.#.##", ".#####.", "##.#.##", ".#####.", "..###..", "..#.#.."],
	"elementais": ["...#...", "..##...", "..###..", ".##.##.", ".#...#.", ".##.##.", "..###.."],
	"espirituais": [".####..", "#....#.", "#..#..#", "#.#.#.#", "#.##..#", ".#...#.", "..###.."],
	"golens": ["#######", "#..#..#", "#######", "#.....#", "#######", "#..#..#", "#######"],
	"mortos_vivos": [".#####.", "#######", "#..#..#", "#..#..#", "###.###", ".#####.", ".#.#.#."],
}


## Nome do arquivo (sem extensão) -> Callable que devolve o ArtCanvas pronto.
static func all() -> Dictionary:
	var drawings := {
		"pocao_pequena": pocao_pequena, "pocao_de_vigor": pocao_de_vigor, "pocao_de_energia": pocao_de_energia,
		"pao_caseiro": pao_caseiro, "torta_da_mamae": torta_da_mamae, "prato_do_dia": prato_do_dia,
		"sanduiche": sanduiche, "peixe_na_brasa": peixe_na_brasa, "agua_de_coco": agua_de_coco,
		"suco_de_frutas": suco_de_frutas, "cha_de_ervas": cha_de_ervas, "cha_gelado": cha_gelado,
		"anel_da_mare": anel_da_mare, "arpao_de_pesca": arpao_de_pesca, "broquel_de_concha": broquel_de_concha,
		"cajado_de_coral": cajado_de_coral, "colar_de_buzios": colar_de_buzios,
		"colete_de_couro_de_arraia": colete_de_couro_de_arraia, "garras_de_coral": garras_de_coral,
		"guizo_de_concha": guizo_de_concha, "peitoral_de_escamas": peitoral_de_escamas,
		"item_generico": item_generico, "tocha": lanterna, "chave_antiga": chave_antiga,
		"mapa_vila_allegria": mapa_vila_allegria, "pergaminho_tubarao_alfa": pergaminho_tubarao_alfa,
		"pena_espiritual": pena_espiritual, "amuleto_draconico": amuleto_draconico,
		"entalhe_de_bestas": entalhe_de_bestas, "ninho_de_palha_de_golens": ninho_de_palha_de_golens,
		"moedas": moedas, "incubadora": incubadora, "reserva": reserva,
		"ovo": ovo.bind(""),
	}
	for type: String in SYMBOLS:
		drawings["adorno_entalhado_" + type] = medalhao.bind(type)
		drawings["ninho_trancado_" + type] = ninho.bind(type)
	for species: String in ["dragao_do_fim_filhote", "lobo_negro_do_mar", "serpente_basilisco", "tartaruga_de_cristal",
			"litoral_qualquer_1", "litoral_qualquer_2", "litoral_qualquer_3"]:
		drawings["ovo_" + species] = ovo.bind(species)
	return drawings


static func _new() -> ArtCanvas:
	return ArtCanvas.new(SIZE, SIZE)


static func _done(c: ArtCanvas) -> ArtCanvas:
	c.outline("o")
	return c


static func _symbol(c: ArtCanvas, x: int, y: int, type: String, key: String) -> void:
	var rows: Array = SYMBOLS[type]
	for j in rows.size():
		for i in (rows[j] as String).length():
			if rows[j][i] == "#":
				c.px(x + i, y + j, key)


## Traço grosso (2 px), para cabos e hastes não sumirem.
static func _thick(c: ArtCanvas, x0: int, y0: int, x1: int, y1: int, light: String, dark: String) -> void:
	c.line(x0 + 1, y0, x1 + 1, y1, dark)
	c.line(x0, y0, x1, y1, light)


# --- Poções: frasco redondo, frasco cônico e frasco comprido e quadrado ---

static func pocao_pequena() -> ArtCanvas:
	var c := _new()
	c.rect(10, 2, 4, 3, "E")
	c.rect(10, 5, 4, 5, "C")
	c.ellipse(12, 15, 7.6, 7.2, "C")
	c.ellipse(12, 16, 6.4, 5.4, "R")
	c.rect(5, 11, 14, 3, "C")
	c.rect(6, 14, 12, 1, "I")
	c.rect(14, 17, 3, 3, "r")
	c.rect(7, 11, 2, 3, "h")
	c.px(11, 6, "h")
	return _done(c)


static func pocao_de_vigor() -> ArtCanvas:
	var c := _new()
	c.rect(9, 1, 6, 3, "E")
	c.rect(10, 4, 4, 5, "C")
	c.poly([Vector2(10, 8), Vector2(14, 8), Vector2(22, 22), Vector2(2, 22)], "C")
	c.poly([Vector2(7.5, 14), Vector2(16.5, 14), Vector2(20.5, 21), Vector2(3.5, 21)], "O")
	c.rect(8, 14, 8, 1, "Y")
	c.rect(13, 18, 6, 2, "E")
	c.line(9, 12, 6, 18, "h")
	c.px(11, 16, "Y")
	c.px(10, 19, "Y")
	return _done(c)


static func pocao_de_energia() -> ArtCanvas:
	var c := _new()
	c.rect(10, 1, 4, 2, "y")
	c.rect(9, 3, 6, 1, "y")
	c.rect(11, 4, 2, 3, "C")
	c.rect(7, 7, 10, 15, "C")
	c.rect(8, 11, 8, 10, "B")
	c.rect(14, 11, 2, 10, "b")
	c.rect(8, 11, 8, 1, "c")
	c.rect(8, 8, 1, 12, "h")
	## Raio no rótulo.
	c.stamp(10, 13, ["..hh", ".hh.", "hhhh", "..h.", ".h.."])
	return _done(c)


# --- Comida (Vida) ---

static func pao_caseiro() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 14, 10, 6.5, "E")
	c.ellipse(12, 12.5, 9.5, 5.5, "t")
	c.ellipse(11, 10.5, 7, 2.8, "T")
	for x in [6, 11, 16]:
		c.line(x, 13, x + 2, 9, "a")
		c.line(x + 1, 13, x + 3, 9, "E")
	return _done(c)


static func torta_da_mamae() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(2, 14), Vector2(22, 14), Vector2(19, 21), Vector2(5, 21)], "3")
	c.rect(5, 19, 14, 1, "2")
	c.ellipse(12, 13, 10.5, 4.5, "t")
	c.ellipse(12, 12.5, 8.5, 3.2, "r")
	for x in [6, 10, 14]:
		c.line(x, 15, x + 4, 10, "T")
		c.line(x + 4, 15, x, 10, "T")
	c.px(2, 13, "T")
	c.line(9, 6, 10, 3, "h")
	c.line(14, 7, 15, 4, "h")
	return _done(c)


static func prato_do_dia() -> ArtCanvas:
	var c := _new()
	c.ellipse(11, 15, 10, 6.5, "3")
	c.ellipse(11, 14.5, 8.5, 5.2, "h")
	c.ellipse(8, 13.5, 4, 3, "Y")
	c.ellipse(13.5, 14.5, 3.5, 3, "E")
	c.ellipse(11, 17, 3, 2, "G")
	c.px(12, 13, "t")
	c.px(8, 12, "O")
	c.line(21, 4, 21, 19, "2")
	c.rect(20, 3, 3, 4, "4")
	return _done(c)


static func sanduiche() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(2, 20), Vector2(12, 3), Vector2(22, 20)], "T")
	c.poly([Vector2(5, 19), Vector2(12, 7), Vector2(19, 19)], "a")
	c.rect(2, 16, 21, 2, "l")
	c.rect(3, 18, 19, 1, "R")
	c.rect(2, 19, 21, 3, "t")
	c.px(5, 18, "l")
	c.px(15, 18, "l")
	c.px(10, 12, "T")
	c.px(14, 14, "T")
	return _done(c)


static func peixe_na_brasa() -> ArtCanvas:
	var c := _new()
	_thick(c, 2, 21, 21, 2, "v", "W")
	c.ellipse(12, 12, 6.5, 6.5, ".")
	c.poly([Vector2(5, 14), Vector2(10, 7), Vector2(17, 5), Vector2(18, 8), Vector2(15, 15), Vector2(8, 18)], "t")
	c.poly([Vector2(5, 14), Vector2(2, 12), Vector2(5, 20), Vector2(9, 18)], "E")
	c.line(9, 11, 12, 16, "e")
	c.line(12, 8, 15, 13, "e")
	c.px(15, 7, "o")
	c.line(8, 14, 15, 8, "T")
	return _done(c)


# --- Líquidos (Vigor) ---

static func agua_de_coco() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 15, 8.5, 7.5, "G")
	c.ellipse(9, 13, 3.5, 3.5, "l")
	c.ellipse(12, 9, 6, 2.5, "a")
	c.ellipse(12, 9, 3, 1.4, "z")
	c.line(13, 9, 18, 2, "R")
	c.line(14, 9, 19, 2, "h")
	c.line(19, 2, 21, 2, "R")
	c.line(8, 18, 16, 19, "g")
	return _done(c)


static func suco_de_frutas() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(6, 7), Vector2(17, 7), Vector2(15, 22), Vector2(8, 22)], "C")
	c.poly([Vector2(7, 10), Vector2(16, 10), Vector2(14.5, 21), Vector2(8.5, 21)], "O")
	c.rect(8, 10, 7, 1, "y")
	c.line(9, 12, 10, 19, "Y")
	c.ellipse(18, 7, 4.5, 4.5, "R")
	c.ellipse(18, 7, 3, 3, "Y")
	c.line(18, 4, 18, 10, "R")
	c.line(15, 7, 21, 7, "R")
	_thick(c, 11, 9, 7, 2, "l", "G")
	return _done(c)


static func cha_de_ervas() -> ArtCanvas:
	var c := _new()
	c.ellipse(11, 20, 10, 2.5, "4")
	c.poly([Vector2(3, 11), Vector2(18, 11), Vector2(15, 20), Vector2(6, 20)], "R")
	c.rect(4, 11, 13, 1, "I")
	c.rect(5, 12, 11, 1, "G")
	c.ellipse(19, 14.5, 3.5, 3.5, "r")
	c.ellipse(18.5, 14.5, 1.6, 1.6, ".")
	c.line(8, 8, 9, 6, "h")
	c.line(9, 5, 8, 3, "h")
	c.line(13, 8, 14, 6, "h")
	c.line(14, 5, 13, 3, "h")
	c.stamp(9, 14, ["..ll", ".lLl", "llL.", "l..."])
	return _done(c)


static func cha_gelado() -> ArtCanvas:
	var c := _new()
	c.rect(5, 3, 12, 3, "4")
	c.rect(6, 6, 10, 1, "3")
	c.rect(5, 7, 12, 15, "C")
	c.rect(6, 10, 10, 11, "t")
	c.rect(6, 10, 10, 1, "T")
	c.rect(7, 12, 4, 4, "h")
	c.rect(8, 13, 2, 2, "C")
	c.rect(11, 16, 4, 4, "h")
	c.rect(12, 17, 2, 2, "C")
	## Alça do pote.
	c.rect(17, 10, 4, 2, "4")
	c.rect(19, 12, 2, 5, "4")
	c.rect(17, 17, 4, 2, "4")
	c.stamp(12, 1, [".lLl", "lLl."])
	return _done(c)


# --- Equipamento ---

static func anel_da_mare() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 14.5, 7.5, 7.5, "y")
	c.ellipse(12, 14.5, 4.5, 4.5, ".")
	c.line(6, 13, 9, 9, "Y")
	c.line(17, 18, 14, 21, "O")
	c.poly([Vector2(8, 6), Vector2(10, 2), Vector2(14, 2), Vector2(16, 6), Vector2(12, 10)], "B")
	c.line(10, 3, 13, 3, "C")
	c.px(10, 4, "h")
	c.px(13, 7, "b")
	return _done(c)


static func arpao_de_pesca() -> ArtCanvas:
	var c := _new()
	_thick(c, 3, 21, 17, 7, "v", "W")
	c.poly([Vector2(15, 6), Vector2(22, 2), Vector2(18, 10)], "4")
	c.line(16, 8, 21, 3, "h")
	c.line(16, 9, 19, 12, "3")
	c.line(14, 7, 12, 4, "3")
	## Corda enrolada no cabo.
	c.line(5, 17, 9, 21, "s")
	c.line(7, 15, 11, 19, "s")
	c.line(9, 13, 11, 15, "S")
	return _done(c)


static func broquel_de_concha() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 11, 10.5, 9, "I")
	c.rect(1, 15, 22, 8, ".")
	c.poly([Vector2(2, 14), Vector2(22, 14), Vector2(15, 20), Vector2(9, 20)], "I")
	c.rect(8, 20, 8, 2, "i")
	for x in [3, 7, 12, 17, 21]:
		c.line(12, 20, x, 6 if x != 12 else 2, "i")
	c.ellipse(12, 15, 3, 3, "3")
	c.ellipse(11.5, 14.5, 1.5, 1.5, "h")
	return _done(c)


static func cajado_de_coral() -> ArtCanvas:
	var c := _new()
	_thick(c, 10, 22, 11, 10, "v", "W")
	c.rect(9, 10, 5, 2, "y")
	_thick(c, 11, 10, 11, 3, "R", "r")
	_thick(c, 10, 8, 5, 5, "R", "r")
	_thick(c, 5, 5, 4, 2, "R", "r")
	_thick(c, 12, 8, 17, 4, "R", "r")
	_thick(c, 15, 6, 19, 7, "R", "r")
	for p in [Vector2i(3, 1), Vector2i(11, 2), Vector2i(17, 3), Vector2i(20, 7)]:
		c.rect(p.x, p.y, 2, 2, "I")
	return _done(c)


static func colar_de_buzios() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 10, 9, 8, "e")
	c.ellipse(12, 10, 7.6, 6.6, ".")
	for p in [Vector2(5, 14), Vector2(12, 18), Vector2(19, 14)]:
		c.ellipse(p.x, p.y, 3, 4, "a")
		c.line(int(p.x), int(p.y) - 2, int(p.x), int(p.y) + 2, "z")
		c.px(int(p.x) - 1, int(p.y) - 2, "h")
	c.ellipse(3, 8, 1.6, 1.6, "a")
	c.ellipse(21, 8, 1.6, 1.6, "a")
	return _done(c)


static func colete_de_couro_de_arraia() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(4, 3), Vector2(9, 2), Vector2(12, 9), Vector2(15, 2), Vector2(20, 3), Vector2(18, 8),
			Vector2(21, 11), Vector2(19, 22), Vector2(5, 22), Vector2(3, 11), Vector2(6, 8)], "k")
	c.line(12, 10, 12, 21, "n")
	c.line(11, 11, 11, 21, "N")
	for p in [Vector2i(7, 13), Vector2i(8, 18), Vector2i(16, 13), Vector2i(15, 18), Vector2i(6, 16), Vector2i(17, 16)]:
		c.px(p.x, p.y, "K")
		c.px(p.x + 1, p.y + 1, "K")
	for y in [13, 16, 19]:
		c.px(13, y, "y")
	return _done(c)


static func garras_de_coral() -> ArtCanvas:
	var c := _new()
	for i in 3:
		var x := 3 + i * 6
		c.poly([Vector2(x, 16), Vector2(x + 2, 6), Vector2(x + 7, 1), Vector2(x + 5, 8), Vector2(x + 5, 16)], "R")
		c.line(x + 2, 13, x + 4, 6, "I")
	c.rect(2, 15, 19, 5, "E")
	c.rect(2, 15, 19, 1, "t")
	for x in [5, 11, 17]:
		c.rect(x, 17, 2, 2, "y")
	return _done(c)


static func guizo_de_concha() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 3.5, 3, 2.5, "s")
	c.ellipse(12, 3.5, 1.2, 1, ".")
	c.rect(11, 5, 3, 3, "W")
	c.ellipse(12, 14.5, 8.5, 8, "y")
	c.ellipse(9, 11.5, 3, 2.5, "Y")
	c.rect(4, 14, 17, 1, "O")
	c.rect(6, 18, 12, 2, "e")
	c.ellipse(12, 19, 2, 2, "e")
	return _done(c)


static func peitoral_de_escamas() -> ArtCanvas:
	var c := _new()
	c.rect(4, 2, 4, 5, "E")
	c.rect(16, 2, 4, 5, "E")
	c.poly([Vector2(2, 6), Vector2(8, 5), Vector2(12, 8), Vector2(16, 5), Vector2(22, 6), Vector2(20, 16),
			Vector2(12, 22), Vector2(4, 16)], "x")
	for row in 4:
		for col in 5:
			var x := 4 + col * 4 - (row % 2) * 2
			var y := 8 + row * 3
			if c.filled(x + 1, y + 2) and y < 19:
				c.line(x, y, x + 1, y + 1, "X")
				c.line(x + 2, y + 1, x + 3, y, "X")
	c.rect(11, 9, 2, 2, "y")
	return _done(c)


static func item_generico() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(3, 14), Vector2(7, 7), Vector2(15, 5), Vector2(21, 11), Vector2(19, 19), Vector2(8, 21)], "P")
	c.poly([Vector2(7, 8), Vector2(14, 6), Vector2(13, 12), Vector2(5, 14)], "j")
	c.poly([Vector2(13, 12), Vector2(20, 11), Vector2(18, 18)], "U")
	c.line(8, 9, 11, 8, "h")
	c.stamp(17, 1, [".h.", "hhh", ".h."])
	c.stamp(2, 4, [".h.", "hhh", ".h."])
	return _done(c)


## O id do item segue `tocha` (saves antigos); o desenho é a lanterna.
static func lanterna() -> ArtCanvas:
	var c := _new()
	## Alça.
	c.ellipse(12, 5, 4.5, 4.0, "t")
	c.ellipse(12, 5.5, 2.5, 2.2, ".")
	## Tampa e base de latão.
	c.poly([Vector2(8, 7), Vector2(16, 7), Vector2(19, 10), Vector2(5, 10)], "t")
	c.rect(6, 19, 12, 3, "E")
	c.line(6, 19, 17, 19, "t")
	## Vidro aceso entre duas hastes.
	c.rect(7, 10, 10, 9, "y")
	c.rect(8, 11, 4, 7, "Y")
	c.poly([Vector2(10, 17), Vector2(12, 12), Vector2(14, 17)], "O")
	c.rect(6, 10, 1, 9, "E")
	c.rect(17, 10, 1, 9, "E")
	return _done(c)


# --- Itens chave ---

static func chave_antiga() -> ArtCanvas:
	var c := _new()
	c.ellipse(7, 7, 5.5, 5.5, "t")
	c.ellipse(7, 7, 2.4, 2.4, ".")
	_thick(c, 10, 10, 19, 19, "t", "E")
	c.line(10, 11, 18, 19, "E")
	c.rect(14, 18, 3, 3, "t")
	c.rect(18, 15, 3, 2, "t")
	c.rect(12, 16, 2, 2, "E")
	c.px(4, 5, "a")
	c.px(5, 4, "a")
	return _done(c)


static func mapa_vila_allegria() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(2, 5), Vector2(9, 3), Vector2(15, 5), Vector2(22, 3), Vector2(22, 19), Vector2(15, 21),
			Vector2(9, 19), Vector2(2, 21)], "a")
	c.poly([Vector2(9, 3), Vector2(15, 5), Vector2(15, 21), Vector2(9, 19)], "S")
	c.poly([Vector2(16, 14), Vector2(22, 10), Vector2(22, 19), Vector2(16, 20)], "c")
	c.ellipse(6, 8, 2.5, 2, "l")
	for p in [Vector2i(5, 17), Vector2i(7, 15), Vector2i(9, 13), Vector2i(11, 13), Vector2i(13, 11)]:
		c.rect(p.x, p.y, 1, 1, "e")
	c.stamp(15, 6, ["R.R", ".R.", "R.R"])
	return _done(c)


static func pergaminho_tubarao_alfa() -> ArtCanvas:
	var c := _new()
	c.rect(4, 5, 16, 14, "a")
	c.rect(4, 5, 16, 2, "S")
	c.ellipse(12, 4, 9.5, 2.5, "T")
	c.ellipse(12, 20, 9.5, 2.5, "T")
	c.ellipse(3.5, 4, 1.5, 1.5, "E")
	c.ellipse(3.5, 20, 1.5, 1.5, "E")
	## Selo com a barbatana.
	c.ellipse(12, 12.5, 5.5, 5.5, "B")
	c.stamp(9, 9, ["....h.", "...hh.", "..hhh.", ".hhhh.", "hhhhhh"])
	c.rect(8, 15, 9, 1, "C")
	return _done(c)


# --- Adornos ---

static func pena_espiritual() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(5, 17), Vector2(6, 9), Vector2(13, 3), Vector2(21, 2), Vector2(19, 10), Vector2(13, 16)], "K")
	c.poly([Vector2(7, 15), Vector2(9, 9), Vector2(19, 3), Vector2(14, 12)], "C")
	c.line(3, 22, 20, 3, "h")
	c.line(9, 12, 6, 12, ".")
	c.line(17, 10, 15, 8, ".")
	return _done(c)


static func amuleto_draconico() -> ArtCanvas:
	var c := _new()
	c.line(3, 1, 10, 9, "y")
	c.line(20, 1, 13, 9, "y")
	c.poly([Vector2(3, 9), Vector2(21, 9), Vector2(12, 23)], "O")
	c.poly([Vector2(6, 11), Vector2(18, 11), Vector2(12, 20)], "y")
	c.ellipse(12, 13.5, 3.5, 3, "R")
	c.line(12, 11, 12, 16, "o")
	c.px(10, 12, "I")
	return _done(c)


static func entalhe_de_bestas() -> ArtCanvas:
	var c := _new()
	c.rect(3, 3, 18, 18, "W")
	c.rect(4, 4, 16, 16, "v")
	c.rect(3, 19, 18, 2, "w")
	for i in 3:
		c.line(7 + i * 4, 6, 5 + i * 4, 17, "w")
		c.line(8 + i * 4, 6, 6 + i * 4, 17, "V")
	for p in [Vector2i(4, 4), Vector2i(19, 4), Vector2i(4, 18), Vector2i(19, 18)]:
		c.px(p.x, p.y, "3")
	return _done(c)


## Medalhão de madeira com o cordão: o adorno entalhado.
static func medalhao(type: String) -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 3.5, 3, 3, "R")
	c.ellipse(12, 3.5, 1.3, 1.3, ".")
	c.ellipse(12, 13.5, 9.5, 9.5, "W")
	c.ellipse(12, 13.5, 8, 8, "V")
	_symbol(c, 9, 10, type, "w")
	return _done(c)


## Ninho trançado com o ovo do tipo por cima: o símbolo vai na plaqueta.
static func ninho(type: String) -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 7.5, 6.5, 7, "h")
	_symbol(c, 9, 4, type, "N")
	c.poly([Vector2(1, 12), Vector2(5, 13), Vector2(12, 14), Vector2(19, 13), Vector2(23, 12), Vector2(20, 20),
			Vector2(16, 22), Vector2(8, 22), Vector2(4, 20)], "E")
	for x in range(2, 22, 4):
		c.line(x, 14, x + 4, 20, "t")
		c.line(x + 4, 14, x, 20, "e")
	c.line(2, 13, 7, 15, "T")
	c.line(17, 15, 22, 13, "T")
	return _done(c)


## Palha solta e espetada (o trançado é fechado e liso), com o bloco de golem.
static func ninho_de_palha_de_golens() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 17, 9, 5, "y")
	for p in [[1, 13, 8, 17], [3, 21, 10, 16], [22, 12, 15, 18], [21, 22, 14, 18], [6, 10, 9, 16],
			[18, 9, 15, 16], [1, 18, 7, 18], [22, 17, 17, 17], [12, 22, 12, 19]]:
		c.line(p[0], p[1], p[2], p[3], "y")
	for p in [[4, 17, 10, 20], [13, 15, 20, 19], [8, 20, 15, 16]]:
		c.line(p[0], p[1], p[2], p[3], "O")
	c.rect(7, 3, 10, 11, "2")
	c.rect(7, 3, 10, 2, "4")
	c.rect(9, 7, 2, 2, "y")
	c.rect(13, 7, 2, 2, "y")
	c.line(9, 11, 14, 11, "1")
	return _done(c)


# --- Ovos, incubadora, moedas e reserva ---

## Casca com o padrão da espécie ("" = ovo liso, o de reserva dos ovos).
static func ovo(species: String) -> ArtCanvas:
	var c := _new()
	var look: Array = {
		"dragao_do_fim_filhote": ["P", "p", "y"], "lobo_negro_do_mar": ["N", "n", "c"],
		"serpente_basilisco": ["G", "g", "Y"], "tartaruga_de_cristal": ["X", "x", "h"],
		"litoral_qualquer_1": ["S", "z", "B"], "litoral_qualquer_2": ["I", "i", "h"],
		"litoral_qualquer_3": ["t", "E", "a"],
	}.get(species, ["a", "S", "a"])
	var half := [2, 4, 5, 6, 7, 7, 8, 8, 9, 9, 9, 9, 9, 9, 8, 8, 7, 6, 5, 3]
	for j in half.size():
		c.rect(12 - half[j], 2 + j, half[j] * 2, 1, look[0])
		c.rect(12 + half[j] - 3, 2 + j, 3, 1, look[1])
	var mark: String = look[2]
	match species:
		"dragao_do_fim_filhote":
			## Ziguezague de escamas.
			for x in range(3, 21):
				var y := 12 + absi(x % 6 - 3)
				c.px(x, y, mark)
				c.px(x, y + 1, mark)
		"lobo_negro_do_mar":
			## Duas ondas e a lua.
			for x in range(3, 21):
				c.px(x, 13 + (1 if x % 4 < 2 else 0), mark)
				c.px(x, 17 + (1 if x % 4 < 2 else 0), mark)
			c.stamp(8, 5, [".hh", "h..", "h..", ".hh"])
		"serpente_basilisco":
			## Duas serpentes em S.
			for y in range(5, 20):
				var dx: int = [0, 1, 2, 1, 0, -1][y % 6]
				c.rect(8 + dx, y, 2, 1, mark)
				c.rect(14 + dx, y, 2, 1, mark)
		"tartaruga_de_cristal":
			## Facetas do casco.
			c.poly([Vector2(12, 5), Vector2(16, 9), Vector2(12, 13), Vector2(8, 9)], mark)
			c.line(12, 13, 12, 20, mark)
			c.line(8, 9, 4, 14, mark)
			c.line(16, 9, 20, 14, mark)
		"litoral_qualquer_1":
			for p in [Vector2i(9, 6), Vector2i(14, 10), Vector2i(7, 13), Vector2i(12, 16), Vector2i(16, 17)]:
				c.rect(p.x, p.y, 3, 3, mark)
		"litoral_qualquer_2":
			for y in [7, 12, 17]:
				for x in range(4, 20):
					if c.filled(x, y):
						c.px(x, y, mark)
		"litoral_qualquer_3":
			for x in [8, 12, 16]:
				c.line(x, 3 if x == 12 else 6, x, 20, mark)
	if species != "":
		c.rect(7, 6, 2, 3, "h")
	return _done(c)


static func incubadora() -> ArtCanvas:
	var c := _new()
	c.ellipse(12, 11, 9, 10, "C")
	c.ellipse(12, 12, 4, 5, "a")
	c.ellipse(11, 10, 1.5, 2, "h")
	c.line(6, 6, 5, 11, "h")
	c.rect(2, 15, 20, 7, "W")
	c.rect(2, 15, 20, 2, "v")
	c.rect(5, 18, 3, 2, "y")
	c.rect(10, 18, 9, 2, "w")
	return _done(c)


## Baixa (14 px no meio) para caber na faixa do calendário sem reduzir.
static func moedas() -> ArtCanvas:
	var c := _new()
	for i in 3:
		c.ellipse(8, 16.0 - i * 3, 6, 2.6, "O")
		c.ellipse(8, 15.0 - i * 3, 6, 2.2, "y")
	c.ellipse(16.5, 14, 5, 5, "O")
	c.ellipse(16, 13.5, 4.2, 4.2, "y")
	c.line(16, 11, 16, 16, "Y")
	c.px(6, 8, "Y")
	c.px(7, 8, "Y")
	return _done(c)


## Trouxa de pano com "?": item novo ainda sem desenho.
static func reserva() -> ArtCanvas:
	var c := _new()
	c.poly([Vector2(7, 3), Vector2(11, 7), Vector2(13, 7), Vector2(17, 3), Vector2(15, 8)], "T")
	c.ellipse(12, 15, 9, 7.5, "t")
	c.rect(8, 7, 8, 2, "E")
	c.stamp(9, 11, [".hhhh.", "hh..hh", "....hh", "...hh.", "..hh..", "......", "..hh.."])
	return _done(c)
