extends RefCounted
## O corpo provisório de uma pessoa no mapa (extraído do region_npc.gd na Story
## 6.1, para os moradores da região e os NPCs usarem o mesmo desenho): sombra,
## tronco, cabeça e olhos, desenhados no `_draw` de quem chama. Só static.

const COLOR_EYES := Color("#141a2e")


## `tall` menor que 1 = criança.
static func draw_person(canvas: CanvasItem, cloth: Color, skin: Color, tall: float = 1.0) -> void:
	draw_ellipse(canvas, Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))
	draw_ellipse(canvas, Vector2(0, -13 * tall), Vector2(10, 14) * tall, cloth)
	draw_ellipse(canvas, Vector2(0, -30 * tall), Vector2(7, 7), skin)
	canvas.draw_circle(Vector2(-2.5, -30 * tall), 1.0, COLOR_EYES)
	canvas.draw_circle(Vector2(2.5, -30 * tall), 1.0, COLOR_EYES)


static func draw_ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := (TAU / 24) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	canvas.draw_colored_polygon(points, color)
