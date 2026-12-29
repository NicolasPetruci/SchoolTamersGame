extends SceneTree
## Desenha o d20 da HUD de combate (Story 9.5): 6 quadros de 32x32, o primeiro
## assentado (o triângulo da frente de pé) e os outros girando até repetir.
## ATENÇÃO: rodar de novo SOBRESCREVE o PNG, inclusive o editado à mão. Depois,
## reimportar:
##   godot --headless --path . -s tools/art/build_ui_art.gd
##   godot --headless --path . --import

const ArtCanvas := preload("res://tools/art/art_canvas.gd")
const PATH := "res://assets/art/ui/dado_d20.png"
const SIZE := 32
const FRAMES := 6


func _init() -> void:
	var sheet := Image.create_empty(SIZE * FRAMES, SIZE, false, Image.FORMAT_RGBA8)
	for frame in FRAMES:
		sheet.blit_rect(_die(TAU / 3.0 * frame / FRAMES).image, Rect2i(0, 0, SIZE, SIZE), Vector2i(frame * SIZE, 0))
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	var error := sheet.save_png(PATH)
	assert(error == OK)
	print("gravado ", PATH)
	quit()


## Um icosaedro visto de frente: o contorno de seis pontas, a face da frente
## (escura, onde vai o número) e as faces em volta, com a luz de cima à esquerda.
func _die(turn: float) -> RefCounted:
	var canvas := ArtCanvas.new(SIZE, SIZE)
	var center := Vector2(16, 16)
	var outer: Array[Vector2] = []
	for i in 6:
		outer.append(center + Vector2.from_angle(-PI / 2.0 + turn + i * TAU / 6.0) * 15.0)
	var inner: Array[Vector2] = []
	for i in 3:
		inner.append(center + Vector2.from_angle(-PI / 2.0 + turn + i * TAU / 3.0) * 11.5)
	canvas.poly(outer, "N")
	for i in 3:
		var tip := i * 2
		var faces := [
			[inner[i], outer[tip], outer[(tip + 1) % 6]],
			[inner[i], outer[(tip + 5) % 6], outer[tip]],
			[inner[i], outer[(tip + 1) % 6], outer[(tip + 2) % 6], inner[(i + 1) % 3]],
		]
		for face: Array in faces:
			var middle := Vector2.ZERO
			for point: Vector2 in face:
				middle += point / face.size()
			var light := (middle - center).normalized().dot(Vector2(-1, -1).normalized())
			canvas.poly(face, "K" if light > 0.45 else ("k" if light > -0.3 else "N"))
	canvas.poly(inner, "n")
	for i in 3:
		_edge(canvas, inner[i], inner[(i + 1) % 3], "K")
		for point: Vector2 in [outer[i * 2], outer[(i * 2 + 1) % 6], outer[(i * 2 + 5) % 6]]:
			_edge(canvas, inner[i], point, "p")
	canvas.outline("o")
	return canvas


func _edge(canvas: RefCounted, from: Vector2, to: Vector2, key: String) -> void:
	canvas.line(int(from.x), int(from.y), int(to.x), int(to.y), key)
