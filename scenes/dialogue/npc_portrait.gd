extends Control
## Retrato provisório de um NPC (Story 6.1), desenhado por código a partir do
## NpcData, até a arte do Epic 9. Serve à caixa de diálogo e ao Caderno (6.3): o
## desenho acompanha o tamanho do controle. Depois de uma resposta, `set_mood`
## mostra no canto uma seta para cima ou para baixo (forma, e não só cor).

const NpcFigure := preload("res://scenes/common/npc_figure.gd")
const COLOR_FRAME := Color("#d9caa3")
const COLOR_BACKGROUND := Color("#222b47")
const COLOR_INK := Color("#2b2118")
const COLOR_PAPER := Color("#efe4c8")
const COLOR_UP := Color("#2f7d3a")
## Azul, não o vermelho-serpente (que é só do vilão).
const COLOR_DOWN := Color("#2f5aa8")
## Área do desenho; o controle a escala por inteiro.
const DESIGN := Vector2(72, 90)

const MOOD_NONE := 0
const MOOD_UP := 1
const MOOD_DOWN := -1

var _npc: NpcData
var _mood := MOOD_NONE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func setup(npc: NpcData) -> void:
	_npc = npc
	_mood = MOOD_NONE
	queue_redraw()


func npc() -> NpcData:
	return _npc


## Tom de uma resposta: positiva sobe, negativa desce, neutra não mostra nada.
func set_mood(tone: StringName) -> void:
	match tone:
		&"positiva":
			_mood = MOOD_UP
		&"negativa":
			_mood = MOOD_DOWN
		_:
			_mood = MOOD_NONE
	queue_redraw()


func mood() -> int:
	return _mood


func _draw() -> void:
	if _npc == null:
		return
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	draw_set_transform((size - DESIGN * factor) / 2.0, 0.0, Vector2(factor, factor))
	draw_rect(Rect2(Vector2.ZERO, DESIGN), COLOR_BACKGROUND)
	## Ombros, pescoço e cabeça.
	draw_colored_polygon(PackedVector2Array([Vector2(8, 90), Vector2(16, 68), Vector2(30, 60), Vector2(42, 60), Vector2(56, 68), Vector2(64, 90)]), _npc.cloth_color)
	draw_rect(Rect2(31, 52, 10, 12), _npc.skin_color.darkened(0.12))
	NpcFigure.draw_ellipse(self, Vector2(36, 37), Vector2(17, 20), _npc.skin_color)
	if _npc.mark == &"horns":
		for side: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(36 + 6 * side, 22), Vector2(36 + 24 * side, 6), Vector2(36 + 17 * side, 27)]), _npc.hair_color.lightened(0.25))
	## Cabelo.
	draw_colored_polygon(PackedVector2Array([Vector2(18, 38), Vector2(19, 22), Vector2(28, 15), Vector2(44, 15), Vector2(53, 22), Vector2(54, 38), Vector2(48, 26), Vector2(38, 29), Vector2(30, 24), Vector2(22, 30)]), _npc.hair_color)
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(36 + 7 * side, 38), 2.2, COLOR_INK)
		draw_line(Vector2(36 + 3.5 * side, 32), Vector2(36 + 11 * side, 31), COLOR_INK, 1.5)
		if _npc.mark == &"glasses":
			draw_arc(Vector2(36 + 7 * side, 38), 5.0, 0.0, TAU, 16, COLOR_INK, 1.0)
	## Sorriso de vendedor.
	draw_arc(Vector2(36, 45), 6.0, 0.2, PI - 0.2, 10, COLOR_INK, 1.5)
	draw_rect(Rect2(Vector2.ZERO, DESIGN), COLOR_FRAME, false, 2.0)
	if _mood != MOOD_NONE:
		_draw_mood()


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
