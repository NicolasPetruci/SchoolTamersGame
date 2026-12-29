extends Control
## Retrato provisório de um NPC (Story 6.1), desenhado por código a partir do
## NpcData, até a arte do Epic 9. Serve à caixa de diálogo e ao Caderno (6.3): o
const T := preload("res://resources/ui/ui_tokens.gd")
## desenho acompanha o tamanho do controle. Depois de uma resposta, `set_mood`
## mostra no canto uma seta para cima ou para baixo (forma, e não só cor).

const NpcFigure := preload("res://scenes/common/npc_figure.gd")
const COLOR_FRAME := T.PAPER_SHADE
const COLOR_BACKGROUND := T.NIGHT_700
const COLOR_INK := T.INK
const COLOR_PAPER := T.PAPER
const COLOR_UP := Color("#2f7d3a")
## Azul, não o vermelho-serpente (que é só do vilão).
const COLOR_DOWN := Color("#2f5aa8")
const COLOR_WING := Color(0.82, 0.93, 1.0, 0.85)
const COLOR_LAUREL := Color("#6f9a3f")
const COLOR_BLUSH := Color("#c4452e")
const COLOR_SCAR := Color("#8c4a3c")
const COLOR_GOLD := T.STAR_GOLD
## Os dois lados do rosto.
const SIDES: Array[float] = [-1.0, 1.0]
## Área do desenho; o controle a escala por inteiro.
const DESIGN := Vector2(72, 90)

const MOOD_NONE := 0
const MOOD_UP := 1
const MOOD_DOWN := -1
## As variantes de uma fala de cena (Story 10.5), por cima da expressão de
## sempre do personagem.
const EXPRESSIONS: Array[StringName] = [&"serio", &"triste", &"bravo", &"medo"]

var _npc: NpcData
var _expression: StringName = &""
var _mood := MOOD_NONE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## `expression` (de EXPRESSIONS) troca a cara só desta vez; "" = a do personagem.
func setup(npc: NpcData, expression: StringName = &"") -> void:
	_npc = npc
	_expression = expression
	_mood = MOOD_NONE
	queue_redraw()


## A expressão desenhada agora.
func expression() -> StringName:
	if _expression != &"" or _npc == null:
		return _expression
	return _npc.expression


func npc() -> NpcData:
	return _npc


## Sinal dos pontos ganhos: positivo sobe, negativo desce, zero não mostra nada.
## Nunca o número.
func set_mood(value: int) -> void:
	_mood = signi(value)
	queue_redraw()


func mood() -> int:
	return _mood


func _draw() -> void:
	if _npc == null:
		return
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	draw_set_transform((size - DESIGN * factor) / 2.0, 0.0, Vector2(factor, factor))
	draw_rect(Rect2(Vector2.ZERO, DESIGN), COLOR_BACKGROUND)
	_draw_behind()
	## Ombros, pescoço e cabeça.
	draw_colored_polygon(PackedVector2Array([Vector2(8, 90), Vector2(16, 68), Vector2(30, 60), Vector2(42, 60), Vector2(56, 68), Vector2(64, 90)]), _npc.cloth_color)
	draw_rect(Rect2(31, 52, 10, 12), _npc.skin_color.darkened(0.12))
	NpcFigure.draw_ellipse(self, Vector2(36, 37), Vector2(17, 20), _npc.skin_color)
	_draw_hair()
	_draw_face()
	_draw_extras()
	draw_rect(Rect2(Vector2.ZERO, DESIGN), COLOR_FRAME, false, 2.0)
	if _mood != MOOD_NONE:
		_draw_mood()


func _has(mark: StringName) -> bool:
	return _npc.marks.has(mark)


## O que fica atrás dos ombros e da cabeça: asas, cabelo comprido, véu e orelhas.
func _draw_behind() -> void:
	for side: float in SIDES:
		if _has(&"fairy_wings"):
			_oval(Vector2(36 + 25 * side, 46), Vector2(10, 17), COLOR_WING)
			_oval(Vector2(36 + 24 * side, 68), Vector2(9, 9), COLOR_WING)
			draw_line(Vector2(36 + 16 * side, 62), Vector2(36 + 30 * side, 34), COLOR_WING.darkened(0.35), 1.0)
		if _has(&"pointed_ears"):
			_poly([Vector2(36 + 13 * side, 33), Vector2(36 + 30 * side, 24), Vector2(36 + 14 * side, 46)], _npc.skin_color)
		if _has(&"gills"):
			_poly([Vector2(36 + 14 * side, 34), Vector2(36 + 29 * side, 28), Vector2(36 + 23 * side, 39),
				Vector2(36 + 30 * side, 44), Vector2(36 + 22 * side, 47), Vector2(36 + 27 * side, 56), Vector2(36 + 12 * side, 50)], _npc.hair_color.lightened(0.15))
	if _has(&"long_hair"):
		_poly([Vector2(20, 22), Vector2(52, 22), Vector2(59, 70), Vector2(48, 74), Vector2(24, 74), Vector2(13, 70)], _npc.hair_color)
	if _has(&"veil"):
		_poly([Vector2(36, 7), Vector2(54, 16), Vector2(60, 40), Vector2(64, 76), Vector2(8, 76), Vector2(12, 40), Vector2(18, 16)], _npc.hair_color.darkened(0.18))


## Cabelo e o que sai do alto da cabeça.
func _draw_hair() -> void:
	var hair := _npc.hair_color
	if _has(&"veil"):
		## O véu cobre o cabelo: só a faixa na testa, com a barra escura.
		_poly([Vector2(18, 34), Vector2(21, 19), Vector2(36, 13), Vector2(51, 19), Vector2(54, 34), Vector2(46, 24), Vector2(36, 22), Vector2(26, 24)], hair)
		draw_polyline(PackedVector2Array([Vector2(18, 34), Vector2(26, 24), Vector2(36, 22), Vector2(46, 24), Vector2(54, 34)]), COLOR_INK, 1.0)
	else:
		if _has(&"bun"):
			draw_circle(Vector2(36, 12), 8.0, hair)
		if _has(&"feathers"):
			## Penas em leque no lugar do topete.
			for i in range(-2, 3):
				var tip := Vector2(36 + 10 * i, 4 + absi(i) * 3)
				_poly([Vector2(32 + 6 * i, 22), tip, Vector2(40 + 6 * i, 22)], hair.lightened(0.08 * (i + 2)))
		_poly([Vector2(18, 38), Vector2(19, 22), Vector2(28, 15), Vector2(44, 15), Vector2(53, 22), Vector2(54, 38), Vector2(48, 26), Vector2(38, 29), Vector2(30, 24), Vector2(22, 30)], hair)
		if _has(&"quiff"):
			_poly([Vector2(24, 22), Vector2(30, 9), Vector2(44, 4), Vector2(58, 9), Vector2(46, 12), Vector2(50, 24)], hair)
	for side: float in SIDES:
		if _has(&"horns"):
			_poly([Vector2(36 + 6 * side, 22), Vector2(36 + 24 * side, 6), Vector2(36 + 17 * side, 27)], hair.lightened(0.25))
		if _has(&"wolf_ears"):
			_poly([Vector2(36 + 6 * side, 18), Vector2(36 + 19 * side, 2), Vector2(36 + 20 * side, 28)], hair)
			_poly([Vector2(36 + 10 * side, 17), Vector2(36 + 17 * side, 9), Vector2(36 + 17 * side, 22)], _npc.skin_color)
	if _has(&"crest"):
		_poly([Vector2(29, 18), Vector2(27, 3), Vector2(33, 10), Vector2(37, 1), Vector2(41, 10), Vector2(48, 4), Vector2(44, 18)], hair.lightened(0.15))
	if _has(&"laurel"):
		for side: float in SIDES:
			for i in 4:
				var angle := -PI / 2.0 + side * (0.35 + 0.35 * i)
				_oval(Vector2(36, 37) + Vector2(cos(angle) * 18.0, sin(angle) * 21.0), Vector2(4, 3), COLOR_LAUREL)


## Olhos, sobrancelhas, boca (pela expressão) e o que se usa no rosto.
func _draw_face() -> void:
	var expression := expression()
	if _has(&"cheeks"):
		for side: float in SIDES:
			draw_circle(Vector2(36 + 11 * side, 45), 5.0, _npc.skin_color.lerp(COLOR_BLUSH, 0.45))
	for side: float in SIDES:
		var eye := Vector2(36 + 7 * side, 38)
		if expression == &"gentle":
			## Olhos fechados de quem sorri.
			draw_arc(eye + Vector2(0, 1), 3.0, PI + 0.3, TAU - 0.3, 8, COLOR_INK, 1.5)
		elif expression == &"medo":
			## Olho arregalado: o branco aparece em volta.
			draw_circle(eye, 3.8, COLOR_PAPER)
			draw_circle(eye, 1.6, _npc.eye_color)
			draw_arc(eye, 3.8, 0.0, TAU, 14, COLOR_INK, 1.0)
		else:
			draw_circle(eye, 2.2, _npc.eye_color)
		if expression == &"triste":
			## Pálpebra pesada, caída para o lado de fora.
			draw_line(eye + Vector2(-3.0 * side, -2.2), eye + Vector2(3.0 * side, -0.6), COLOR_INK, 1.0)
		if expression == &"dreamy":
			## Pálpebra caída.
			draw_line(eye + Vector2(-3.5, -1.5), eye + Vector2(3.5, -1.5), COLOR_INK, 1.5)
		var inner := Vector2(36 + 3.5 * side, 32)
		var outer := Vector2(36 + 11 * side, 31)
		match expression:
			&"stern":
				inner.y = 34.0
				outer.y = 30.0
			&"gentle", &"dreamy":
				inner.y = 30.0
				outer.y = 31.5
			&"serio":
				inner.y = 33.0
				outer.y = 32.5
			&"triste":
				inner.y = 28.5
				outer.y = 34.0
			&"bravo":
				inner.y = 35.5
				outer.y = 28.0
			&"medo":
				inner.y = 27.0
				outer.y = 30.0
		var heavy: bool = expression == &"stern" or expression == &"bravo"
		draw_line(inner, outer, COLOR_INK, 2.5 if expression == &"bravo" else (2.0 if heavy else 1.5))
		if _has(&"glasses"):
			draw_arc(eye, 5.0, 0.0, TAU, 16, COLOR_INK, 1.0)
	if _has(&"glasses"):
		draw_line(Vector2(34, 38), Vector2(38, 38), COLOR_INK, 1.0)
	if _has(&"beard"):
		_poly([Vector2(20, 42), Vector2(27, 47), Vector2(36, 45), Vector2(45, 47), Vector2(52, 42), Vector2(50, 57), Vector2(36, 68), Vector2(22, 57)], _npc.hair_color)
	match expression:
		&"smile":
			draw_arc(Vector2(36, 45), 6.0, 0.2, PI - 0.2, 10, COLOR_INK, 1.5)
		&"gentle":
			draw_arc(Vector2(36, 46), 5.0, 0.4, PI - 0.4, 8, COLOR_INK, 1.5)
		&"dreamy":
			draw_arc(Vector2(36, 50), 2.0, 0.0, TAU, 10, COLOR_INK, 1.5)
		&"stern":
			draw_line(Vector2(31, 51), Vector2(41, 51), COLOR_INK, 1.5)
		&"serio":
			draw_line(Vector2(32, 50), Vector2(40, 50), COLOR_INK, 1.5)
		&"triste":
			draw_arc(Vector2(36, 55), 6.0, PI + 0.5, TAU - 0.5, 10, COLOR_INK, 1.5)
		&"bravo":
			## Boca aberta, de dentes à mostra, com os cantos para baixo.
			_poly([Vector2(29, 53), Vector2(33, 48), Vector2(39, 48), Vector2(43, 53)], COLOR_INK)
			draw_line(Vector2(33, 50), Vector2(39, 50), COLOR_PAPER, 1.5)
		&"medo":
			_oval(Vector2(36, 51), Vector2(3, 4), COLOR_INK)
			## A gota de suor.
			_poly([Vector2(56, 24), Vector2(59, 31), Vector2(56, 33), Vector2(53, 31)], COLOR_WING)
		_:
			draw_line(Vector2(32, 50), Vector2(40, 50), COLOR_INK, 1.5)
	if _has(&"mustache"):
		for side: float in SIDES:
			_poly([Vector2(36, 45), Vector2(36 + 8 * side, 46), Vector2(36 + 14 * side, 52), Vector2(36 + 5 * side, 50), Vector2(36, 48)], _npc.hair_color.darkened(0.12))
	if _has(&"tusks"):
		for side: float in SIDES:
			_poly([Vector2(36 + 4 * side, 51), Vector2(36 + 9 * side, 51), Vector2(36 + 8 * side, 42)], COLOR_PAPER)
			draw_polyline(PackedVector2Array([Vector2(36 + 4 * side, 51), Vector2(36 + 8 * side, 42), Vector2(36 + 9 * side, 51)]), COLOR_INK, 1.0)
	if _has(&"scar"):
		draw_line(Vector2(45, 29), Vector2(50, 47), COLOR_SCAR, 1.5)
		for y: float in [34.0, 42.0]:
			var x := 45.0 + (y - 29.0) * 5.0 / 18.0
			draw_line(Vector2(x - 2.5, y + 0.5), Vector2(x + 2.5, y - 0.5), COLOR_SCAR, 1.0)
	if _has(&"eyepatch"):
		draw_line(Vector2(19, 29), Vector2(54, 42), COLOR_INK, 1.5)
		_oval(Vector2(43, 38), Vector2(6, 5), COLOR_INK)


## O que vai na roupa.
func _draw_extras() -> void:
	if _has(&"brooch"):
		draw_circle(Vector2(36, 72), 5.0, COLOR_GOLD)
		draw_arc(Vector2(36, 72), 5.0, 0.0, TAU, 16, COLOR_INK, 1.0)
		draw_circle(Vector2(36, 72), 1.8, COLOR_INK)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _oval(center: Vector2, radii: Vector2, color: Color) -> void:
	NpcFigure.draw_ellipse(self, center, radii, color)


func _draw_mood() -> void:
	var center := Vector2(58, 14)
	draw_circle(center, 12.0, COLOR_PAPER)
	draw_arc(center, 12.0, 0.0, TAU, 24, COLOR_INK, 1.5)
	var up := float(_mood)
	var arrow := PackedVector2Array([
		Vector2(0, -8), Vector2(8, 0), Vector2(3, 0), Vector2(3, 8),
		Vector2(-3, 8), Vector2(-3, 0), Vector2(-8, 0)])
	for i in arrow.size():
		arrow[i] = center + Vector2(arrow[i].x, arrow[i].y * up)
	draw_colored_polygon(arrow, COLOR_UP if _mood == MOOD_UP else COLOR_DOWN)
