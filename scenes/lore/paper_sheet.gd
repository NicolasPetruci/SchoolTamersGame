extends PanelContainer
## O papel onde um documento é lido (Story 10.6): cada aparência tem moldura e
## marcas próprias, em pixel art desenhada aqui, para se reconhecer pela forma e
## não só pela cor. As margens guardam o desenho longe do texto. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")
const Style := DocumentScript.Style

## Margens por aparência: esquerda, cima, direita, baixo.
const MARGINS := {
	Style.CARTA: [14, 16, 14, 24],
	Style.LIVRO: [22, 14, 16, 14],
	Style.DIARIO: [26, 12, 14, 14],
	Style.ATA: [18, 18, 18, 24],
	Style.MANUAL: [16, 24, 16, 16],
	Style.PESQUISA: [16, 22, 16, 14],
	Style.BILHETE: [16, 18, 16, 18],
}

var style: DocumentScript.Style = Style.CARTA


func set_style(value: DocumentScript.Style) -> void:
	style = value
	var box := StyleBoxEmpty.new()
	var margins: Array = MARGINS[value]
	box.content_margin_left = margins[0]
	box.content_margin_top = margins[1]
	box.content_margin_right = margins[2]
	box.content_margin_bottom = margins[3]
	add_theme_stylebox_override("panel", box)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size).grow(-1.0).abs()
	## Sombra dura de 1 px, como no caderno.
	if style != Style.BILHETE:
		draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size), T.scrim(0.5))
	match style:
		Style.LIVRO:
			_draw_book(rect)
		Style.DIARIO:
			_draw_diary(rect)
		Style.ATA:
			_draw_minutes(rect)
		Style.MANUAL:
			_draw_manual(rect)
		Style.PESQUISA:
			_draw_research(rect)
		Style.BILHETE:
			_draw_note(rect)
		_:
			_draw_letter(rect)


## Carta: duas dobras e o lacre.
func _draw_letter(r: Rect2) -> void:
	_sheet(r, T.PAPER)
	for part in [0.34, 0.68]:
		var y := roundf(r.position.y + r.size.y * part)
		draw_rect(Rect2(r.position.x + 2, y, r.size.x - 4, 1), T.PAPER_SHADE)
	var seal := Vector2(roundf(r.get_center().x), r.end.y - 9)
	draw_circle(seal, 6.0, T.LEATHER_DEEP)
	draw_circle(seal, 4.0, T.LEATHER)
	draw_rect(Rect2(seal - Vector2(1, 3), Vector2(2, 6)), T.STITCH)
	draw_rect(Rect2(seal - Vector2(3, 1), Vector2(6, 2)), T.STITCH)


## Livro: capa de couro em volta, lombada à esquerda e fita marcadora.
func _draw_book(r: Rect2) -> void:
	draw_rect(r, T.LEATHER)
	draw_rect(r, T.LEATHER_DEEP, false, 2.0)
	var page := Rect2(r.position + Vector2(12, 5), r.size - Vector2(17, 10))
	draw_rect(page, T.PAPER)
	draw_rect(Rect2(page.position, Vector2(4, page.size.y)), T.PAPER_SHADE)
	for i in 4:
		var y := roundf(r.position.y + r.size.y * (i + 1) / 5.0)
		draw_rect(Rect2(r.position.x + 2, y, 8, 2), T.STITCH)
	var x := page.end.x - 22
	draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y), Vector2(x + 8, r.position.y),
			Vector2(x + 8, r.position.y + 18), Vector2(x + 4, r.position.y + 13), Vector2(x, r.position.y + 18)]), T.STAR_GOLD_DEEP)


## Diário: argolas na margem e o risco vertical do caderno.
func _draw_diary(r: Rect2) -> void:
	_sheet(r, T.PAPER)
	draw_rect(Rect2(r.position.x + 18, r.position.y + 2, 1, r.size.y - 4), T.INK_SOFT)
	var y := r.position.y + 10
	while y < r.end.y - 8:
		draw_circle(Vector2(r.position.x + 7, y), 3.0, T.INK_SOFT)
		draw_rect(Rect2(r.position.x, y - 1, 8, 2), T.INK)
		y += 18
	_dog_ear(r)


## Ata: moldura dupla e o carimbo redondo.
func _draw_minutes(r: Rect2) -> void:
	_sheet(r, T.PAPER)
	draw_rect(r.grow(-5), T.INK_SOFT, false, 1.0)
	draw_rect(r.grow(-8), T.INK_SOFT, false, 1.0)
	var stamp := Vector2(r.end.x - 26, r.end.y - 17)
	draw_arc(stamp, 13.0, 0.0, TAU, 24, T.INK_SOFT, 2.0)
	draw_arc(stamp, 8.0, 0.0, TAU, 20, T.INK_SOFT, 1.0)
	draw_rect(Rect2(stamp - Vector2(8, 1), Vector2(16, 2)), T.INK_SOFT)


## Manual: faixa de tinta no alto, pontos de costura e cantoneiras.
func _draw_manual(r: Rect2) -> void:
	_sheet(r, T.PAPER)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 16)), T.INK)
	var x := r.position.x + 8
	while x < r.end.x - 8:
		draw_rect(Rect2(x, r.position.y + 7, 6, 2), T.PAPER)
		x += 12
	for corner: Vector2 in [Vector2(r.position.x, r.end.y - 12), Vector2(r.end.x - 12, r.end.y - 12)]:
		var left := corner.x == r.position.x
		draw_colored_polygon(PackedVector2Array([Vector2(corner.x if left else corner.x + 12, corner.y),
				Vector2(corner.x + 12 if left else corner.x, corner.y + 12),
				Vector2(corner.x if left else corner.x + 12, corner.y + 12)]), T.INK_SOFT)


## Caderno de pesquisa: espiral no alto e papel quadriculado.
func _draw_research(r: Rect2) -> void:
	_sheet(r, T.PAPER)
	var x := r.position.x + 16
	while x < r.end.x - 4:
		draw_rect(Rect2(x, r.position.y + 14, 1, r.size.y - 16), T.PAPER_SHADE)
		x += 16
	var y := r.position.y + 30
	while y < r.end.y - 4:
		draw_rect(Rect2(r.position.x + 2, y, r.size.x - 4, 1), T.PAPER_SHADE)
		y += 16
	x = r.position.x + 10
	while x < r.end.x - 8:
		draw_circle(Vector2(x, r.position.y + 8), 2.0, T.INK)
		draw_rect(Rect2(x - 1, r.position.y - 1, 2, 9), T.INK_SOFT)
		x += 14


## Bilhete: bordas rasgadas e vincos de papel amassado.
func _draw_note(r: Rect2) -> void:
	var points := PackedVector2Array()
	var teeth := maxi(int(r.size.x / 12.0), 2)
	for i in teeth + 1:
		points.append(Vector2(r.position.x + r.size.x * i / teeth, r.position.y + (i % 2) * 5))
	var side := maxi(int(r.size.y / 24.0), 2)
	for i in range(1, side):
		points.append(Vector2(r.end.x - (i % 2) * 4, r.position.y + r.size.y * i / side))
	for i in range(teeth, -1, -1):
		points.append(Vector2(r.position.x + r.size.x * i / teeth, r.end.y - (i % 2) * 6))
	for i in range(side - 1, 0, -1):
		points.append(Vector2(r.position.x + (i % 2) * 4, r.position.y + r.size.y * i / side))
	draw_colored_polygon(points, T.PAPER)
	points.append(points[0])
	draw_polyline(points, T.INK_SOFT, 1.0)
	for crease: Array in [[0.0, 0.25, 0.4, 0.0], [0.55, 1.0, 1.0, 0.6], [0.0, 0.8, 1.0, 0.15]]:
		draw_line((r.position + r.size * Vector2(crease[0], crease[1])).clamp(r.position + Vector2(5, 7), r.end - Vector2(5, 7)),
				(r.position + r.size * Vector2(crease[2], crease[3])).clamp(r.position + Vector2(5, 7), r.end - Vector2(5, 7)), T.PAPER_SHADE, 2.0)


func _sheet(r: Rect2, color: Color) -> void:
	draw_rect(r, color)
	draw_rect(r, T.INK_SOFT, false, 1.0)


func _dog_ear(r: Rect2) -> void:
	var c := r.end
	draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 0), c + Vector2(0, -12), c + Vector2(-12, -12)]), T.PAPER_SHADE)
	draw_line(c + Vector2(-12, 0), c + Vector2(0, -12), T.INK_SOFT, 1.0)
