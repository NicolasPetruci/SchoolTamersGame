extends RefCounted
## Desenha, em pixel art própria, a tecla ou o botão de um código do Controls
## (Story 9.8). Letras e formas simples, sem logotipo de fabricante. Quem mostra
## glifos é o InputGlyph; aqui é só o desenho. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")

const HEIGHT := 11
## Fonte 5×7: sete linhas por letra, cada uma um número de 5 bits.
const FONT := {
	"A": [14, 17, 17, 31, 17, 17, 17], "B": [30, 17, 17, 30, 17, 17, 30], "C": [14, 17, 16, 16, 16, 17, 14],
	"D": [30, 17, 17, 17, 17, 17, 30], "E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 15], "H": [17, 17, 17, 31, 17, 17, 17], "I": [14, 4, 4, 4, 4, 4, 14],
	"J": [7, 2, 2, 2, 2, 18, 12], "K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17], "N": [17, 25, 21, 19, 17, 17, 17], "O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16], "Q": [14, 17, 17, 17, 21, 18, 13], "R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30], "T": [31, 4, 4, 4, 4, 4, 4], "U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4], "W": [17, 17, 17, 21, 21, 27, 17], "X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4], "Z": [31, 1, 2, 4, 8, 16, 31],
	"0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 2, 4, 8, 31],
	"3": [30, 1, 1, 14, 1, 1, 30], "4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
	"6": [6, 8, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8], "8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 2, 12],
	"-": [0, 0, 0, 14, 0, 0, 0], "=": [0, 0, 31, 0, 31, 0, 0], "+": [0, 4, 4, 31, 4, 4, 0],
	",": [0, 0, 0, 0, 0, 4, 8], ".": [0, 0, 0, 0, 0, 0, 4], ";": [0, 0, 4, 0, 0, 4, 8],
	"'": [4, 4, 0, 0, 0, 0, 0], "/": [1, 1, 2, 4, 8, 16, 16], "\\": [16, 16, 8, 4, 2, 1, 1],
	"[": [14, 8, 8, 8, 8, 8, 14], "]": [14, 2, 2, 2, 2, 2, 14], "`": [8, 4, 0, 0, 0, 0, 0],
	"?": [14, 17, 1, 2, 4, 0, 4],
	"↑": [4, 14, 21, 4, 4, 4, 4], "↓": [4, 4, 4, 4, 21, 14, 4], "←": [0, 4, 8, 31, 8, 4, 0], "→": [0, 4, 2, 31, 2, 4, 0],
}
## Nomes curtos das teclas que não são uma letra.
const KEY_NAMES := {
	KEY_SPACE: "ESPACO", KEY_ENTER: "ENTER", KEY_KP_ENTER: "ENTER", KEY_ESCAPE: "ESC", KEY_TAB: "TAB",
	KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_BACKSPACE: "APAGAR", KEY_DELETE: "DEL",
	KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_MINUS: "-", KEY_EQUAL: "=",
	KEY_KP_ADD: "+", KEY_KP_SUBTRACT: "-", KEY_PAGEUP: "PGUP", KEY_PAGEDOWN: "PGDN", KEY_HOME: "HOME",
	KEY_END: "END", KEY_INSERT: "INS", KEY_CAPSLOCK: "CAPS",
}

static var _cache := {}


static func texture(code: String, family: StringName) -> ImageTexture:
	var id := "%s/%s" % [family, code]
	if not _cache.has(id):
		_cache[id] = ImageTexture.create_from_image(image(code, family))
	return _cache[id]


static func image(code: String, family: StringName) -> Image:
	var parts := code.split(":")
	var number := parts[1].to_int() if parts.size() > 1 else 0
	match parts[0]:
		"k":
			return _keycap(key_label(number))
		"b":
			return _button(number, family == &"ps")
		"a":
			return _axis(number, parts[2].to_int() if parts.size() > 2 else 1, family == &"ps")
	return _keycap("?")


## O que vai escrito na tecla física `code` (no teclado do jogador).
static func key_label(code: int) -> String:
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	var key := code
	if DisplayServer.get_name() != "headless":
		var mapped := DisplayServer.keyboard_get_keycode_from_physical(code as Key)
		if mapped != KEY_NONE:
			key = mapped
	var text := OS.get_keycode_string(key as Key).to_upper().replace(" ", "")
	if text == "":
		return "?"
	for letter in text:
		if not FONT.has(letter):
			return "?"
	return text.left(6)


static func _canvas(width: int) -> Image:
	return Image.create_empty(width, HEIGHT, false, Image.FORMAT_RGBA8)


## Retângulo de cantos cortados com borda; a linha de baixo dá o relevo.
static func _plate(img: Image, fill: Color, border: Color, round_corners: int) -> void:
	var w := img.get_width()
	for y in HEIGHT:
		for x in w:
			var dx := mini(x, w - 1 - x)
			var dy := mini(y, HEIGHT - 1 - y)
			if dx + dy < round_corners:
				continue
			var edge := dx == 0 or dy == 0 or dx + dy == round_corners
			img.set_pixel(x, y, border if edge else fill)


static func _text(img: Image, text: String, left: int, color: Color) -> void:
	for i in text.length():
		var rows: Array = FONT.get(text[i], FONT["?"])
		for y in 7:
			for x in 5:
				if int(rows[y]) & (16 >> x):
					img.set_pixel(left + i * 6 + x, 2 + y, color)


static func _keycap(text: String) -> Image:
	var img := _canvas(maxi(HEIGHT, text.length() * 6 + 5))
	_plate(img, T.TEXT_LIGHT, T.NIGHT_500, 1)
	_text(img, text, (img.get_width() - (text.length() * 6 - 1)) / 2, T.NIGHT_900)
	return img


## Ombros, gatilhos e botões do meio: pílula escura.
static func _pill(text: String) -> Image:
	var img := _canvas(text.length() * 6 + 7)
	_plate(img, T.NIGHT_700, T.TEXT_LIGHT, 3)
	_text(img, text, 4, T.TEXT_LIGHT)
	return img


static func _round() -> Image:
	var img := _canvas(HEIGHT)
	_plate(img, T.NIGHT_700, T.TEXT_LIGHT, 3)
	return img


static func _shape(rows: Array, color: Color) -> Image:
	var img := _round()
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				img.set_pixel(2 + x, 2 + y, color)
	return img


static func _face(letter: String) -> Image:
	var img := _round()
	_text(img, letter, 3, T.STAR_GOLD)
	return img


static func _button(button: int, ps: bool) -> Image:
	match button:
		JOY_BUTTON_A:
			return _shape([".......", "#.....#", ".#...#.", "..#.#..", "...#...", "..#.#..", ".#...#."], T.STAR_GOLD) if ps else _face("A")
		JOY_BUTTON_B:
			return _shape(["..###..", ".#...#.", "#.....#", "#.....#", "#.....#", ".#...#.", "..###.."], T.STAR_GOLD) if ps else _face("B")
		JOY_BUTTON_X:
			return _shape([".......", "#######", "#.....#", "#.....#", "#.....#", "#.....#", "#######"], T.STAR_GOLD) if ps else _face("X")
		JOY_BUTTON_Y:
			return _shape(["...#...", "..#.#..", "..#.#..", ".#...#.", ".#...#.", "#.....#", "#######"], T.STAR_GOLD) if ps else _face("Y")
		JOY_BUTTON_LEFT_SHOULDER:
			return _pill("L1" if ps else "LB")
		JOY_BUTTON_RIGHT_SHOULDER:
			return _pill("R1" if ps else "RB")
		JOY_BUTTON_LEFT_STICK:
			return _pill("L3")
		JOY_BUTTON_RIGHT_STICK:
			return _pill("R3")
		JOY_BUTTON_START:
			## Três riscos: o botão de menu.
			return _shape([".......", "#######", ".......", "#######", ".......", "#######"], T.TEXT_LIGHT)
		JOY_BUTTON_BACK:
			## Duas janelas: o botão de visão.
			return _shape(["#####..", "#...#..", "#.#####", "#.#...#", "###...#", "..#...#", "..#####"], T.TEXT_LIGHT)
		JOY_BUTTON_DPAD_UP:
			return _dpad(Vector2i(0, -1))
		JOY_BUTTON_DPAD_DOWN:
			return _dpad(Vector2i(0, 1))
		JOY_BUTTON_DPAD_LEFT:
			return _dpad(Vector2i(-1, 0))
		JOY_BUTTON_DPAD_RIGHT:
			return _dpad(Vector2i(1, 0))
	return _pill("B%d" % button)


## A cruz com o braço da direção aceso.
static func _dpad(direction: Vector2i) -> Image:
	var img := _canvas(HEIGHT)
	for y in HEIGHT:
		for x in HEIGHT:
			var from := Vector2i(x - 5, y - 5)
			if mini(absi(from.x), absi(from.y)) > 1:
				continue
			var lit := from.x * direction.x + from.y * direction.y >= 2
			img.set_pixel(x, y, T.STAR_GOLD if lit else Color(T.TEXT_LIGHT, 0.5))
	return img


## Alavanca (letra do lado e a seta do sentido) ou gatilho.
static func _axis(axis: int, direction: int, ps: bool) -> Image:
	match axis:
		JOY_AXIS_TRIGGER_LEFT:
			return _pill("L2" if ps else "LT")
		JOY_AXIS_TRIGGER_RIGHT:
			return _pill("R2" if ps else "RT")
	var horizontal := axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_RIGHT_X
	var arrow := ("←" if direction < 0 else "→") if horizontal else ("↑" if direction < 0 else "↓")
	var side := "L" if axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_LEFT_Y else "R"
	var img := _canvas(HEIGHT + 7)
	var round_part := _round()
	_text(round_part, side, 3, T.TEXT_LIGHT)
	img.blit_rect(round_part, Rect2i(0, 0, HEIGHT, HEIGHT), Vector2i.ZERO)
	_text(img, arrow, HEIGHT + 1, T.STAR_GOLD)
	return img
