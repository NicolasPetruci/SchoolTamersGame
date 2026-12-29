extends RefCounted
## Monta o sprite do aluno em camadas (Story 9.4): corpo da raça, roupa da
## classe, equipamento vestido, traços da raça por cima (orelhas, chifres, asas)
## e a arma. Assim 8 raças × 4 classes × equipamento não viram centenas de
## arquivos. A cor de aparência pinta a parte da roupa desenhada nas cores-chave.
## O contorno é posto aqui, em volta do conjunto: nas camadas soltas ele
## cortaria a camada de baixo. Folhas de 16x16 por quadro, 2 linhas (frente,
## costas). Só a apresentação usa isto.

const StudentLook := preload("res://scenes/common/student_look.gd")

const DIR := "res://assets/art/student_layers/"
const FRAME := 16
const OUTLINE := Color("#1d1420")
## Pinte com estas duas cores o que deve ficar na cor de aparência (clara e
## sombra).
const KEY_LIGHT := Color("#ff00ff")
const KEY_DARK := Color("#aa00aa")
const DARKEN := 0.35
## Quantas montagens ficam guardadas; a usada há mais tempo sai primeiro.
const CACHE_LIMIT := 24

## Raças baixas e altas: linhas tiradas (ou repetidas) do corpo padrão. A roupa e
## o equipamento, desenhados no padrão, recebem o mesmo corte na montagem.
const SHORTER := {&"anao": [10, 12], &"goblinoide": [9, 12], &"fada": [12]}
const TALLER := {&"orc": [10]}

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func cache_size() -> int:
	return _cache.size()


## Null se falta o corpo da raça ou a roupa da classe (cai no desenho reserva).
static func compose(data: StudentData, state: StringName) -> Texture2D:
	var slots := data.equipment.keys()
	slots.sort()
	var worn := ""
	for slot: Variant in slots:
		worn += "|%s=%s" % [slot, data.equipment[slot]]
	var key := "%s|%s|%d|%s%s" % [data.race_id, data.student_class_id, data.appearance_index, state, worn]
	var texture: Texture2D
	if _cache.has(key):
		texture = _cache[key]
		## Reinsere no fim: a ordem das chaves é a ordem de uso.
		_cache.erase(key)
	else:
		texture = _build(data, state)
		if _cache.size() >= CACHE_LIMIT:
			_cache.erase(_cache.keys()[0])
	_cache[key] = texture
	return texture


## A camada pelo nome, no estado pedido ou parada; null se não existe.
static func _layer(layer_name: String, state: StringName) -> Image:
	for candidate: StringName in [state, &"idle"]:
		var path := "%s%s_%s.png" % [DIR, layer_name, candidate]
		if ResourceLoader.exists(path):
			var image := (load(path) as Texture2D).get_image()
			image.convert(Image.FORMAT_RGBA8)
			return image
	return null


## Arquivos das camadas, na ordem de desenho: [nome, se leva o corte da raça].
static func layer_names(data: StudentData) -> Array:
	var armor: StringName = data.equipment.get(&"armor", &"")
	var accessory: StringName = data.equipment.get(&"accessory", &"")
	var main: StringName = data.equipment.get(&"main_weapon", &"")
	var second: StringName = data.equipment.get(&"secondary_weapon", &"")
	var names: Array = [["corpo_%s" % data.race_id, false], ["roupa_%s" % data.student_class_id, true]]
	if armor != &"":
		names.append(["equip_%s" % armor, true])
	if accessory != &"":
		names.append(["equip_%s" % accessory, true])
	names.append(["tracos_%s" % data.race_id, false])
	## Equipar troca a arma (e o escudo) da classe.
	names.append(["equip_%s" % main if main != &"" else "arma_%s" % data.student_class_id, true])
	names.append(["equip_%s" % second if second != &"" else "mao2_%s" % data.student_class_id, true])
	return names


static func _build(data: StudentData, state: StringName) -> Texture2D:
	var base := _layer("corpo_%s" % data.race_id, state)
	if base == null or _layer("roupa_%s" % data.student_class_id, state) == null:
		return null
	var sheet := Image.create_empty(base.get_width(), base.get_height(), false, Image.FORMAT_RGBA8)
	for entry: Array in layer_names(data):
		var layer := _layer(entry[0], state)
		if layer == null:
			continue
		if entry[1]:
			layer = fit(layer, data.race_id)
		## Camada com menos quadros repete os dela.
		for x in range(0, sheet.get_width(), FRAME):
			var from := x % maxi(FRAME, layer.get_width())
			sheet.blend_rect(layer, Rect2i(from, 0, FRAME, sheet.get_height()), Vector2i(x, 0))
	paint(sheet, StudentLook.appearance_color(data.appearance_index))
	outline(sheet)
	return ImageTexture.create_from_image(sheet)


static func paint(image: Image, color: Color) -> void:
	var dark := color.darkened(DARKEN)
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a == 0.0:
				continue
			if pixel.to_rgba32() == KEY_LIGHT.to_rgba32():
				image.set_pixel(x, y, color)
			elif pixel.to_rgba32() == KEY_DARK.to_rgba32():
				image.set_pixel(x, y, dark)


## Contorno em volta do desenho, quadro a quadro (não vaza para o vizinho).
static func outline(image: Image) -> void:
	for top in range(0, image.get_height(), FRAME):
		for left in range(0, image.get_width(), FRAME):
			var border: Array[Vector2i] = []
			for y in FRAME:
				for x in FRAME:
					if image.get_pixel(left + x, top + y).a > 0.0:
						continue
					for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var near := Vector2i(x, y) + step
						if near.x >= 0 and near.y >= 0 and near.x < FRAME and near.y < FRAME \
								and image.get_pixel(left + near.x, top + near.y).a > 0.0:
							border.append(Vector2i(left + x, top + y))
							break
			for point in border:
				image.set_pixel(point.x, point.y, OUTLINE)


## Cópia com o corte da raça em cada linha de quadros.
static func fit(source: Image, race_id: StringName) -> Image:
	if not SHORTER.has(race_id) and not TALLER.has(race_id):
		return source
	var result := source.duplicate() as Image
	var width := result.get_width()
	for top in range(0, result.get_height(), FRAME):
		## Tira a linha: o que está acima desce 1.
		for row: int in SHORTER.get(race_id, []):
			var above := result.get_region(Rect2i(0, top, width, row))
			result.fill_rect(Rect2i(0, top, width, 1), Color(0, 0, 0, 0))
			result.blit_rect(above, Rect2i(0, 0, width, row), Vector2i(0, top + 1))
		## Repete a linha: ela e o que está acima sobem 1.
		for row: int in TALLER.get(race_id, []):
			var above := result.get_region(Rect2i(0, top + 1, width, row))
			result.blit_rect(above, Rect2i(0, 0, width, row), Vector2i(0, top))
	return result
