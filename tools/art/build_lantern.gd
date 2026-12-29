extends SceneTree
## Grava a lanterna do aluno (Story 9.10) em assets/art/student_layers/: acesa e
## apagada, parado (2 quadros) e andando (4), de frente e de costas, nos mesmos
## movimentos das camadas do aluno. Já vem com contorno, porque é desenhada por
## cima do sprite montado. ATENÇÃO: rodar de novo SOBRESCREVE os PNGs. Depois:
##   godot --headless --path . -s tools/art/build_lantern.gd
##   godot --headless --path . --import

const Tools := preload("res://tools/art/sheet_tools.gd")
const StudentArt := preload("res://common/student_art.gd")

## Do lado da mão livre, na altura do cinto (linhas 8 a 14 do quadro parado).
const LEFT := 1
const TOP := 8
const LIT := [".ttt.", ".t.t.", "ottto", "oYYyo", "oyYyo", "oEEEo", ".ooo."]
const UNLIT := [".ttt.", ".t.t.", "ottto", "ohKko", "oKkko", "oEEEo", ".ooo."]
## Brilho fraco dos lados do vidro, só acesa.
const GLOW := Color(1.0, 0.83, 0.4, 0.45)


func _init() -> void:
	_write("lanterna_acesa", LIT, true)
	_write("lanterna_apagada", UNLIT, false)
	quit()


## Os quadros de uma linha: `steps` é o deslocamento de cada um, em pixels.
func _row(rows: Array, lit: bool, left: int, steps: Array) -> Array:
	return steps.map(func(step: Vector2i) -> Image: return _frame(rows, lit, left + step.x, TOP + step.y))


func _frame(rows: Array, lit: bool, left: int, top: int) -> Image:
	var shifted: Array = rows.map(func(line: String) -> String: return ".".repeat(left) + line)
	var image := Tools.place(shifted, top)
	if lit:
		for y in [top + 3, top + 4]:
			for x in [left - 1, left + 5]:
				if x >= 0 and x < Tools.FRAME:
					image.set_pixel(x, y, GLOW)
	return image


## Parado desce com a respiração; andando, desce nos passos e balança 1 px para
## cada lado. Nas costas a mão troca de lado.
func _write(layer_name: String, rows: Array, lit: bool) -> void:
	var idle := [Vector2i(0, 0), Vector2i(0, 1)]
	var walk := [Vector2i(1, 1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 0)]
	var back := Tools.FRAME - LEFT - (rows[0] as String).length()
	var mirrored: Array = walk.map(func(step: Vector2i) -> Vector2i: return Vector2i(-step.x, step.y))
	Tools.save(Tools.sheet([_row(rows, lit, LEFT, idle), _row(rows, lit, back, idle)]),
			"%s%s_idle.png" % [StudentArt.DIR, layer_name])
	Tools.save(Tools.sheet([_row(rows, lit, LEFT, walk), _row(rows, lit, back, mirrored)]),
			"%s%s_walk.png" % [StudentArt.DIR, layer_name])
