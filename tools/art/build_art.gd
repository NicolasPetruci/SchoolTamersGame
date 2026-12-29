extends SceneTree
## Desenha a areia do litoral (Story 9.2) a partir de matrizes de letras com
## paleta. As criaturas, os alunos e os NPCs têm os seus scripts (Story 9.4).
## ATENÇÃO: rodar de novo SOBRESCREVE o PNG, inclusive o editado à mão. Depois,
## reimportar:
##   godot --headless --path . -s tools/art/build_art.gd
##   godot --headless --path . --import

const TILES := "res://assets/art/tiles/"

## Areia do litoral: três variações do mesmo chão. Cada lista é [x, y, letra]
## sobre a areia lisa; as marcas ficam longe da borda para não desenhar a grade.
const SAND := {"a": "#dcc58c", "d": "#c6ab71", "l": "#eddcab", "w": "#fbf3dc", "r": "#a58f6c"}
const SAND_MARKS: Array = [
	[[8, 6, "d"], [9, 6, "d"], [13, 3, "l"], [20, 9, "d"], [21, 9, "d"], [15, 11, "l"], [24, 7, "l"], [17, 6, "d"], [11, 9, "l"]],
	[[10, 7, "w"], [11, 7, "w"], [10, 8, "r"], [11, 8, "r"], [19, 4, "d"], [20, 4, "d"], [22, 10, "l"], [14, 12, "d"], [6, 8, "l"]],
	[[18, 8, "r"], [19, 8, "r"], [18, 7, "l"], [12, 5, "d"], [13, 5, "d"], [23, 8, "d"], [15, 2, "l"], [9, 10, "d"], [16, 13, "l"]],
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(TILES)
	_save(_sand(), TILES + "litoral_areia.png")
	quit()


## Losango 2:1 que encaixa sem fresta nem sobreposição: larguras 2, 6, ..., 30 e
## de volta.
static func in_diamond(x: int, y: int) -> bool:
	var k := y if y < 8 else 15 - y
	var half := 2 * k + 1
	return x >= 16 - half and x < 16 + half


func _sand() -> Image:
	var image := Image.create_empty(32 * SAND_MARKS.size(), 16, false, Image.FORMAT_RGBA8)
	for variant in SAND_MARKS.size():
		for y in 16:
			for x in 32:
				if in_diamond(x, y):
					image.set_pixel(variant * 32 + x, y, Color(SAND["a"]))
		for mark: Array in SAND_MARKS[variant]:
			assert(in_diamond(mark[0], mark[1]))
			image.set_pixel(variant * 32 + mark[0], mark[1], Color(SAND[mark[2]]))
	return image


func _save(image: Image, path: String) -> void:
	var error := image.save_png(path)
	assert(error == OK)
	print("gravado ", path, " ", image.get_size())
