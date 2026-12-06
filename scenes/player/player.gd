extends CharacterBody2D

const LitReceiver := preload("res://common/lit_receiver.gd")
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

## Item de cura com que o jogador comeca a bolsa.
@export var starter_healing_item: ItemData = preload("res://resources/healing_item/exemplo_pocao_pequena.tres")
@export var starter_healing_item_amount: int = 3

## Item chave com que o jogador comeca a bolsa — carregar a tocha e' o que faz
## o avatar emitir luz (ver _has_torch/_add_torch_glow), pra' dar pra' enxergar
## algo no overworld escurecido pelo ambiente do addon Lit.
@export var starter_torch: KeyItemData = preload("res://resources/key_item/tocha.tres")

var facing: Vector2 = Vector2(0, 1)
var walk_time: float = 0.0

## Referencia direta pra' poder desligar a luz enquanto dura um combate (ver
## set_torch_enabled) — sem isso ela continuava acesa em cima do avatar
## parado no overworld, e o addon Lit e' GLOBAL (nao respeita CanvasLayer:
## ver light_packer.gd), entao ela vazava e aparecia no meio da tela do
## combate tambem.
var _torch_light: LitPointLight2D

## Multiplayer (Fase 1, MVP): qual peer controla ESTE avatar. Em modo solo
## (sem NetworkManager conectado) isso e' ignorado — o jogador sempre
## controla o proprio avatar, como antes. So' importa quando main.gd spawna
## um avatar por peer conectado (ver _setup_multiplayer_players()).
var peer_id: int = 1

func _ready() -> void:
	add_to_group("player")
	material = LitReceiver.shared_material()
	if not _is_locally_controlled():
		## Avatar do OUTRO jogador — nao mexe em GameState/save, so' existe
		## pra ser desenhado na posicao que ele mandar via RPC. Nao da' pra'
		## saber se ele esta' com a tocha sem sincronizar inventario por RPC
		## (fora de escopo aqui), entao assume que sim — mesma simplificacao
		## das criaturas fixas do duelo coop.
		_add_torch_glow()
		return

	if SaveManager.pending_load_data != null:
		data = SaveManager.pending_load_data.player_data
		position = SaveManager.pending_load_data.overworld_position
		SaveManager.pending_load_data = null
		## Save da 2.1: aluno sem Vida/Vigor/Energia ganha os da classe (Story 2.3).
		StudentProgression.ensure_resources(data.student)
		## Save de antes da 2.7: criatura sem species_id não ganha sinergia.
		## Story 3.4: as guardadas no estábulo também.
		## Story 3.5: XP da curva velha vai ao piso do nível e, se já paga
		## níveis da curva nova, a criatura sobe no load.
		for creature in data.inventory.tamed_creatures + data.inventory.stable_creatures:
			CreatureFactory.backfill_species_id(creature)
			XpCurve.settle(creature)
		## Save de antes da 3.2: sem dia nem incubadora (dia 1, sem ovos).
		Hatchery.ensure_state(data)
	else:
		## Jogo novo vindo da criação do aluno (Story 2.1).
		if GameState.pending_student != null:
			data.student = GameState.pending_student
			data.player_name = GameState.pending_student.student_name
			GameState.pending_student = null
		if data.inventory.tamed_creatures.is_empty():
			data.inventory.add_creature(_take_starter())
		if data.inventory.healing_items.is_empty():
			data.inventory.add_item(starter_healing_item, starter_healing_item_amount)
		if data.inventory.key_items.is_empty():
			data.inventory.add_item(starter_torch)
		Hatchery.ensure_state(data)
	GameState.register_player(data)

	if _has_torch():
		_add_torch_glow()

## Compara por resource_path (nao por referencia direta) pra' sobreviver ao
## save/load: o item volta desserializado como uma instancia nova, mas ainda
## apontando pro mesmo arquivo .tres externo.
func _has_torch() -> bool:
	for stack in data.inventory.key_items:
		if stack.item != null and stack.item.resource_path == starter_torch.resource_path:
			return true
	return false

## Luz suave que acompanha o avatar enquanto ele carrega a tocha (Lit, ver
## addons/lit).
func _add_torch_glow() -> void:
	var glow := LitPointLight2D.new()
	glow.color = Color(1.0, 0.92, 0.75)
	glow.energy = 1.3
	glow.range = 260.0
	glow.height = 24.0
	## Sem isso pedra/arvore (ver scenes/main/scenery_prop.gd:_add_light_occluder)
	## nao bloqueavam nada — a luz atravessava tudo. shadow_enabled desligado
	## e' o padrao do LitPointLight2D.
	glow.shadow_enabled = true
	add_child(glow)
	_torch_light = glow

## Chamado por main.gd ao entrar/sair de combate (ver _enter_combat/
## _on_combat_finished) — a luz do overworld nao deve aparecer durante a
## luta, que tem seu proprio ambiente/iluminacao (ver combat.gd:_build_ui).
func set_torch_enabled(value: bool) -> void:
	if _torch_light != null:
		_torch_light.enabled = value

func _is_locally_controlled() -> bool:
	if multiplayer.multiplayer_peer == null:
		return true
	return peer_id == multiplayer.get_unique_id()

func _physics_process(delta: float) -> void:
	if not _is_locally_controlled():
		## So' desenha onde o dono mandou por ultimo (ver rpc_receive_position) —
		## nao le input nem processa fisica local pro avatar de outro jogador.
		z_index = int(position.y)
		queue_redraw()
		return

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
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
	queue_redraw()

	if multiplayer.multiplayer_peer != null:
		rpc_receive_position.rpc(position, facing)

## Broadcast leve e "unreliable" de proposito (posicao continua, perder um
## pacote de vez em quando nao importa — o proximo corrige). So' quem NAO e'
## dono deste avatar aplica o valor recebido.
@rpc("any_peer", "call_remote", "unreliable")
func rpc_receive_position(new_position: Vector2, new_facing: Vector2) -> void:
	if _is_locally_controlled():
		return
	position = new_position
	facing = new_facing

func _draw() -> void:
	var bob := sin(walk_time) * 2.0 if velocity.length() > 0.0 else 0.0

	_draw_ellipse(Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))

	var body_center := Vector2(0, -14 + bob)
	_draw_ellipse(body_center, Vector2(10, 14), Color(0.2, 0.6, 1.0))

	_draw_ellipse(Vector2(0, -30 + bob), Vector2(7, 7), Color(1.0, 0.85, 0.7))

	var nose_pos := body_center + facing * 10.0
	draw_circle(nose_pos, 3.0, Color(1.0, 0.3, 0.3))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 24
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


## A criatura do ovo escolhido (Story 3.1), consumida do GameState; sem
## escolha (fumaças, multiplayer, teste), a Fagulha de _new_starter.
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
