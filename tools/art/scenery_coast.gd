extends RefCounted
## Arte do litoral e da Vila Allegria (Story 9.3): chão, transições, névoa e
## objetos. A vila é alegre (casas claras, telhados de cor), o litoral é claro e
## o cânion, fundo e escuro. A areia (litoral_areia.png) continua a do
## build_art.gd.

const Canvas := preload("res://tools/art/art_canvas.gd")
const Ground := preload("res://tools/art/ground_tools.gd")

const TILES := "res://assets/art/tiles/"
const PROPS := "res://assets/art/props/"
const SEA_FRAMES := 3


static func build() -> void:
	_sea()
	_grass("litoral_grama.png", "l", [["G..", ".G."], ["L"], ["G.G", ".G."]], [5, 4, 3], 11)
	_grass("litoral_mato.png", "G", [["L.L", "l.l", ".g."], ["l", "g"], ["g.g", ".g."]], [4, 5, 4], 23)
	_tufts()
	_path()
	_plaza()
	_planks("litoral_cais.png", "V", "v", "W", false)
	_planks("litoral_ponte.png", "v", "W", "w", true)
	_canyon()
	Ground.fringe([[0.14, "C"], [0.12, "c"], [0.08, "C"]], 0.12, 3).save(TILES + "litoral_espuma.png")
	Ground.fringe([[0.26, "l"], [0.08, "L"], [0.07, "G"]], 0.22, 5).save(TILES + "litoral_borda_grama.png")
	Ground.fringe([[0.12, "4"], [0.08, "3"], [0.07, "2"]], 0.04, 7).save(TILES + "vila_borda.png")
	Ground.fringe([[0.10, "t"], [0.12, "E"], [0.14, "e"]], 0.16, 9).save(TILES + "litoral_borda_canion.png")
	_fog()
	_tree()
	_rock()
	_house("vila_casa_1.png", "h", "4", "R", "r")
	_house("vila_casa_2.png", "a", "s", "x", "n")
	_house("vila_casa_3.png", "C", "K", "O", "r")
	_stall()
	_barrier()
	_boat()
	_nest(true)
	_nest(false)


## Mar: 3 variações por linha de quadros; as cristas andam devagar.
static func _sea() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16 * SEA_FRAMES)
	for variant in Ground.VARIANTS:
		for frame in SEA_FRAMES:
			var ox := variant * 32
			var oy := frame * 16
			Ground.fill(canvas, ox, oy, "B")
			Ground.scatter(canvas, ox, oy, ["bbb"], 4, 31 + variant)
			for wave in 3:
				var x: int = 5 + Canvas.noise(wave, 4, 40 + variant) % 16 + [0, 2, 1][frame]
				var y := 3 + wave * 4 + (variant % 2)
				for i in 5:
					Ground.dot(canvas, ox, oy, x + i, y - (1 if i == 1 or i == 2 else 0), "c")
				if (wave + frame) % 3 == 0:
					Ground.dot(canvas, ox, oy, x + 1, y - 1, "C")
					Ground.dot(canvas, ox, oy, x + 2, y - 1, "C")
	canvas.save(TILES + "litoral_mar.png")


static func _grass(file: String, base: String, marks: Array, counts: Array, seed_value: int) -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		Ground.fill(canvas, variant * 32, 0, base)
		for i in marks.size():
			Ground.scatter(canvas, variant * 32, 0, marks[i], counts[i] + variant % 2, seed_value + variant * 7 + i)
	canvas.save(TILES + file)


## Mato alto: touceiras que passam do losango (folha 32x32, chão nas linhas
## 16 a 31). É o que separa o mato da grama pela forma, não só pela cor.
static func _tufts() -> void:
	var tuft := [
		"..o...o..",
		".oLo.oLo.",
		".oLooolo.",
		"oLoloLlo.",
		"oloLlloLo",
		"ogllglllo",
		".ogglggo.",
		"..ooooo..",
	]
	var canvas := Canvas.new(32 * Ground.VARIANTS, 32)
	var spots := [[[3, 15], [14, 12], [20, 18], [10, 21]], [[7, 12], [18, 15], [2, 18], [15, 21]], [[11, 14], [1, 17], [21, 15], [12, 20]]]
	for variant in Ground.VARIANTS:
		for spot: Array in spots[variant]:
			canvas.stamp(variant * 32 + spot[0], spot[1], tuft)
	canvas.save(TILES + "litoral_mato_alto.png")


static func _path() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "t")
		Ground.scatter(canvas, ox, 0, ["TT"], 8, 51 + variant)
		Ground.scatter(canvas, ox, 0, ["E"], 6, 61 + variant)
		Ground.scatter(canvas, ox, 0, ["44.", "222"], 1 + variant % 2, 71 + variant)
	canvas.save(TILES + "litoral_caminho.png")


## Calçamento da vila: pedrinhas arredondadas em fileiras desencontradas.
static func _plaza() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "z")
		for row in 5:
			for col in 7:
				var x := col * 6 - (3 if row % 2 == 1 else 0)
				var y := row * 4 - 1
				var tone := ["s", "S", "4", "S"][Canvas.noise(col, row, 80 + variant) % 4] as String
				for i in 5:
					for j in 3:
						if (i == 0 or i == 4) and (j == 0 or j == 2):
							continue
						Ground.dot(canvas, ox, 0, x + i, y + j, "a" if j == 0 else tone)
	canvas.save(TILES + "vila_calcamento.png")


## Tábuas inclinadas como a grade isométrica; `across` vira a direção (ponte) e
## põe os cabos nas bordas.
static func _planks(file: String, light: String, mid: String, dark: String, across: bool) -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		for y in 16:
			for x in 32:
				var u := (x / 2 - y + 32) if across else (x / 2 + y)
				var v := (x / 2 + y) if across else (x / 2 - y + 32)
				var board := u / 4
				var key := mid if (board + variant) % 3 == 0 else light
				if u % 4 == 0:
					key = dark
				elif (v + board * 5 + variant * 3) % 13 == 0:
					key = dark
				elif u % 4 == 2 and Canvas.noise(v, board, variant) % 5 == 0:
					key = mid
				Ground.dot(canvas, ox, 0, x, y, key)
		if across:
			for y in 16:
				for x in 32:
					if Ground.inside(x, y) and (Ground.edge_distance(x, y, Ground.NE) < 0.12 or Ground.edge_distance(x, y, Ground.SW) < 0.12):
						canvas.px(ox + x, y, "w")
	canvas.save(TILES + file)


static func _canyon() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "o")
		Ground.scatter(canvas, ox, 0, ["eeeee", ".ee.."], 3, 91 + variant)
		Ground.scatter(canvas, ox, 0, ["ppp"], 4, 95 + variant)
		Ground.scatter(canvas, ox, 0, ["E"], 2, 97 + variant)
	canvas.save(TILES + "litoral_canion.png")


## Névoa: coluna 0 cheia, coluna 1 a borda em volta do aluno (meio aberta por
## pontilhado transparente).
static func _fog() -> void:
	var canvas := Canvas.new(64, 16)
	for y in 16:
		for x in 32:
			if not Ground.inside(x, y):
				continue
			var tone := Color(0.13, 0.15, 0.23, 0.97)
			if Canvas.noise(x / 2, y, 5) % 11 == 0:
				tone = Color(0.17, 0.19, 0.29, 0.97)
			canvas.image.set_pixel(x, y, tone)
			canvas.image.set_pixel(32 + x, y, Color(tone, 0.55))
	canvas.save(TILES + "litoral_nevoa.png")


## Árvore do litoral: copa em tufos sobre um tronco curto. 28x36.
static func _tree() -> void:
	var canvas := Canvas.new(28, 36)
	canvas.rect(12, 22, 5, 11, "W")
	canvas.rect(12, 22, 1, 11, "v")
	canvas.rect(16, 22, 1, 11, "w")
	canvas.stamp(9, 32, ["..wWvWWww..", "ww.......ww"])
	for blob: Array in [[9.0, 16.0, 8.0, 7.0], [19.0, 17.0, 8.0, 7.0], [14.0, 9.0, 9.0, 8.0], [14.0, 19.0, 9.0, 6.0]]:
		canvas.ellipse(blob[0], blob[1], blob[2], blob[3], "g")
	for blob: Array in [[8.0, 14.0, 6.0, 5.0], [18.0, 15.0, 6.0, 5.0], [13.0, 8.0, 7.0, 6.0]]:
		canvas.ellipse(blob[0], blob[1], blob[2], blob[3], "G")
	for leaf: Array in [[8, 6], [12, 3], [6, 12], [17, 12], [11, 13], [15, 7], [5, 16], [20, 16], [13, 18]]:
		canvas.stamp(leaf[0], leaf[1], [".ll", "lL."])
	canvas.outline()
	canvas.save(PROPS + "litoral_arvore.png")


## Pedra grande e uma pequena encostada. 24x20.
static func _rock() -> void:
	var canvas := Canvas.new(24, 20)
	canvas.poly([Vector2(3, 17), Vector2(2, 11), Vector2(6, 4), Vector2(13, 2), Vector2(18, 7), Vector2(19, 17)], "2")
	canvas.poly([Vector2(3, 11), Vector2(6, 4), Vector2(13, 2), Vector2(10, 9)], "4")
	canvas.poly([Vector2(10, 9), Vector2(13, 2), Vector2(18, 7), Vector2(14, 11)], "3")
	canvas.poly([Vector2(13, 17), Vector2(14, 11), Vector2(18, 7), Vector2(19, 17)], "1")
	canvas.line(8, 12, 10, 15, "1")
	canvas.ellipse(19.0, 15.5, 4.0, 3.0, "2")
	canvas.stamp(17, 13, [".44", "4.."])
	canvas.outline()
	canvas.stamp(2, 17, [".GlG", "gGgg"])
	canvas.save(PROPS + "litoral_pedra.png")


## Casa de 2x2 células: paredes em isométrico, porta à esquerda, janela à
## direita e telhado de quatro águas. 64x56; o canto de baixo fica na linha 55.
static func _house(file: String, wall: String, wall_shade: String, roof: String, roof_shade: String) -> void:
	var canvas := Canvas.new(64, 56)
	canvas.poly([Vector2(6, 40), Vector2(32, 53), Vector2(32, 35), Vector2(6, 22)], wall)
	canvas.poly([Vector2(32, 53), Vector2(58, 40), Vector2(58, 22), Vector2(32, 35)], wall_shade)
	canvas.line(6, 39, 31, 52, "z")
	canvas.line(32, 52, 57, 39, "z")
	## Porta.
	canvas.poly([Vector2(13, 44), Vector2(21, 48), Vector2(21, 34), Vector2(13, 30)], "W")
	canvas.line(13, 30, 13, 43, "v")
	canvas.line(13, 30, 20, 34, "w")
	canvas.px(19, 40, "y")
	## Janelas com moldura.
	for x0: int in [39, 49]:
		var y0 := 41 - (x0 - 39) / 2
		canvas.poly([Vector2(x0, y0), Vector2(x0 + 7, y0 - 3.5), Vector2(x0 + 7, y0 - 11.5), Vector2(x0, y0 - 8)], "w")
		canvas.poly([Vector2(x0 + 1, y0 - 1.5), Vector2(x0 + 6, y0 - 4), Vector2(x0 + 6, y0 - 10), Vector2(x0 + 1, y0 - 7.5)], "c")
		canvas.line(x0 + 1, y0 - 7, x0 + 3, y0 - 8, "C")
		canvas.line(x0, y0 + 1, x0 + 7, y0 - 3, "4")
	## Telhado.
	var apex := Vector2(32, 2)
	canvas.poly([Vector2(1, 22), Vector2(32, 39), apex], roof)
	canvas.poly([Vector2(32, 39), Vector2(63, 22), apex], roof_shade)
	for course in range(1, 6):
		var t := course / 6.0
		var a := Vector2(1, 22).lerp(apex, t)
		var m := Vector2(32, 39).lerp(apex, t)
		var b := Vector2(63, 22).lerp(apex, t)
		canvas.line(int(a.x), int(a.y), int(m.x), int(m.y), roof_shade)
		canvas.line(int(m.x), int(m.y), int(b.x), int(b.y), "o")
	canvas.line(1, 22, 32, 39, "o")
	canvas.line(32, 39, 63, 22, "o")
	canvas.line(32, 39, 32, 3, "o")
	## Chaminé.
	canvas.rect(42, 6, 5, 9, "R")
	canvas.rect(45, 6, 2, 9, "r")
	canvas.rect(41, 5, 7, 2, "4")
	canvas.outline()
	canvas.save(PROPS + file)


## Barraca: toldo listrado, dois postes e o balcão com peixe, conchas e um ovo.
static func _stall() -> void:
	var canvas := Canvas.new(32, 36)
	canvas.rect(4, 10, 2, 24, "W")
	canvas.rect(26, 10, 2, 24, "W")
	canvas.rect(5, 24, 22, 10, "v")
	canvas.rect(5, 29, 22, 1, "W")
	canvas.rect(5, 32, 22, 2, "W")
	canvas.rect(3, 21, 26, 3, "V")
	canvas.stamp(7, 18, ["..ccc...", "cccccc.c", ".ccbccc.", "..ccc..c"])
	canvas.stamp(16, 19, [".aR.", "aRaR"])
	canvas.stamp(22, 16, [".hh.", "hhhh", "hyhh", "hhyh", ".hh."])
	for i in 6:
		var stripe := "R" if i % 2 == 0 else "h"
		canvas.rect(1 + i * 5, 3, 5, 6, stripe)
		canvas.rect(2 + i * 5, 9, 3, 2, stripe)
		canvas.rect(1 + i * 5, 2, 5, 1, "r" if i % 2 == 0 else "4")
	canvas.outline()
	canvas.save(PROPS + "vila_barraca.png")


## Cavalete da ponte interditada: listras douradas e escuras. 32x20.
static func _barrier() -> void:
	var canvas := Canvas.new(32, 20)
	canvas.rect(5, 3, 3, 15, "W")
	canvas.rect(24, 3, 3, 15, "W")
	for y: int in [4, 11]:
		for x in range(2, 30):
			for j in 4:
				canvas.px(x, y + j, "y" if (x + j) / 4 % 2 == 0 else "n")
	canvas.outline()
	canvas.save(PROPS + "vila_barreira.png")


## Barco do cais (o ponto de volta): casco, mastro e vela. 36x34.
static func _boat() -> void:
	var canvas := Canvas.new(36, 34)
	canvas.rect(17, 3, 2, 22, "w")
	canvas.poly([Vector2(19, 5), Vector2(32, 20), Vector2(19, 21)], "h")
	canvas.line(19, 12, 24, 13, "4")
	canvas.line(19, 17, 29, 18, "4")
	canvas.poly([Vector2(16, 8), Vector2(7, 21), Vector2(16, 21)], "a")
	canvas.stamp(19, 2, ["RRRR", "RRR.", "R..."])
	canvas.poly([Vector2(2, 23), Vector2(34, 23), Vector2(29, 31), Vector2(8, 31)], "v")
	canvas.rect(2, 23, 32, 2, "V")
	canvas.line(5, 27, 31, 27, "W")
	canvas.line(8, 30, 29, 30, "w")
	canvas.outline()
	canvas.stamp(4, 31, ["cCcc..ccCc....cccC..cCc", "...cc.....cccc....cc"])
	canvas.save(PROPS + "litoral_barco.png")


## Ninho: cheio tem o ovo grande em pé; vazio, só cascas. 24x22.
static func _nest(full: bool) -> void:
	var canvas := Canvas.new(24, 22)
	canvas.ellipse(12.0, 15.0, 11.0, 6.0, "W")
	canvas.ellipse(12.0, 14.0, 10.0, 4.5, "v")
	canvas.ellipse(12.0, 13.5, 7.0, 3.0, "e")
	if full:
		var egg := Canvas.new(24, 22)
		egg.ellipse(12.0, 8.5, 5.5, 7.0, "h")
		egg.ellipse(10.5, 6.0, 2.5, 3.0, "Y")
		egg.stamp(13, 5, ["OO", "OO"])
		egg.stamp(9, 10, [".O", "OO"])
		egg.px(14, 11, "O")
		egg.outline()
		canvas.paste(0, 0, egg)
	else:
		canvas.stamp(5, 9, ["..h....", ".hh....", "hhh4..."])
		canvas.stamp(13, 10, ["...h..", "h..hh.", "4hhhh."])
	## Gravetos da borda da frente, por cima do ovo.
	canvas.stamp(2, 14, ["vV..................vv", ".WvVv.....Vv.....vVvW.", "..wWVvVvVW..vVvVvVWw..", "...wwWvVvVvVvVvWwww...", ".....wwwWWWWWWwww....."])
	canvas.outline()
	canvas.save(PROPS + ("litoral_ninho_cheio.png" if full else "litoral_ninho_vazio.png"))
