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


## O boneco de um NPC (Story 6.5): o corpo de sempre com a versão simples de
## cada traço do retrato. O que fica atrás do corpo vem antes dele.
static func draw_npc(canvas: CanvasItem, npc: NpcData) -> void:
	var marks := npc.marks
	var hair := npc.hair_color
	var sides: Array[float] = [-1.0, 1.0]
	if marks.has(&"fairy_wings"):
		for side in sides:
			draw_ellipse(canvas, Vector2(13 * side, -22), Vector2(8, 11), Color(0.82, 0.93, 1.0, 0.8))
			draw_ellipse(canvas, Vector2(11 * side, -8), Vector2(6, 7), Color(0.82, 0.93, 1.0, 0.8))
	if marks.has(&"long_hair"):
		canvas.draw_rect(Rect2(-9, -33, 18, 17), hair)
	if marks.has(&"veil"):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-13, -16), Vector2(-9, -35), Vector2(0, -40), Vector2(9, -35), Vector2(13, -16)]), hair)
	draw_person(canvas, npc.cloth_color, npc.skin_color)
	draw_ellipse(canvas, Vector2(0, -35), Vector2(8, 4), hair)
	for side in sides:
		if marks.has(&"horns"):
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(3 * side, -36), Vector2(9 * side, -46), Vector2(8 * side, -33)]), hair)
		if marks.has(&"pointed_ears"):
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(6 * side, -32), Vector2(14 * side, -37), Vector2(6 * side, -27)]), npc.skin_color)
		if marks.has(&"wolf_ears"):
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(2 * side, -37), Vector2(7 * side, -46), Vector2(9 * side, -34)]), hair)
		if marks.has(&"tusks"):
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(1.5 * side, -25), Vector2(4 * side, -25), Vector2(3.5 * side, -30)]), Color.WHITE)
		if marks.has(&"gills"):
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(6 * side, -30), Vector2(13 * side, -32), Vector2(11 * side, -27), Vector2(13 * side, -23), Vector2(6 * side, -26)]), hair)
		if marks.has(&"cheeks"):
			canvas.draw_circle(Vector2(5 * side, -28), 2.6, npc.skin_color.lerp(Color("#c4452e"), 0.45))
		if marks.has(&"glasses"):
			canvas.draw_arc(Vector2(2.5 * side, -30), 2.5, 0.0, TAU, 12, COLOR_EYES, 1.0)
	if marks.has(&"bun"):
		canvas.draw_circle(Vector2(0, -41), 4.5, hair)
	if marks.has(&"quiff"):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-6, -36), Vector2(8, -47), Vector2(6, -35)]), hair)
	if marks.has(&"crest"):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-3, -36), Vector2(-4, -48), Vector2(0, -42), Vector2(3, -49), Vector2(3, -36)]), hair)
	if marks.has(&"feathers"):
		for offset: float in [-5.0, 0.0, 5.0]:
			canvas.draw_line(Vector2(offset * 0.6, -36), Vector2(offset * 1.6, -46), hair, 2.5)
	if marks.has(&"laurel"):
		canvas.draw_arc(Vector2(0, -32), 9.0, PI + 0.3, TAU - 0.3, 10, Color("#5f8a3a"), 3.0)
	if marks.has(&"beard"):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-6, -28), Vector2(6, -28), Vector2(0, -16)]), hair)
	if marks.has(&"mustache"):
		canvas.draw_line(Vector2(-6, -26.5), Vector2(6, -26.5), hair.darkened(0.2), 2.0)
	if marks.has(&"eyepatch"):
		canvas.draw_line(Vector2(-7, -34), Vector2(7, -29), COLOR_EYES, 1.0)
		canvas.draw_circle(Vector2(2.5, -30), 2.5, COLOR_EYES)
	if marks.has(&"scar"):
		canvas.draw_line(Vector2(3, -34), Vector2(5.5, -26), Color("#8c4a3c"), 1.0)
	if marks.has(&"brooch"):
		canvas.draw_circle(Vector2(0, -19), 3.0, Color("#f2c14e"))


static func draw_ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := (TAU / 24) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	canvas.draw_colored_polygon(points, color)
