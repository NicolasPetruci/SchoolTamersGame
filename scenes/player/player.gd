extends CharacterBody2D

const ArtLibrary := preload("res://common/art_library.gd")
## Zoom dos mapas (escola e litoral), na base 640x360. Fica só aqui: todo mapa
## usa a câmera do avatar. Story 9.3: 1.0 dá 2 px da base por pixel da arte
## (tile de 64x32), inteiro em qualquer janela; antes era 0,83.
const CAMERA_ZOOM := 1.0
## Decisão jogo novo / load / viagem (Story 4.3).
const TravelArrivalScript := preload("res://systems/exploration/travel_arrival.gd")
## Grupo dos menus abertos que usam o direcional (ex.: repertório, Story 2.6):
## com algum nó nele, o avatar não anda.
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"

## Dados do personagem (nome + bolsa). Atributos de combate proprios
## do personagem ainda serao definidos e entram aqui futuramente.
@export var data: PlayerData = PlayerData.new()

@export var speed: float = 160.0

## Espécie da criatura inicial (Story 2.7): criada pela CreatureFactory para
## vir com species_id, que a sinergia espécie × classe usa.
const STARTER_SPECIES := &"dragao_do_fim_filhote"

## Monstro com que o jogador comeca o jogo (so entra em combate, nao aparece no mapa).
## Só usado se o ContentDB não tiver a STARTER_SPECIES.
@export var starter_creature: CreatureData = preload("res://data/species/dragao_do_fim_filhote.tres")

## Item de cura com que o jogador comeca a bolsa (id do ContentDB, Story 4.1).
const STARTER_HEALING_ITEM := &"pocao_pequena"
@export var starter_healing_item_amount: int = 3

## Item chave com que o jogador comeca a bolsa: a Lanterna (o id segue `tocha`
## por causa dos saves). Carregá-la é o que mostra a lanterna no sprite e dá luz
## ao avatar nos períodos escuros (Story 9.10, ver map_light.gd).
const TORCH_ITEM := &"tocha"
## Onde fica o vidro da lanterna em relação aos pés, de frente e olhando para a
## direita: é dali que o brilho sai.
const LANTERN_GLASS := Vector2(-9, -2)

var facing: Vector2 = Vector2(0, 1)
var walk_time: float = 0.0
## Relógio da animação do sprite (Story 9.2).
var _art_time: float = 0.0
var _camera: Camera2D

## A luz do aluno. O addon Lit é GLOBAL (não respeita CanvasLayer), por isso
## ela é desligada durante a luta (ver set_torch_enabled).
var _torch_light: LitPointLight2D
var _torch_allowed := true
## Valores do período vindos do MapLight; vazio fora de um mapa com luz.
var _light_values: Dictionary = {}

func _ready() -> void:
	add_to_group("player")
	_camera = get_node_or_null("Camera2D") as Camera2D
	if _camera != null:
		_camera.zoom = Vector2.ONE * CAMERA_ZOOM
	var entry := TravelArrivalScript.entry_for(SaveManager.pending_load_data != null, GameState.travel_arrival, GameState.player != null)
	if entry == TravelArrivalScript.Entry.LOAD:
		data = SaveManager.pending_load_data.player_data
		position = SaveManager.pending_load_data.overworld_position
		SaveManager.pending_load_data = null
		## As regras de save antigo (recursos do aluno, species_id, XP no piso,
		## dia e chocadeira) rodam no SaveSerializer.player_from_dict e na
		## importação do .tres (Story 4.1).
	elif entry == TravelArrivalScript.Entry.TRAVEL:
		## Chegando de viagem (Story 4.3, hub <-> região): o avatar é recriado a
		## cada troca de cena, mas o jogador é o mesmo. Não roda o jogo novo; a
		## posição de chegada é decidida pelo mapa de destino.
		data = GameState.player
	else:
		## Jogo novo vindo da criação do aluno (Story 2.1).
		var has_new_student := GameState.pending_student != null
		if has_new_student:
			data.student = GameState.pending_student
			data.player_name = GameState.pending_student.student_name
			GameState.pending_student = null
		if data.inventory.tamed_creatures.is_empty():
			data.inventory.add_creature(_take_starter())
		## Item inicial fora do ContentDB (renomeado?): o jogo começa sem ele,
		## com erro no log (sem a lanterna não há luz).
		for starter_id in [STARTER_HEALING_ITEM, TORCH_ITEM]:
			if not ContentDB.has_item(starter_id):
				Log.error("content", "Item inicial '%s' não está no ContentDB" % starter_id)
		if data.inventory.healing_items.is_empty() and ContentDB.has_item(STARTER_HEALING_ITEM):
			data.inventory.add_item(ContentDB.item(STARTER_HEALING_ITEM), starter_healing_item_amount)
		if data.inventory.key_items.is_empty() and ContentDB.has_item(TORCH_ITEM):
			data.inventory.add_item(ContentDB.item(TORCH_ITEM))
		Hatchery.ensure_state(data)
		## Bilhete e pães do embarque (Story 4.10): só no jogo novo de verdade (com
		## aluno), nunca em load, viagem ou fumaça. Depois dos itens
		## iniciais: os pães são cura e, antes, a poção inicial não entraria.
		if has_new_student:
			ParentsMail.deliver_farewell(data)
			## Story 10.1: o que se viu (ou pulou) antes de o jogo existir.
			if GameState.pending_intro:
				for scene_id in StoryRules.INTRO:
					StoryDirector.mark_scene_seen(data, scene_id)
		GameState.pending_intro = false
	GameState.register_player(data)

	GameEvents.inventory_changed.connect(_update_light)
	var map_light := get_tree().get_first_node_in_group(&"map_light")
	if map_light != null:
		apply_light(map_light.shown())
	_follow_camera()

## Onde a câmera fica para o mundo cair em pixel inteiro: no passo do pixel da
## arte (o mesmo do sprite, então os dois andam juntos) e, com a janela de lado
## ímpar, o meio pixel do centro da tela descontado.
static func camera_position(target: Vector2, view: Vector2) -> Vector2:
	var half := view / 2.0
	return target.snapped(Vector2.ONE * ArtLibrary.SCALE) + half - half.floor()

func _follow_camera() -> void:
	if _camera != null:
		_camera.global_position = camera_position(global_position, get_viewport_rect().size)

## Compara pelo id do item (Story 4.1), que sobrevive ao save/load.
func _has_torch() -> bool:
	for stack in data.inventory.key_items:
		if stack.item != null and stack.item.id == TORCH_ITEM:
			return true
	return false

## Chamado pelo MapLight quando a luz do período muda. O avatar não recebe o
## Lit (a própria luz o deixava quase branco): o tom do período vai direto nele.
func apply_light(values: Dictionary) -> void:
	_light_values = values
	self_modulate = values["sprite"]
	_update_light()


## Chamado ao entrar e sair de combate: a luz do mapa não aparece na luta, que
## tem o ambiente dela (ver combat.gd:_build_ui).
func set_torch_enabled(value: bool) -> void:
	_torch_allowed = value
	_update_light()


## "" sem o item: nem lanterna nem luz. Senão a folha do período.
func lantern_art(state: StringName) -> Texture2D:
	if not _has_torch():
		return null
	return ArtLibrary.lantern(_light_values.get("lantern", false), state)


func _update_light() -> void:
	var wanted := _torch_allowed and _has_torch() and float(_light_values.get("light_energy", 0.0)) > 0.0
	if _torch_light == null:
		if not wanted:
			return
		_torch_light = LitPointLight2D.new()
		## Sem a sombra, pedra e árvore não barravam a luz.
		_torch_light.shadow_enabled = true
		add_child(_torch_light)
	_torch_light.enabled = wanted
	if wanted:
		_torch_light.color = _light_values["light_color"]
		_torch_light.energy = _light_values["light_energy"]
		_torch_light.range = _light_values["light_range"]
		_torch_light.height = _light_values["light_height"]
		_place_light()


## O brilho sai da lanterna, que troca de lado de costas e espelhada.
func _place_light() -> void:
	var side := -1.0 if (facing.y < 0.0) != (facing.x < 0.0) else 1.0
	_torch_light.position = Vector2(LANTERN_GLASS.x * side, LANTERN_GLASS.y)


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	## Menu navegável pelo direcional aberto (repertório, Story 2.6): o mesmo
	## input anda nas linhas, então o avatar fica parado.
	if get_tree().get_first_node_in_group(MOVEMENT_BLOCKER_GROUP) != null:
		input_dir = Vector2.ZERO
	var iso_dir := Vector2(input_dir.x - input_dir.y, (input_dir.x + input_dir.y) * 0.5)

	if iso_dir.length() > 0.0:
		iso_dir = iso_dir.normalized()
		facing = iso_dir
		walk_time += delta * 10.0
	else:
		walk_time = 0.0

	velocity = iso_dir * speed
	move_and_slide()
	position = IsoGrid.clamp_to_bounds(position)

	z_index = int(position.y)
	if _torch_light != null:
		_place_light()
	_follow_camera()
	_art_time += delta
	queue_redraw()

func _draw() -> void:
	var texture := ArtLibrary.student(data.student, ArtLibrary.WALK if velocity.length() > 0.0 else ArtLibrary.IDLE)
	if texture != null:
		_draw_art(texture)
		return
	var bob := sin(walk_time) * 2.0 if velocity.length() > 0.0 else 0.0

	_draw_ellipse(Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))

	var body_center := Vector2(0, -14 + bob)
	_draw_ellipse(body_center, Vector2(10, 14), Color(0.2, 0.6, 1.0))

	_draw_ellipse(Vector2(0, -30 + bob), Vector2(7, 7), Color(1.0, 0.85, 0.7))

	var nose_pos := body_center + facing * 10.0
	draw_circle(nose_pos, 3.0, Color(1.0, 0.3, 0.3))

## Sprite do aluno: de costas quando sobe a tela, espelhado quando vai para a
## esquerda (Story 9.2).
func _draw_art(texture: Texture2D) -> void:
	var state := ArtLibrary.WALK if velocity.length() > 0.0 else ArtLibrary.IDLE
	var offset := ArtLibrary.snap_offset(global_position)
	_draw_ellipse(offset + Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))
	var row := ArtLibrary.ROW_BACK if facing.y < 0.0 else ArtLibrary.ROW_FRONT
	ArtLibrary.draw(self, texture, ArtLibrary.frame_at(texture, _art_time, state), row, facing.x < 0.0, offset + Vector2(0, 6))
	## Camada própria, por cima de tudo (escudo, asa e roupa não a escondem).
	var lantern := lantern_art(state)
	if lantern != null:
		ArtLibrary.draw(self, lantern, ArtLibrary.frame_at(lantern, _art_time, state), row, facing.x < 0.0, offset + Vector2(0, 6))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 24
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


## A criatura do ovo escolhido (Story 3.1), consumida do GameState; sem
## escolha (fumaças, teste), a Fagulha de _new_starter.
func _take_starter() -> CreatureData:
	var chosen := GameState.pending_starter
	if chosen != null:
		GameState.pending_starter = null
		return chosen
	return _new_starter()


## Criatura inicial do jogo novo: cópia da espécie pelo ContentDB (com
## species_id). Sem a espécie, cai na cópia do starter_creature, com aviso e
## com o mesmo species_id, para a sinergia valer igual.
func _new_starter(species_id: StringName = STARTER_SPECIES) -> CreatureData:
	var creature := CreatureFactory.from_species(species_id)
	if creature != null:
		return creature
	Log.warn("content", "Especie inicial '%s' nao encontrada; usando starter_creature" % species_id)
	var fallback: CreatureData = starter_creature.duplicate(true)
	fallback.species_id = species_id
	return fallback
