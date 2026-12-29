extends RefCounted
## Quadros de 16x16 das criaturas, alunos e NPCs (Story 9.4): monta a partir de
## matrizes de letras e tira a animação do quadro parado, para as camadas do
## aluno se mexerem juntas.

const ArtCanvas := preload("res://tools/art/art_canvas.gd")

const FRAME := 16
## Linha onde os pés ficam; a de baixo sobra para o contorno.
const FEET_ROW := 14


## Desenho com a última linha de `rows` nos pés.
static func frame(rows: Array, extra: Dictionary = {}) -> Image:
	return place(rows, FEET_ROW + 1 - rows.size(), extra)


## Desenho com a primeira linha de `rows` em `top`. `extra` = letras próprias.
static func place(rows: Array, top: int, extra: Dictionary = {}) -> Image:
	var image := Image.create_empty(FRAME, FRAME, false, Image.FORMAT_RGBA8)
	for j in rows.size():
		var line: String = rows[j]
		assert(line.length() <= FRAME, "linha larga demais: " + line)
		for i in line.length():
			if line[i] == "." or top + j < 0:
				continue
			image.set_pixel(i, top + j, extra[line[i]] if extra.has(line[i]) else ArtCanvas.color(line[i]))
	return image


## Troca linhas inteiras (a diferença da fêmea), pela linha do quadro.
static func patch(base: Image, rows: Dictionary, extra: Dictionary = {}) -> Image:
	var result := base.duplicate() as Image
	for y: int in rows:
		result.fill_rect(Rect2i(0, y, FRAME, 1), Color(0, 0, 0, 0))
		result.blend_rect(place([rows[y]], y, extra), Rect2i(0, 0, FRAME, FRAME), Vector2i.ZERO)
	return result


## As linhas acima de `until` descem 1 px: o peito "enche" e os pés ficam.
static func breathe(base: Image, until: int) -> Image:
	var result := base.duplicate() as Image
	result.fill_rect(Rect2i(0, 0, FRAME, 1), Color(0, 0, 0, 0))
	result.blit_rect(base, Rect2i(0, 0, FRAME, until - 1), Vector2i(0, 1))
	return result


## Um pé levantado 1 px (o da esquerda ou o da direita).
static func step(base: Image, left: bool) -> Image:
	var result := base.duplicate() as Image
	var x := 0 if left else FRAME / 2
	var part := base.get_region(Rect2i(x, 13, FRAME / 2, 3))
	result.fill_rect(Rect2i(x, 12, FRAME / 2, 4), Color(0, 0, 0, 0))
	result.blit_rect(part, Rect2i(0, 0, FRAME / 2, 3), Vector2i(x, 12))
	return result


static func mirrored(base: Image) -> Image:
	var result := base.duplicate() as Image
	result.flip_x()
	return result


## Troca uma cor por outra (brilho que pisca).
static func swapped(base: Image, from: String, to: String) -> Image:
	var result := base.duplicate() as Image
	var old := ArtCanvas.color(from).to_rgba32()
	for y in FRAME:
		for x in FRAME:
			if result.get_pixel(x, y).to_rgba32() == old:
				result.set_pixel(x, y, ArtCanvas.color(to))
	return result


## Folha: `rows[linha][quadro]`.
static func sheet(rows: Array) -> Image:
	var columns: int = (rows[0] as Array).size()
	var image := Image.create_empty(FRAME * columns, FRAME * rows.size(), false, Image.FORMAT_RGBA8)
	for j in rows.size():
		for i in columns:
			image.blit_rect(rows[j][i], Rect2i(0, 0, FRAME, FRAME), Vector2i(i, j) * FRAME)
	return image


static func save(image: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := image.save_png(path)
	assert(error == OK)
