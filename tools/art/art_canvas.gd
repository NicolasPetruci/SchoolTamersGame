extends RefCounted
## Pincel da arte do cenário (Story 9.3): uma imagem com uma paleta única e
## curta, em letras. Os desenhos saem de matrizes de letras (`stamp`) e de
## formas simples; `outline` põe o contorno escuro em volta. A luz vem sempre de
## cima à esquerda: a cor clara fica em cima/à esquerda e a escura embaixo.
## Só as ferramentas usam isto; o jogo lê os PNGs.

const PALETTE := {
	"o": "#1d1420",
	## pedra
	"1": "#575366", "2": "#7d788a", "3": "#9d98a4", "4": "#c3bfc2",
	## madeira
	"w": "#4a3326", "W": "#7a5433", "v": "#a5774a", "V": "#caa06a",
	## verdes
	"g": "#2b5636", "G": "#47813f", "l": "#66a24c", "L": "#9cc766",
	## areia
	"z": "#a58f6c", "s": "#c6ab71", "S": "#dcc58c", "a": "#eddcab",
	## água e céu
	"b": "#24527e", "B": "#2f74aa", "c": "#62a8cc", "C": "#d6f0f2",
	## quentes
	"r": "#7e2f36", "R": "#c2483f", "O": "#d98e3d", "y": "#f2c14e", "Y": "#ffe9a0",
	## noite, roxos, azul-petróleo
	"n": "#222b47", "N": "#3a4466", "k": "#5a6c9c", "K": "#8fa6cc",
	"p": "#3a2f5c", "P": "#6a52a0", "x": "#2e6d70", "X": "#6fc4b0",
	## terra e branco
	"e": "#5a3e34", "E": "#8a6446", "t": "#b48d60", "T": "#cdab7e", "h": "#f2ecdd",
	## roxo vivo das criaturas e rosa (Story 9.4)
	"u": "#5a3488", "U": "#8a55c4", "j": "#b98ae6", "i": "#d0708c", "I": "#f2aebc",
}

var image: Image
var width: int
var height: int


func _init(w: int, h: int) -> void:
	width = w
	height = h
	image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func color(key: String) -> Color:
	assert(PALETTE.has(key), "cor desconhecida: " + key)
	return Color(PALETTE[key])


## Fora da imagem não faz nada; "." apaga.
func px(x: int, y: int, key: String) -> void:
	if x >= 0 and y >= 0 and x < width and y < height:
		image.set_pixel(x, y, Color(0, 0, 0, 0) if key == "." else color(key))


func filled(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height and image.get_pixel(x, y).a > 0.0


func rect(x: int, y: int, w: int, h: int, key: String) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			px(i, j, key)


func line(x0: int, y0: int, x1: int, y1: int, key: String) -> void:
	var steps := maxi(maxi(absi(x1 - x0), absi(y1 - y0)), 1)
	for i in steps + 1:
		var t := float(i) / steps
		px(roundi(lerpf(x0, x1, t)), roundi(lerpf(y0, y1, t)), key)


## Elipse pelo centro dos pixels.
func ellipse(cx: float, cy: float, rx: float, ry: float, key: String) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(x, y, key)


func poly(points: Array, key: String) -> void:
	var shape := PackedVector2Array(points)
	for y in height:
		for x in width:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), shape):
				px(x, y, key)


## Matriz de letras com o canto em (x, y); "." deixa o que está embaixo.
func stamp(x: int, y: int, rows: Array) -> void:
	for j in rows.size():
		for i in (rows[j] as String).length():
			var key: String = rows[j][i]
			if key != ".":
				px(x + i, y + j, key)


## Contorno escuro nos pixels vazios encostados (4 lados) no desenho.
func outline(key: String = "o") -> void:
	var border: Array[Vector2i] = []
	for y in height:
		for x in width:
			if not filled(x, y) and (filled(x - 1, y) or filled(x + 1, y) or filled(x, y - 1) or filled(x, y + 1)):
				border.append(Vector2i(x, y))
	for p in border:
		px(p.x, p.y, key)


## Número fixo por posição: espalha detalhes sem sorteio.
static func noise(x: int, y: int, seed_value: int) -> int:
	var n := (x * 374761393 + y * 668265263 + seed_value * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return n >> 7


## Cola outra tela em (x, y), só os pixels desenhados.
func paste(x: int, y: int, other: RefCounted) -> void:
	for j in other.height:
		for i in other.width:
			var value: Color = other.image.get_pixel(i, j)
			if value.a > 0.0 and x + i >= 0 and y + j >= 0 and x + i < width and y + j < height:
				image.set_pixel(x + i, y + j, value)


func save(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := image.save_png(path)
	assert(error == OK)
	print("gravado ", path, " ", image.get_size())
