extends RefCounted
## As marcas de missão acima de quem a dá (Story 6.4). A forma diz o que é, sem
## depender de cor, e é outra que o balão de fala e o losango "!" de grau: uma
## folha de papel com a ponta dobrada = tem missão nova; um disco com ✓ = dá para
## entregar. Só static, desenhado no `_draw` de quem chama.

const COLOR_PAPER := Color("#f2ecdd")
const COLOR_DONE := Color("#9fd07a")
const COLOR_INK := Color("#141a2e")


## `kind` é um Quests.Interaction; só OFFER e READY têm marca.
static func draw(canvas: CanvasItem, center: Vector2, kind: int) -> void:
	match kind:
		Quests.Interaction.OFFER:
			var sheet := PackedVector2Array([center + Vector2(-10, -13), center + Vector2(3, -13),
					center + Vector2(10, -6), center + Vector2(10, 13), center + Vector2(-10, 13)])
			canvas.draw_colored_polygon(sheet, COLOR_PAPER)
			sheet.append(sheet[0])
			canvas.draw_polyline(sheet, COLOR_INK, 2.0)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(3, -13), center + Vector2(3, -6), center + Vector2(10, -6)]), COLOR_INK, 1.5)
			for y: float in [-2.0, 3.0, 8.0]:
				canvas.draw_line(center + Vector2(-6, y), center + Vector2(6, y), COLOR_INK, 2.0)
		Quests.Interaction.READY:
			canvas.draw_circle(center, 13.0, COLOR_DONE)
			canvas.draw_arc(center, 13.0, 0.0, TAU, 24, COLOR_INK, 2.0)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-7, 0), center + Vector2(-2, 6), center + Vector2(8, -6)]), COLOR_INK, 3.0)
