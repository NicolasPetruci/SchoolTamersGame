extends RefCounted
## Arte da arena de combate e da Provação (Story 9.3): o chão próprio das
## arenas, a grade tática, os buracos e o que muda a regra (pedra que dá altura,
## árvore em pé, árvore caída), separado pela forma. Também o embrulho das
## missões (comum).

const Canvas := preload("res://tools/art/art_canvas.gd")
const Ground := preload("res://tools/art/ground_tools.gd")

const TILES := "res://assets/art/tiles/"
const PROPS := "res://assets/art/props/"


static func build() -> void:
	_dirt()
	_trial()
	_confrontation()
	_grid()
	_pit()
	_rock_block()
	_fallen()
	_trunk()
	_parcel()


## Terra batida da arena de duelo.
static func _dirt() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "t")
		Ground.scatter(canvas, ox, 0, ["TTT", ".T."], 4, 200 + variant)
		Ground.scatter(canvas, ox, 0, ["E"], 9, 210 + variant)
		Ground.scatter(canvas, ox, 0, ["s"], 6, 215 + variant)
	canvas.save(TILES + "arena_terra.png")


## Provação: pedra escura de ritual com veios de água-marinha.
static func _trial() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "N")
		Ground.scatter(canvas, ox, 0, ["kk"], 5, 220 + variant)
		Ground.scatter(canvas, ox, 0, ["n"], 8, 230 + variant)
		if variant == 1:
			Ground.scatter(canvas, ox, 0, ["x....", ".xXx.", "....x"], 1, 240)
		if variant == 2:
			Ground.scatter(canvas, ox, 0, [".X.", "x.x", ".X."], 1, 241)
	canvas.save(TILES + "arena_provacao.png")


## Confronto final (Story 10.5): a pedra do cais sob o céu vermelho.
static func _confrontation() -> void:
	var canvas := Canvas.new(32 * Ground.VARIANTS, 16)
	for variant in Ground.VARIANTS:
		var ox := variant * 32
		Ground.fill(canvas, ox, 0, "r")
		Ground.scatter(canvas, ox, 0, ["ee"], 5, 250 + variant)
		Ground.scatter(canvas, ox, 0, ["p"], 8, 260 + variant)
		Ground.scatter(canvas, ox, 0, ["o"], 5, 270 + variant)
		if variant == 1:
			Ground.scatter(canvas, ox, 0, ["R....", ".ORR.", "....R"], 1, 280)
	canvas.save(TILES + "arena_confronto.png")


## Contorno fino de cada célula: a grade tática por cima do chão.
static func _grid() -> void:
	var canvas := Canvas.new(32, 16)
	for y in 16:
		for x in 32:
			if not Ground.inside(x, y):
				continue
			var edge := not (Ground.inside(x - 1, y) and Ground.inside(x + 1, y) \
					and Ground.inside(x, y - 1) and Ground.inside(x, y + 1))
			if edge:
				canvas.image.set_pixel(x, y, Color(0.08, 0.06, 0.12, 0.45))
	canvas.save(TILES + "arena_grade.png")


## Buraco (célula fora da arena): parede de pedra descendo para o escuro.
static func _pit() -> void:
	var canvas := Canvas.new(32, 16)
	Ground.fill(canvas, 0, 0, "o")
	for y in 16:
		for x in 32:
			if not Ground.inside(x, y):
				continue
			var top := minf(Ground.edge_distance(x, y, Ground.NE), Ground.edge_distance(x, y, Ground.NW))
			if top < 0.16:
				canvas.px(x, y, "3")
			elif top < 0.48:
				canvas.px(x, y, "1" if x % 5 != 0 else "o")
	canvas.save(TILES + "arena_abismo.png")


## Pedra da arena: o bloco inteiro que sobe 4 px (um nível de altura), com as
## laterais e o tampo rachado. 32x24: o tampo nas linhas 0 a 15.
static func _rock_block() -> void:
	var canvas := Canvas.new(32, 24)
	for x in 32:
		var edge := 8 + x / 2 if x < 16 else 8 + (31 - x) / 2
		for y in range(edge, edge + 5):
			canvas.px(x, y, "2" if x < 16 else "1")
		canvas.px(x, edge + 4, "o")
	for y in 16:
		for x in 32:
			if not Ground.inside(x, y):
				continue
			var key := "3"
			if Ground.edge_distance(x, y, Ground.NW) < 0.14 or Ground.edge_distance(x, y, Ground.NE) < 0.14:
				key = "4"
			elif Ground.edge_distance(x, y, Ground.SW) < 0.14 or Ground.edge_distance(x, y, Ground.SE) < 0.14:
				key = "2"
			canvas.px(x, y, key)
	canvas.stamp(8, 5, ["..4444.....", ".4444444...", "..3344.....", "......1....", ".......1..1", "........11."])
	canvas.stamp(19, 4, ["111....", "...1...", "....11."])
	canvas.save(PROPS + "arena_pedra.png")


## Árvore caída: tronco deitado com a copa numa ponta. 32x20.
static func _fallen() -> void:
	var canvas := Canvas.new(32, 20)
	canvas.ellipse(23.0, 9.0, 8.0, 7.0, "g")
	canvas.ellipse(22.0, 7.0, 6.0, 5.0, "G")
	canvas.stamp(19, 4, [".ll..", "lL..l", "...ll"])
	canvas.poly([Vector2(3, 9), Vector2(21, 9), Vector2(21, 16), Vector2(3, 16)], "W")
	canvas.rect(4, 9, 17, 2, "v")
	canvas.rect(4, 15, 17, 1, "w")
	canvas.ellipse(4.0, 12.5, 2.5, 3.5, "V")
	canvas.px(4, 12, "w")
	canvas.line(9, 9, 11, 5, "W")
	canvas.outline()
	canvas.save(PROPS + "arena_arvore_caida.png")


## O resto do tronco, na célula que a árvore caída também ocupa.
static func _trunk() -> void:
	var canvas := Canvas.new(32, 16)
	canvas.poly([Vector2(3, 6), Vector2(29, 6), Vector2(29, 13), Vector2(3, 13)], "W")
	canvas.rect(4, 6, 24, 2, "v")
	canvas.rect(4, 12, 24, 1, "w")
	canvas.ellipse(4.0, 9.5, 2.5, 3.5, "V")
	canvas.ellipse(28.0, 9.5, 2.5, 3.5, "W")
	canvas.stamp(12, 3, ["..l.", ".lGl", "..w."])
	canvas.outline()
	canvas.save(PROPS + "arena_tronco.png")


## Embrulho das missões de pegar.
static func _parcel() -> void:
	var canvas := Canvas.new(16, 16)
	canvas.rect(2, 6, 12, 9, "v")
	canvas.rect(10, 6, 4, 9, "W")
	canvas.rect(2, 6, 12, 2, "V")
	canvas.rect(7, 6, 2, 9, "h")
	canvas.rect(2, 10, 12, 1, "h")
	canvas.stamp(4, 2, [".hh.hh.", "h..h..h", ".hhhhh.", "...h..."])
	canvas.outline()
	canvas.save(PROPS + "comum_embrulho.png")
