extends RefCounted
## Carregador único da arte em pixel (Story 9.2). Resolve o PNG pela convenção de
## nome e devolve null, sem erro, quando ele não existe: aí quem desenha usa o
## desenho provisório de antes. Assim a arte entra uma entidade por vez, e trocar
## um PNG muda o jogo sem mexer em código. Só a apresentação usa isto: `systems/`
## não conhece arte. Entra por preload (sem class_name), como o LitReceiver.
##
## Convenção (a mesma do docs/guia-de-arte.md):
##   res://assets/art/creatures/<especie>_<idle|walk>.png   linha 0 macho (e sem
##     sexo), linha 1 fêmea; `<especie>_<estagio>_<idle|walk>.png` para os
##     estágios de evolução (1 em diante; o 0 não leva número)
##   res://assets/art/student_layers/   o aluno em camadas (student_art.gd);
##     res://assets/art/students/<raca>_<classe>_<idle|walk>.png, se existir,
##     vence as camadas. Linha 0 de frente, linha 1 de costas
##   res://assets/art/student_layers/lanterna_<acesa|apagada>_<idle|walk>.png
##     a lanterna, com o mesmo formato (só no mapa)
##   res://assets/art/npcs/<id>_<idle|walk>.png   NPCs e moradores: linha 0 de
##     frente e, se houver, linha 1 de costas
##   res://assets/art/items/<id>.png   ícones de objeto (24x24, um desenho só),
##     pelo id do item; `ovo_<especie>`, `incubadora`, `moedas` e `reserva`
## Colunas são quadros de 16x16; a quantidade sai da largura. Os desenhos olham
## para a direita.

const StudentArt := preload("res://common/student_art.gd")

const ROOT := "res://assets/art/"
const CREATURES_DIR := ROOT + "creatures/"
const STUDENTS_DIR := ROOT + "students/"
const LAYERS_DIR := StudentArt.DIR
const NPCS_DIR := ROOT + "npcs/"
const TILES_DIR := ROOT + "tiles/"
## Ícones de itens e objetos (Story 9.6). Quem mostra usa common/item_icon.gd.
const ITEMS_DIR := ROOT + "items/"
## Objetos do cenário (Story 9.3): `<lugar>_<nome>.png`, um desenho só.
const PROPS_DIR := ROOT + "props/"
## Arte da interface (Story 9.5): folhas de quadros quadrados.
const UI_DIR := ROOT + "ui/"

const IDLE := &"idle"
const WALK := &"walk"
const STATES: Array[StringName] = [IDLE, WALK]

## Lado do quadro de um sprite, em pixels do PNG.
const FRAME := 16
## Tamanho de um tile isométrico no PNG.
const TILE := Vector2i(32, 16)
## Pixels de mundo por pixel da arte: o tile 32x16 cobre a célula 64x32.
const SCALE := 2.0
## Quadros por segundo de cada estado. A velocidade fica só aqui.
const FPS := {IDLE: 3.0, WALK: 8.0}

const ROW_MALE := 0
const ROW_FEMALE := 1
const ROW_FRONT := 0
const ROW_BACK := 1

## Caminho sem estado -> folha (ou null). Guarda a referência: quem desenha em
## `_draw` só deixa o RID no comando, e uma textura sem dono é liberada e vira um
## quadrado branco. Guarda também o "não existe", para não procurar a cada quadro.
static var _cache: Dictionary = {}


## PNG do chão pelo nome; null sem arte.
static func tile(tile_name: String) -> Texture2D:
	return _load_path(TILES_DIR + tile_name + ".png")


## Objeto do cenário pelo nome; null sem arte.
static func prop(prop_name: StringName) -> Texture2D:
	return _load_path(PROPS_DIR + String(prop_name) + ".png")


## Ícone de objeto pelo nome; null sem arte (o item_icon dá a reserva).
static func item_art(file_name: StringName) -> Texture2D:
	return _load_path(ITEMS_DIR + String(file_name) + ".png")


static func _load_path(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _cache[path]


## O objeto com o meio da base em `base`, para a ordem de desenho valer pela base.
static func draw_prop(canvas: CanvasItem, texture: Texture2D, base: Vector2) -> void:
	if texture == null:
		return
	var size := texture.get_size() * SCALE
	canvas.draw_texture_rect(texture, Rect2(base - Vector2(size.x / 2.0, size.y), size), false)


## Folha da criatura; null se a espécie não tem arte. Sem o `walk`, o `idle`
## serve andando.
static func creature(species_id: StringName, state: StringName = IDLE) -> Texture2D:
	if species_id == &"":
		return null
	return _load_state(CREATURES_DIR + String(species_id), state)


## O desenho do estágio em que a criatura está; estágio sem arte própria (ou
## desconhecido, vindo da rede) usa o do anterior até chegar na espécie.
static func of_creature(data: CreatureData, state: StringName = IDLE) -> Texture2D:
	if data == null or data.species_id == &"":
		return null
	var stages := 0 if data.evolution_line == null else data.evolution_line.stages.size()
	for stage in range(mini(data.evolution_stage_index, stages - 1), 0, -1):
		var texture := _load_state("%s%s_%d" % [CREATURES_DIR, data.species_id, stage], state)
		if texture != null:
			return texture
	return creature(data.species_id, state)


## Folha do aluno: o PNG inteiro de raça e classe, se houver, ou a montagem em
## camadas com o equipamento e a cor de aparência; null se falta a arte.
static func student(data: StudentData, state: StringName = IDLE) -> Texture2D:
	if data == null or data.race_id == &"" or data.student_class_id == &"":
		return null
	var whole := _load_state("%s%s_%s" % [STUDENTS_DIR, data.race_id, data.student_class_id], state)
	return whole if whole != null else StudentArt.compose(data, state)


## A lanterna do aluno (Story 9.10), desenhada por cima do sprite no mapa.
static func lantern(lit: bool, state: StringName = IDLE) -> Texture2D:
	return _load_state(LAYERS_DIR + ("lanterna_acesa" if lit else "lanterna_apagada"), state)


## Folha de um NPC ou morador; null sem arte.
static func npc(id: StringName, state: StringName = IDLE) -> Texture2D:
	if id == &"":
		return null
	return _load_state(NPCS_DIR + String(id), state)


static func _load_state(base: String, state: StringName) -> Texture2D:
	var key := "%s_%s" % [base, state]
	if not _cache.has(key):
		_cache[key] = _find(base, state)
	return _cache[key]


static func _find(base: String, state: StringName) -> Texture2D:
	for candidate: StringName in [state, IDLE]:
		var path := "%s_%s.png" % [base, candidate]
		## ResourceLoader, não FileAccess: o jogo exportado não tem o PNG solto.
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


## Criatura sem sexo (a domada) usa a linha do macho.
static func row_for_sex(sex: int) -> int:
	return ROW_FEMALE if sex == CreatureData.Sex.FEMALE else ROW_MALE


static func frame_count(texture: Texture2D) -> int:
	return maxi(1, texture.get_width() / FRAME)


static func frame_at(texture: Texture2D, time: float, state: StringName) -> int:
	return int(time * float(FPS[state])) % frame_count(texture)


## Região do quadro na folha. Folha de uma linha só serve para todos.
static func region(texture: Texture2D, frame: int, row: int) -> Rect2:
	var last_row := maxi(0, texture.get_height() / FRAME - 1)
	return Rect2(frame * FRAME, mini(row, last_row) * FRAME, FRAME, FRAME)


## Quanto somar a um desenho em `global_position` para ele cair em pixel inteiro
## da arte (sem isso o sprite "treme" ao andar).
static func snap_offset(global_position: Vector2) -> Vector2:
	return global_position.snapped(Vector2.ONE * SCALE) - global_position


## Desenha um quadro com o meio da base (os pés) em `feet`.
static func draw(canvas: CanvasItem, texture: Texture2D, frame: int, row: int, flip: bool, feet: Vector2, scale: float = SCALE) -> void:
	var side := FRAME * scale
	var corner := feet - Vector2(side / 2.0, side)
	## Largura negativa espelha sem mudar o canto.
	canvas.draw_texture_rect_region(texture, Rect2(corner, Vector2(-side if flip else side, side)), region(texture, frame, row))


## O primeiro quadro, ampliado sem suavizar, para botão e retrato. Ampliar a
## imagem (em vez de esticar o controle) mantém os pixels quadrados.
static func icon(texture: Texture2D, row: int = 0, scale: int = 1) -> Texture2D:
	if texture == null:
		return null
	var image := texture.get_image().get_region(Rect2i(region(texture, 0, row)))
	image.resize(FRAME * scale, FRAME * scale, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


static func creature_icon(data: CreatureData, scale: int = 1) -> Texture2D:
	return null if data == null else icon(of_creature(data), row_for_sex(data.sex), scale)


static func student_icon(data: StudentData, scale: int = 1) -> Texture2D:
	return icon(student(data), ROW_FRONT, scale)


## Retrato pronto para uma tela (quadrado, sem pegar o mouse); null sem arte.
static func portrait(texture: Texture2D) -> TextureRect:
	if texture == null:
		return null
	var rect := TextureRect.new()
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
