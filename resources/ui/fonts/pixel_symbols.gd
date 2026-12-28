@tool
extends FontFile
## Símbolos que as fontes pixel não têm (✓ ✗ ◆ ● ○ ♂ ♀ e afins), desenhados aqui
## ponto a ponto. A fonte padrão do Godot também não os tem: sem isto cada máquina
## usaria uma fonte do sistema, borrada e de outra largura. A célula é a da
## Departure Mono (7 px de avanço no corpo 11) e a escala é só inteira. No fim da
## cadeia fica a fonte padrão, para o que o jogador digitar em outros alfabetos.
## Sem class_name de propósito: entra pelo pixel_symbols.tres.

const SIZE := 11
const ADVANCE := 7
const ASCENT := 11
const DESCENT := 3
const COLUMNS := 8

const GLYPHS := {
	"✓": ["......#", "......#", ".....#.", "#...#..", "##.#...", ".##....", ".#....."],
	"✗": ["#...#", "##.##", ".###.", "..#..", ".###.", "##.##", "#...#"],
	"◆": ["..#..", ".###.", "#####", "#####", ".###.", "..#.."],
	"●": [".###.", "#####", "#####", "#####", ".###."],
	"○": [".###.", "#...#", "#...#", "#...#", ".###."],
	"♂": ["..###", "...##", "..#.#", "###..", "#.#..", "#.#..", "###.."],
	"♀": [".###.", "#...#", "#...#", ".###.", "..#..", "#####", "..#.."],
	"▰": [".#####", ".#####", "#####.", "#####.", "#####."],
	"▱": [".#####", ".#...#", "#...#.", "#...#.", "#####."],
	"▶": ["#....", "##...", "###..", "####.", "###..", "##...", "#...."],
	"◀": ["....#", "...##", "..###", ".####", "..###", "...##", "....#"],
	"▸": ["#..", "##.", "###", "##.", "#.."],
	"▲": ["..#..", ".###.", ".###.", "#####", "#####"],
	"▼": ["#####", "#####", ".###.", ".###.", "..#.."],
	"★": ["..#..", "..#..", "#####", ".###.", ".###.", "#...#"],
	## A vazia é um losango miúdo: num corpo tão pequeno o contorno da estrela
	## se confunde com a cheia.
	"☆": ["..#..", ".#.#.", "..#..", "....."],
}


func _init() -> void:
	antialiasing = TextServer.FONT_ANTIALIASING_NONE
	hinting = TextServer.HINTING_NONE
	subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	allow_system_fallback = false
	fixed_size = SIZE
	fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	var size := Vector2i(SIZE, 0)
	var cell := Vector2i(ADVANCE, SIZE)
	var rows := ceili(GLYPHS.size() / float(COLUMNS))
	var image := Image.create_empty(cell.x * COLUMNS, cell.y * rows, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	var index := 0
	for symbol: String in GLYPHS:
		var lines: Array = GLYPHS[symbol]
		var origin := Vector2i(index % COLUMNS, index / COLUMNS) * cell
		var width: int = (lines[0] as String).length()
		for y in lines.size():
			for x in width:
				if lines[y][x] == "#":
					image.set_pixel(origin.x + x, origin.y + y, Color.WHITE)
		var glyph := symbol.unicode_at(0)
		set_glyph_advance(0, SIZE, glyph, Vector2(ADVANCE, 0))
		## Centrado na célula e com a base na linha de base, subindo 1 px.
		set_glyph_offset(0, size, glyph, Vector2((ADVANCE - width) / 2, -lines.size() - 1))
		set_glyph_size(0, size, glyph, Vector2(width, lines.size()))
		set_glyph_uv_rect(0, size, glyph, Rect2(origin, Vector2(width, lines.size())))
		set_glyph_texture_idx(0, size, glyph, 0)
		index += 1
	set_texture_image(0, size, 0, image)
	set_cache_ascent(0, SIZE, ASCENT)
	set_cache_descent(0, SIZE, DESCENT)
	var others: Array[Font] = [ThemeDB.fallback_font]
	fallbacks = others