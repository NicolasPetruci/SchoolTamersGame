extends PanelContainer
## O corpo de couro da mochila (Story 9.6, UX-DR13): o painel do tema mais o
## pesponto em volta e, com `buckle`, a alça com a fivela no alto. O desenho fica
## dentro das margens do painel, então o conteúdo não passa por cima; quem usa a
## fivela deixa o primeiro filho com BUCKLE_ROOM de altura. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## Altura da aba; o primeiro filho deixa ROOM livre para a fivela que pende dela.
const BUCKLE_ROOM := 8
const ROOM := 16
const INSET := 4.0
const STITCH := 3.0

var buckle := false


func _init(with_buckle: bool = false) -> void:
	buckle = with_buckle
	theme_type_variation = UiTheme.PANEL_LEATHER


func _draw() -> void:
	var rect := Rect2(Vector2(INSET, INSET), size - Vector2(INSET, INSET) * 2.0)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		_stitches(corners[i], corners[(i + 1) % 4])
	if not buckle:
		return
	## A aba da mochila, com o pesponto na beira, e a alça com a fivela por cima.
	draw_rect(Rect2(2, 2, size.x - 4, BUCKLE_ROOM + 2), T.LEATHER_DEEP)
	_stitches(Vector2(INSET, BUCKLE_ROOM + 1), Vector2(size.x - INSET, BUCKLE_ROOM + 1))
	var x := floorf(size.x / 2.0)
	draw_rect(Rect2(x - 5, 2, 10, BUCKLE_ROOM + 13), T.LEATHER_LIGHT)
	draw_rect(Rect2(x - 9, BUCKLE_ROOM + 2, 18, 10), T.STAR_GOLD)
	draw_rect(Rect2(x - 7, BUCKLE_ROOM + 4, 14, 6), T.LEATHER_LIGHT)
	draw_rect(Rect2(x - 1, BUCKLE_ROOM + 2, 2, 8), T.STAR_GOLD)


func _stitches(from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	var step := (to - from).normalized()
	var at := 0.0
	while at < length:
		draw_line(from + step * at, from + step * minf(at + STITCH, length), T.STITCH, 1.0)
		at += STITCH * 2.0
