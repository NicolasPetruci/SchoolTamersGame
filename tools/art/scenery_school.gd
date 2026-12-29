extends RefCounted
## Arte da ilha-escola (Story 9.3): pedra, madeira, gramado do pátio, o céu com
## nuvens e o penhasco da ilha voadora, e a fachada de cada lugar. Cada fachada
## tem telhado e emblema próprios, para ser reconhecida pela forma. As portas
## têm no máximo 28 px de largura: a colisão do lugar é um círculo pequeno e uma
## fachada larga deixaria o aluno "dentro da parede".

const Canvas := preload("res://tools/art/art_canvas.gd")
const Ground := preload("res://tools/art/ground_tools.gd")
const StudentArt := preload("res://common/student_art.gd")

const TILES := "res://assets/art/tiles/"
const PROPS := "res://assets/art/props/"


static func build() -> void:
	_stone()
	_wood()
	_lawn()
	Ground.fringe([[0.22, "G"], [0.07, "l"], [0.07, "g"]], 0.20, 13).save(TILES + "escola_borda_gramado.png")
	Ground.fringe([[0.10, "4"], [0.10, "3"], [0.08, "1"]], 0.03, 15).save(TILES + "escola_beira.png")
	_sky()
	_cliff()
	_cloud()
	_classrooms()
	_shop()
	_canteen()
	_dorm()
	_observatory()
	_library()
	_fountain()
	_arenas()
	_principal()
	_dock()
	_incubator()
	_stable()
	_straw()
	_nest("escola_ninho", &"vazio")
	_nest("escola_ninho_ovo", &"ovo")
	_nest("escola_ninho_marca", &"marca")
	_broken_door()
	_wrapped_egg()


## Lajes grandes (4 por célula), com o rejunte seguindo a grade.
static func _stone() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		for y in 16:
			for x in 32:
				var u := x / 2 + y
				var v := x / 2 - y + 16
				var slab := Canvas.noise(u / 8, v / 8, 100 + variant) % 3
				var key: String = ["3", "3", "2"][slab]
				if u % 8 == 0 or v % 8 == 0:
					key = "1" if (u + v) % 7 != 0 else "2"
				elif u % 8 == 1:
					key = "4" if slab == 0 else "3"
				Ground.dot(canvas, ox, 0, x, y, key)
		Ground.scatter(canvas, ox, 0, ["2"], 3, 110 + variant)
		if variant == 2:
			Ground.scatter(canvas, ox, 0, ["1..", ".11"], 1, 120)
	canvas.save(TILES + "escola_pedra.png")


static func _wood() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		for y in 16:
			for x in 32:
				var u := x / 2 + y
				var v := x / 2 - y + 32
				var board := u / 4
				var key := "v" if Canvas.noise(board, 0, 130 + variant) % 3 != 0 else "W"
				if u % 4 == 0 or (v + board * 7 + variant * 5) % 17 == 0:
					key = "w"
				elif u % 4 == 1 and Canvas.noise(v / 3, board, variant) % 4 == 0:
					key = "V"
				Ground.dot(canvas, ox, 0, x, y, key)
	canvas.save(TILES + "escola_madeira.png")


## Gramado do pátio: aparado, com florzinhas; diferente do capim do litoral.
static func _lawn() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "G")
		Ground.scatter(canvas, ox, 0, ["l.", ".l"], 7, 140 + variant)
		Ground.scatter(canvas, ox, 0, ["g"], 6, 150 + variant)
		if variant > 0:
			Ground.scatter(canvas, ox, 0, [".h.", "hyh", ".h."] if variant == 1 else ["Y"], variant, 160)
	canvas.save(TILES + "escola_gramado.png")


## O céu em volta da ilha: azul de entardecer, com fiapos e estrelas.
static func _sky() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		Ground.fill(canvas, variant * 32, 0, "k")
	Ground.scatter(canvas, 32, 0, ["..KKK...", "KKKKKKKK"], 1, 170)
	Ground.scatter(canvas, 64, 0, ["h"], 2, 171)
	Ground.scatter(canvas, 64, 0, ["KKK"], 2, 172)
	canvas.save(TILES + "escola_ceu.png")


## A rocha sob as beiradas da frente: coluna 0 o lado esquerdo, 1 o direito,
## 2 os dois (o bico). Folha 32x32, com o chão nas linhas 0 a 15.
static func _cliff() -> void:
	var canvas := Canvas.new(96, 32)
	for column in 3:
		var ox := column * 32
		for x in 32:
			var left := x < 16
			if (left and column == 1) or (not left and column == 0):
				continue
			## Aresta de baixo do losango nesta coluna de pixels.
			var edge := 8 + x / 2 if left else 8 + (31 - x) / 2
			var depth := 9 + Canvas.noise(x / 3, column, 180) % 7
			for y in range(edge, mini(edge + depth, 32)):
				var key := "2" if left else "1"
				if y == edge:
					key = "4" if left else "3"
				elif y < edge + 3:
					key = "E" if left else "e"
				elif Canvas.noise(x / 2, y / 3, 190) % 5 == 0:
					key = "1" if left else "o"
				if y >= edge + depth - 1:
					key = "o"
				canvas.px(ox + x, y, key)
	canvas.save(TILES + "escola_penhasco.png")


static func _cloud() -> void:
	var canvas := Canvas.new(48, 24)
	for blob: Array in [[12.0, 15.0, 11.0, 6.0], [24.0, 11.0, 12.0, 9.0], [36.0, 15.0, 10.0, 6.0], [24.0, 17.0, 20.0, 5.0]]:
		canvas.ellipse(blob[0], blob[1], blob[2], blob[3], "K")
	for blob: Array in [[11.0, 13.0, 8.0, 4.0], [23.0, 8.0, 9.0, 5.0], [35.0, 13.0, 6.0, 3.0]]:
		canvas.ellipse(blob[0], blob[1], blob[2], blob[3], "h")
	canvas.save(PROPS + "escola_nuvem.png")


## Base comum das fachadas: parede de frente, soleira e porta.
static func _facade(canvas: Canvas, wall: String, shade: String, top: int, door: String) -> void:
	var w := canvas.width
	var bottom := canvas.height - 3
	canvas.rect(3, top, w - 6, bottom - top, wall)
	canvas.rect(w - 7, top, 4, bottom - top, shade)
	canvas.rect(1, bottom, w - 2, 2, "2")
	canvas.rect(1, bottom, w - 2, 1, "4")
	var cx := w / 2
	canvas.rect(cx - 5, bottom - 14, 10, 14, "o")
	canvas.rect(cx - 4, bottom - 13, 8, 13, door)
	canvas.rect(cx - 4, bottom - 13, 1, 13, "V" if door == "v" else wall)
	canvas.px(cx + 2, bottom - 6, "Y")


static func _window(canvas: Canvas, x: int, y: int, glass: String = "Y") -> void:
	canvas.rect(x, y, 5, 6, "o")
	canvas.rect(x + 1, y + 1, 3, 4, glass)
	canvas.rect(x + 1, y + 3, 3, 1, "w")


static func _gable(canvas: Canvas, roof: String, shade: String, base: int, apex: int) -> void:
	var w := canvas.width
	canvas.poly([Vector2(0, base), Vector2(w / 2.0, apex), Vector2(w / 2.0, base)], roof)
	canvas.poly([Vector2(w / 2.0, apex), Vector2(w, base), Vector2(w / 2.0, base)], shade)
	canvas.rect(0, base, w, 2, shade)


## Salas: casa de aula com sineta no alto e quadro-negro ao lado da porta.
static func _classrooms() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "T", "t", 18, "v")
	_gable(canvas, "R", "r", 16, 7)
	canvas.rect(11, 1, 6, 8, "h")
	canvas.rect(12, 3, 4, 5, "o")
	canvas.stamp(12, 3, [".yy.", "yyyO", "yyyO", ".OO."])
	canvas.rect(10, 0, 8, 2, "r")
	canvas.rect(4, 22, 7, 8, "w")
	canvas.rect(5, 23, 5, 6, "g")
	canvas.stamp(5, 24, ["h.h..", ".....", "hhh.."])
	_window(canvas, 19, 23)
	canvas.outline()
	canvas.save(PROPS + "escola_salas.png")


## Loja do Teo: toldo listrado e a placa da moeda.
static func _shop() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "O", "R", 14, "W")
	canvas.rect(3, 11, 22, 3, "W")
	canvas.stamp(9, 1, ["..yyyyyy..", ".yYYyyyyO.", "yYyywwyyyO", "yYywyyyyyO", "yYyywwyyyO", "yYyyyywyyO", ".yyywwyyO.", "..OOOOOO.."])
	for i in 6:
		var stripe := "R" if i % 2 == 0 else "h"
		canvas.rect(2 + i * 4, 14, 4, 6, stripe)
		canvas.rect(3 + i * 4, 20, 2, 2, stripe)
	canvas.rect(4, 26, 6, 6, "v")
	canvas.stamp(4, 24, [".RR.LL", "RRRLLL"])
	canvas.outline()
	canvas.save(PROPS + "escola_loja.png")


## Cantina: chaminé fumegando e a placa do caldeirão.
static func _canteen() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "a", "s", 19, "W")
	_gable(canvas, "O", "R", 18, 10)
	canvas.rect(20, 7, 4, 8, "R")
	canvas.rect(19, 6, 6, 2, "4")
	canvas.stamp(19, 0, [".hh..", "hhhh.", ".hhhh", "..hh."])
	canvas.line(17, 14, 21, 9, "V")
	canvas.ellipse(14.0, 17.0, 6.0, 5.0, "n")
	canvas.rect(7, 13, 14, 2, "3")
	canvas.rect(7, 13, 14, 1, "4")
	canvas.stamp(10, 8, [".h...h.", "h...h..", ".h...h."])
	canvas.stamp(10, 16, ["N", "N", ".N"])
	_window(canvas, 4, 25)
	_window(canvas, 19, 25)
	canvas.outline()
	canvas.save(PROPS + "escola_cantina.png")


## Dormitório: telhado azul-noite, muitas janelas e a lua no frontão.
static func _dorm() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "K", "k", 14, "v")
	_gable(canvas, "N", "n", 13, 2)
	canvas.stamp(11, 5, ["..YYY.", ".YY...", "YY....", "YY....", ".YY...", "..YYY."])
	for y: int in [16]:
		for x: int in [5, 12, 19]:
			_window(canvas, x, y)
	_window(canvas, 4, 27, "c")
	_window(canvas, 19, 27)
	canvas.outline()
	canvas.save(PROPS + "escola_dormitorio.png")


## Observatório: cúpula com a fenda e a luneta apontando para as estrelas.
static func _observatory() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "4", "3", 19, "p")
	canvas.ellipse(14.0, 18.0, 13.0, 12.0, "P")
	canvas.ellipse(10.0, 14.0, 6.0, 6.0, "K")
	canvas.rect(1, 18, 26, 14 + 0, ".")
	canvas.rect(3, 19, 22, 18, "4")
	canvas.rect(21, 19, 4, 18, "3")
	canvas.rect(1, 18, 26, 2, "y")
	canvas.poly([Vector2(13, 16), Vector2(22, 2), Vector2(27, 5), Vector2(18, 18)], "n")
	canvas.line(15, 14, 23, 3, "N")
	canvas.line(23, 2, 27, 5, "y")
	canvas.stamp(3, 1, [".y.", "yYy", ".y."])
	canvas.rect(9, 23, 10, 14, "o")
	canvas.rect(10, 24, 8, 13, "p")
	canvas.px(16, 31, "Y")
	canvas.stamp(11, 26, ["..y..", ".yYy.", "..y.."])
	canvas.rect(1, 37, 26, 2, "2")
	canvas.outline()
	canvas.save(PROPS + "escola_observatorio.png")


## Biblioteca: colunas, frontão e um livro aberto.
static func _library() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "E", "e", 16, "w")
	_gable(canvas, "T", "t", 14, 2)
	canvas.stamp(8, 7, [".hhhh..hhhh.", "h1111hh1111h", "hhhhhhhhhhhh", "h1111hh1111h", "hhhhhwwhhhhh", "RRRRRwwRRRRR"])
	for x: int in [4, 21]:
		canvas.rect(x, 18, 3, 19, "h")
		canvas.rect(x + 2, 18, 1, 19, "3")
		canvas.rect(x - 1, 17, 5, 2, "4")
	canvas.rect(3, 15, 22, 2, "4")
	canvas.outline()
	canvas.save(PROPS + "escola_biblioteca.png")


## Pátio: o chafariz (não é porta, é o centro da escola).
static func _fountain() -> void:
	var canvas := Canvas.new(28, 30)
	canvas.ellipse(14.0, 23.0, 13.0, 6.0, "2")
	canvas.ellipse(14.0, 21.0, 13.0, 5.5, "4")
	canvas.ellipse(14.0, 21.0, 11.0, 4.0, "B")
	canvas.stamp(5, 20, ["..cc......cc..", ".c..cc..cc..c."])
	canvas.rect(12, 9, 4, 13, "3")
	canvas.rect(12, 9, 1, 13, "4")
	canvas.ellipse(14.0, 10.0, 6.0, 2.5, "4")
	canvas.stamp(8, 1, ["......C.....", "....cCCCc...", "...c..C..c..", "..c...C...c.", "..c...y...c.", ".c...yYy...c", ".c....y....c", "c..........."])
	canvas.outline()
	canvas.save(PROPS + "escola_patio.png")


## Arenas: arco de pedra com ameias, bandeira e duas espadas cruzadas.
static func _arenas() -> void:
	var canvas := Canvas.new(28, 40)
	canvas.rect(2, 12, 24, 25, "3")
	canvas.rect(20, 12, 6, 25, "2")
	for x: int in [2, 9, 16, 22]:
		canvas.rect(x, 8, 4, 5, "3")
		canvas.rect(x, 8, 4, 1, "4")
	for y: int in [17, 23, 29]:
		canvas.line(2, y, 25, y, "2")
	canvas.rect(1, 37, 26, 2, "2")
	## Arco.
	canvas.ellipse(14.0, 28.0, 7.0, 7.0, "o")
	canvas.rect(7, 28, 14, 9, "o")
	canvas.ellipse(14.0, 29.0, 5.0, 5.0, "r")
	canvas.rect(9, 29, 10, 8, "r")
	canvas.stamp(8, 14, ["hh........hh", "hhh......hhh", ".hhh....hhh.", "..hhh..hhh..", "...hhhhhh...", "....hhhh....", "...hhhhhh...", ".yyhh..hhyy.", "..yy....yy..", ".WW......WW."])
	canvas.rect(14, 0, 1, 8, "w")
	canvas.stamp(15, 0, ["RRRRRR", "RRRRR.", "RRRR..", "RRRRR."])
	canvas.outline()
	canvas.save(PROPS + "escola_arenas.png")


## Direção: porta dupla dourada, frontão alto com a estrela e estandartes.
static func _principal() -> void:
	var canvas := Canvas.new(28, 40)
	_facade(canvas, "P", "p", 15, "w")
	_gable(canvas, "p", "n", 14, 0)
	canvas.stamp(10, 3, ["...yy...", "...YY...", "yyYYYYyy", ".yYYYYy.", "..yYYy..", ".yy..yy."])
	canvas.rect(8, 21, 12, 16, "o")
	canvas.rect(9, 22, 5, 15, "W")
	canvas.rect(15, 22, 4, 15, "w")
	canvas.line(8, 21, 19, 21, "y")
	canvas.px(12, 30, "Y")
	canvas.px(16, 30, "Y")
	for x: int in [3, 21]:
		canvas.stamp(x, 17, ["yyyy", "RRRr", "RYRr", "RRRr", "RRRr", "RRRr", "R..r"])
	canvas.outline()
	canvas.save(PROPS + "escola_direcao.png")


## Cais da escola: passadiço de madeira e um barco voador com balão.
static func _dock() -> void:
	var canvas := Canvas.new(32, 42)
	canvas.ellipse(16.0, 9.0, 13.0, 8.0, "R")
	canvas.ellipse(16.0, 9.0, 7.0, 8.0, "h")
	canvas.ellipse(16.0, 9.0, 2.5, 8.0, "R")
	canvas.ellipse(10.0, 6.0, 3.0, 2.0, "O")
	canvas.line(6, 13, 10, 22, "w")
	canvas.line(26, 13, 22, 22, "w")
	canvas.poly([Vector2(5, 21), Vector2(27, 21), Vector2(23, 28), Vector2(9, 28)], "v")
	canvas.rect(5, 21, 22, 2, "V")
	canvas.line(8, 25, 24, 25, "W")
	for x: int in [2, 27]:
		canvas.rect(x, 27, 3, 13, "W")
		canvas.rect(x, 27, 1, 13, "v")
		canvas.rect(x, 26, 3, 2, "V")
	canvas.rect(4, 33, 24, 4, "v")
	canvas.rect(4, 36, 24, 1, "w")
	for x: int in [9, 15, 21]:
		canvas.rect(x, 33, 1, 3, "W")
	canvas.outline()
	canvas.save(PROPS + "escola_cais.png")


## Incubadora: cúpula de vidro com o ovo, sobre a base com a luz de aquecer.
static func _incubator() -> void:
	var canvas := Canvas.new(28, 34)
	canvas.ellipse(14.0, 16.0, 11.0, 13.0, "c")
	canvas.rect(2, 22, 24, 8, ".")
	canvas.ellipse(14.0, 16.0, 6.0, 8.0, "h")
	canvas.stamp(12, 12, [".OO..", ".OO..", ".....", "...OO", "O..OO"])
	canvas.line(6, 12, 9, 7, "C")
	canvas.line(6, 15, 6, 17, "C")
	canvas.ellipse(14.0, 4.0, 3.0, 2.0, "y")
	canvas.rect(3, 22, 22, 8, "W")
	canvas.rect(3, 22, 22, 2, "V")
	canvas.rect(20, 24, 5, 6, "w")
	canvas.stamp(8, 25, ["OY...OY...OY", "RO...RO...RO"])
	canvas.rect(5, 30, 4, 3, "w")
	canvas.rect(19, 30, 4, 3, "w")
	canvas.outline()
	canvas.save(PROPS + "escola_incubadora.png")


## Estábulo: telheiro de madeira com cerca, palha e ferradura.
static func _stable() -> void:
	var canvas := Canvas.new(28, 36)
	canvas.rect(3, 13, 22, 20, "w")
	canvas.rect(3, 13, 2, 21, "v")
	canvas.rect(23, 13, 2, 21, "W")
	_gable(canvas, "v", "W", 12, 2)
	canvas.stamp(11, 5, [".4444.", "44..44", "4....4", "44..44", ".4..4."])
	canvas.stamp(5, 26, ["....y....yy.......", "..yyYy..yYYy..y...", ".yYYyyyyyYyyyyYy..", "yyyOyyOyyyyOyyyyyO"])
	for x: int in [3, 10, 17, 23]:
		canvas.rect(x, 23, 2, 11, "v")
	canvas.rect(3, 25, 22, 2, "V")
	canvas.rect(3, 30, 22, 2, "v")
	canvas.outline()
	canvas.save(PROPS + "escola_estabulo.png")


## Palha espalhada pelo chão (Story 10.4).
static func _straw() -> void:
	var canvas := Canvas.new(28, 12)
	for i in 34:
		var x := 2 + Canvas.noise(i, 1, 41) % 23
		var y := 2 + Canvas.noise(i, 2, 41) % 8
		var dx := 2 + Canvas.noise(i, 3, 41) % 3
		var dy := Canvas.noise(i, 4, 41) % 3 - 1
		canvas.line(x, y, x + dx, y + dy, ["y", "O", "Y", "t"][i % 4])
	canvas.save(PROPS + "escola_palha.png")


## Um ninho de palha: vazio, com um ovo, ou com a marca de um ovo que sumiu (o
## magenta vira a cor da espécie no palco).
static func _nest(file_name: String, kind: StringName) -> void:
	var canvas := Canvas.new(24, 22)
	canvas.ellipse(12.0, 16.0, 11.0, 5.0, "O")
	canvas.ellipse(12.0, 15.0, 10.0, 4.0, "y")
	canvas.ellipse(12.0, 15.0, 7.0, 2.5, "e")
	for i in 12:
		var x := 2 + i * 2 - (i % 3)
		canvas.line(x, 17 + i % 3, x + 2, 16 + (i + 1) % 4, "t" if i % 2 == 0 else "Y")
	if kind == &"ovo":
		canvas.ellipse(12.0, 11.0, 5.0, 6.5, "o")
		canvas.ellipse(12.0, 11.0, 4.0, 5.5, "h")
		canvas.stamp(10, 8, [".C...", "...C.", "C...."])
	canvas.outline()
	if kind == &"marca":
		_ghost_egg(canvas)
	canvas.save(PROPS + file_name + ".png")


## O ovo roubado no pano, para o cais (Story 10.5): a casca à mostra em magenta,
## que o palco pinta com a cor da espécie.
static func _wrapped_egg() -> void:
	var canvas := Canvas.new(20, 22)
	canvas.ellipse(10.0, 10.0, 6.0, 8.0, "h")
	for y in canvas.height:
		for x in canvas.width:
			if canvas.filled(x, y):
				var lit := Vector2(x - 8, y - 6).length() < 5.0
				canvas.image.set_pixel(x, y, Color("#ff00ff") if lit else Color("#aa00aa"))
	canvas.ellipse(7.5, 6.0, 1.5, 2.0, "h")
	canvas.poly([Vector2(2, 11), Vector2(8, 15), Vector2(18, 10), Vector2(17, 19), Vector2(10, 21), Vector2(3, 19)], "t")
	canvas.line(3, 13, 9, 17, "T")
	canvas.line(9, 17, 16, 13, "E")
	canvas.line(5, 19, 14, 19, "E")
	canvas.poly([Vector2(1, 8), Vector2(5, 12), Vector2(2, 14)], "T")
	canvas.outline()
	canvas.save(PROPS + "escola_ovo_embrulho.png")


## O ovo que falta: o vulto dele sobre o ninho, pontilhado por dentro e contornado
## na cor da espécie, e duas lascas de casca caídas.
static func _ghost_egg(canvas: Canvas) -> void:
	var center := Vector2(12.0, 10.5)
	for y in canvas.height:
		for x in canvas.width:
			var away := Vector2((x + 0.5 - center.x) / 5.5, (y + 0.5 - center.y) / 7.0).length()
			if away > 1.0:
				continue
			if away > 0.76:
				canvas.image.set_pixel(x, y, StudentArt.KEY_LIGHT)
			elif (x + y) % 2 == 0:
				canvas.image.set_pixel(x, y, StudentArt.KEY_DARK)
	for point: Vector2i in [Vector2i(19, 16), Vector2i(20, 16), Vector2i(20, 17), Vector2i(3, 18), Vector2i(4, 18)]:
		canvas.image.set_pixelv(point, StudentArt.KEY_LIGHT)


## A porta da incubadora arrombada: o batente de pé, o vão escuro e a folha
## caída de lado, presa por uma dobradiça.
static func _broken_door() -> void:
	var canvas := Canvas.new(36, 44)
	canvas.rect(5, 6, 22, 37, "2")
	canvas.rect(8, 10, 16, 33, "n")
	canvas.rect(3, 4, 26, 3, "3")
	canvas.poly([Vector2(20, 16), Vector2(33, 22), Vector2(30, 42), Vector2(16, 36)], "W")
	canvas.line(22, 19, 19, 35, "w")
	canvas.line(27, 21, 24, 38, "w")
	canvas.line(20, 16, 33, 22, "v")
	canvas.rect(23, 14, 4, 3, "4")
	canvas.px(28, 30, "Y")
	canvas.line(9, 41, 13, 38, "v")
	canvas.line(12, 43, 18, 42, "V")
	canvas.line(3, 42, 6, 40, "W")
	canvas.outline()
	canvas.save(PROPS + "escola_porta_arrombada.png")
