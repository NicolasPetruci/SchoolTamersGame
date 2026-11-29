extends CanvasLayer

const LitReceiver := preload("res://common/lit_receiver.gd")

signal finished(victory: bool)

## Resultado detalhado da luta, setado ANTES de emitir finished. O sinal
## continua so' com o bool (host/cliente dependem dele), mas o solo precisa
## distinguir fuga de derrota (ver main.gd:_on_combat_finished): fuga = monstro
## em recarga; derrota total = desmaio + recarga.
enum Outcome { VITORIA, FUGA, DERROTA }
var outcome: Outcome = Outcome.DERROTA

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1
## A duração padrão de efeitos vive no BalanceConfig (effect_duration_turns).
const MAX_LOG_LINES := 8

## Tamanho do losango de cada celula na grade isometrica (mesma proporcao
## 2:1 do chao do overworld — ver common/iso_grid.gd). O grid de combate e'
## um Node2D/Control proprio, entao nao depende do IsoGrid do overworld,
## so' usa a mesma matematica de projecao.
const ISO_TILE_W := 64.0
const ISO_TILE_H := 32.0
## Quanto cada nivel de altura (pedra) sobe visualmente a celula, em pixels.
const ISO_HEIGHT_LIFT := 8.0

## O que uma celula esta destacando agora (so' existe enquanto pending_mode
## for "move"/"target_attack"/"target_ability" — ver _compute_highlighted_cells).
enum CellHighlight { NONE, MOVE_RANGE, ATTACK_RANGE, ATTACK_TARGET }

@export var grid_size: Vector2i = Vector2i(8, 6)

## --- Arena procedural (so' combate local — ver _generate_arena_shape) ---
## Os numeros da arena vivem no BalanceConfig: arena_min/max_width,
## arena_min/max_height, arena_max_corner_cut e arena_hole_ratio.
## Profundidade maxima do corte em cada canto (em celulas). So' corta canto,
## nunca o meio da arena — garante que ela fica sempre conectada de ponta a
## ponta, sem precisar verificar alcançabilidade depois de gerar.
## (BalanceConfig.arena_max_corner_cut)
## Fracao de celulas (do que sobrou depois dos cantos) que _carve_arena_holes
## tenta transformar em buraco (celula intransponivel, fora de valid_cells) —
## da' bifurcacoes/corredores em vez de sempre um octogono cheio. So' aceita
## a remocao se a arena continuar 100% conectada (ver _is_arena_connected);
## senao desiste daquela celula e tenta a proxima candidata.
## (BalanceConfig.arena_hole_ratio)
## Celulas que realmente fazem parte da arena deste combate (grid_size e' so'
## a caixa delimitadora — pode ter cantos cortados fora dela). Preenchido por
## _generate_arena_shape()/_use_default_rectangular_arena() no inicio de
## start_combat(), antes de _build_ui() montar a grade visual.
var valid_cells: Dictionary = {}

## --- Layout do HUD (tabuleiro centralizado, resto flutua ao redor — ver _build_ui) ---
const PANEL_WIDTH := 220.0
const INSPECT_HEIGHT := 44.0
const INSPECT_WIDTH := 340.0
const LOG_HEIGHT := 160.0
const LOG_WIDTH := 280.0
## Altura da barra escura de acao no rodape da tela (ver _build_ui/
## _show_main_action_menu) e largura maxima do menu centralizado dentro dela
## (4 botoes no repouso, ate 5 nos submenus de ataque/slots).
const ACTION_BAR_HEIGHT := 64.0
const ACTION_MENU_WIDTH := 640.0
## Quantos slots fixos aparecem no submenu de Tecnica/Magica (vazios ficam
## desabilitados — ver _show_attack_slot_menu). Criaturas podem ter ate 6
## ataques no total (ver CreatureData.MAX_ATTACKS) misturando os dois tipos.
const ATTACK_SLOT_COUNT := 4

## --- Camera do tabuleiro (ver _apply_camera_offset/_pan_camera/_zoom_camera) ---
## O tabuleiro pode chegar a 20x20 (ver BalanceConfig.arena_max_width/height) — maior que
## isso em pixels nao caberia na tela. A "camera" e' um deslocamento (+ escala,
## pro zoom) de grid_container dentro de uma janela (grid_viewport,
## clip_contents ligado, dimensionada em _build_ui a partir do tamanho real
## da tela). Comeca focada na primeira unidade do jogador a cada turno, mas o
## jogador pode arrastar/zoomar livremente por conta propria a qualquer
## momento (ver _on_cell_raw_input/_process) — o foco automatico so' reancora
## quando um novo turno comeca.
const MIN_ZOOM := 0.6
const MAX_ZOOM := 3.0
const ZOOM_STEP := 0.12
## Abaixo disso (em pixels) um clique na grade conta como toque simples, nao
## arrasto — evita que a camera treme 1-2px num clique normal de mira/inspecao.
const DRAG_THRESHOLD := 10.0
var grid_viewport: Control
var _iso_grid_width: float = 0.0
var _iso_grid_height: float = 0.0
var _viewport_size: Vector2 = Vector2.ZERO
var _camera_focus_pos: Vector2i = Vector2i.ZERO
## Estado do gesto atual na grade — ver _on_cell_raw_input.
var _press_pos: Vector2i = INVALID_CELL
var _press_viewport_pos: Vector2 = Vector2.ZERO
var _drag_mode: String = ""  ## "" (ainda indefinido) | "unit" | "camera"

## --- Visao/tocha (item chave "Tocha", ver player.gd) ---
## Fora do raio de visao limpa de toda unidade viva do time do jogador, a
## celula escurece em faixas (ver _vision_darkness_factor) — isso NAO esconde
## nada de verdade da logica do jogo (a IA/alcance nao respeitam isso), so'
## fica visualmente dificil de enxergar, dando o motivo pra precisar de luz
## no mapa escurecido (ver addons/lit e o _build_ui abaixo).
const VISION_DIM_BAND := 2
const VISION_DARK_BAND := 1
const VISION_FACTOR_DIM := 0.68
const VISION_FACTOR_DARK := 0.42
const VISION_FACTOR_HIDDEN := 0.22

var units: Array[CombatUnit] = []
## Criaturas domadas que NAO estao lutando agora (so' preenchido em modo
## local — ver start_combat/_swap_active_creature). Trocar pela bolsa poe a
## ativa aqui e tira uma daqui pra' dentro.
var player_bench: Array[CreatureData] = []
## Toda criatura NOSSA que esteve ativa em algum momento desta luta (a
## inicial + qualquer uma trocada pra' dentro) — usado pra' dividir o XP no
## final entre todo mundo que participou, nao so' quem terminou a luta (ver
## _apply_victory_xp). Chave = CreatureData, valor sempre true (so' um set).
var _player_creatures_used: Dictionary = {}
var turn_order: Array[CombatUnit] = []
var turn_index: int = -1
var round_number: int = 0
var current_unit: CombatUnit
## Quantos quadrados current_unit ja andou NESTE turno — pode mover em
## varias vezes seguidas, contanto que a soma nao ultrapasse
## current_unit.effective_movement() (ver _enter_move_mode/_undo_movement). Reseta a cada
## _start_next_turn().
var movement_used_this_turn: int = 0
## Posicao de current_unit no INICIO do turno atual — "Desfazer Movimentacao"
## volta pra ca e zera movement_used_this_turn.
var turn_start_pos: Vector2i = Vector2i.ZERO

var pending_mode: String = ""
var pending_attack: AttackData
var pending_ability: AbilityData

## Os numeros de terreno (altura da pedra, quantidade de obstaculos, vida e
## dano de queda da arvore) vivem no BalanceConfig.

## Sentinela de "celula invalida/nao encontrada" (coordenadas de grade sao sempre >= 0).
const INVALID_CELL := Vector2i(-1, -1)
## Quantos passos a mais (sobre a distancia direta) a IA aceita andar a mais
## pra contornar um obstaculo antes de preferir atacar uma arvore no caminho.
const AI_DETOUR_ALLOWANCE := 2

## grid_pos -> altura extra da celula (pedras elevam +1; ausente = chao normal, altura 0).
var terrain_heights: Dictionary = {}
## grid_pos -> "pedra" (eleva altura, NAO bloqueia movimento) ou "arvore" (bloqueia
## movimento, altura normal). Usado tanto pra regras de combate quanto pro desenho da grade.
var terrain_obstacles: Dictionary = {}
## grid_pos -> {"hp": int, "max_hp": int, "fallen": bool}. So existe uma entrada
## aqui pra celulas onde terrain_obstacles[pos] == "arvore".
var trees: Dictionary = {}

## Container "livre" (sem layout automatico) — cada celula e' posicionada a
## mao em coordenadas isometricas, nao numa grade de linhas/colunas.
var grid_container: Control
## pos -> nos da celula: Polygon2D (fundo em losango, so' a cor indica o que
## tem ali) e Button (invisivel — clique/hover). Sem texto fixo na celula:
## nome/vida/descricao so' aparecem no tooltip (hover) e em inspect_label
## (clique), ver _cell_description().
var cell_polygons: Dictionary = {}
var cell_buttons: Dictionary = {}
## pos -> Polygon2D de icone (quadrado azul/vermelho pra unidade do jogador/
## inimiga, triangulo verde pra arvore em pe, circulo marrom pra pedra) —
## reforca o que a cor do losango ja diz com uma FORMA tambem, ver
## _refresh_grid_ui/_marker_shape_points. Escondido (visible=false) em
## celulas vazias/sem nada disso.
var cell_markers: Dictionary = {}
## pos -> CellHighlight, recalculado a cada _refresh_grid_ui() a partir do
## pending_mode atual (ver _compute_highlighted_cells).
var cell_highlights: Dictionary = {}
## Canto onde a celula (0,0) fica desenhada dentro de grid_container — da'
## margem suficiente pras celulas de indice negativo (col-row) nao vazarem
## pra fora do container. Calculado uma vez em _build_ui().
var _grid_origin: Vector2 = Vector2.ZERO

var action_panel: VBoxContainer
var log_label: Label
## Fica sempre visivel (mesmo com o log minimizado) pra' poder reabrir — ver
## _toggle_log_minimized.
var log_minimize_btn: Button
var _log_minimized: bool = false
var turn_label: Label
## Barra de vida logo abaixo do turno (ver _build_ui/_refresh_grid_ui) — segue
## a ultima unidade NOSSA que teve turno (ver _hud_tracked_unit), entao
## continua visivel mesmo durante o turno do inimigo em vez de sumir.
var hp_bar: ProgressBar
var hp_bar_label: Label
var _hud_tracked_unit: CombatUnit
## Mostra a descricao da ultima celula clicada (ver _cell_description) —
## unico jeito de "fixar" a info na tela, ja' que o tooltip nativo some
## quando o mouse sai de cima. Funciona em qualquer turno (so' leitura).
var inspect_label: Label
var log_lines: Array[String] = []

## Acoes bonus da bolsa por combate: BalanceConfig.bonus_actions_per_combat.
var player_bonus_actions_remaining := BalanceConfig.current().bonus_actions_per_combat

## true quando o jogador fugiu pelo botao Fugir — a luta acaba como FUGA sem
## abrir a troca obrigatoria (fugir e' sair da luta, nao so' tirar a criatura).
var _player_chose_flee: bool = false
## true enquanto a bolsa de troca obrigatoria esta aberta (ativa caiu com
## banco vivo) — o combate fica "pausado": _start_next_turn nao avanca, e
## cliques na grade/menu sao ignorados ate a escolha (ver _open_forced_swap_bag).
var _awaiting_forced_swap: bool = false

## Menu principal de acao (Ataque/Defesa/Bolsa/Fugir + submenus — ver
## _show_main_action_menu), na barra escura centralizada no rodape do HUD.
var main_action_menu: HBoxContainer
const bag_ui_scene := preload("res://scenes/bag_ui/bag_ui.tscn")

## --- Multiplayer (MVP simplificado — ver resumo da implementacao) ---
## "local" (padrao, tudo como sempre) | "host" (autoritativo: rola dado/dano
## de verdade e manda o resultado pro outro lado) | "client" (nunca decide
## nada sozinho — so' pede acoes ao host e espelha o que ele manda de volta).
var network_mode: String = "local"
## Id do OUTRO peer na partida (quem monta a luta define isso antes de
## start_combat() — ver multiplayer_menu.gd).
var remote_peer_id: int = -1
## Seed fixo para repetir uma luta (o do log "Combate iniciado"). -1 = sortear.
## Quem monta a luta (debug, script de teste) define antes de start_combat().
var forced_seed: int = -1
## indice em "units" -> peer_id dono daquela unidade. Preenchido a partir de
## unit_owner_peer_by_index (setado por fora, antes de start_combat()) assim
## que "units" e' montado.
var unit_owner_peer: Dictionary = {}
var unit_owner_peer_by_index: Dictionary = {}

func _ready() -> void:
	## A UI so' e' construida dentro de start_combat(), depois que o formato
	## da arena (variavel agora — ver _generate_arena_shape) e' decidido.
	## _ready() roda antes de quem monta a luta ter chance de setar
	## network_mode/etc, entao construir aqui usaria sempre o grid_size
	## padrao do @export, errado pra combates locais com arena procedural.
	pass

func _get_owner_peer_id(unit: CombatUnit) -> int:
	return unit_owner_peer.get(unit, 1)

## Gera uma arena de tamanho variavel (largura/altura sorteadas) com os 4
## cantos cortados em profundidades independentes e aleatorias — um losango/
## octogono irregular em vez de sempre o mesmo retangulo 8x6. Cortar so'
## canto (nunca o meio) garante que a arena fica sempre conectada de ponta a
## ponta, entao nao precisa verificar alcançabilidade depois.
func _generate_arena_shape() -> void:
	var balance := BalanceConfig.current()
	grid_size = Vector2i(Dice.range_i(balance.arena_min_width, balance.arena_max_width), Dice.range_i(balance.arena_min_height, balance.arena_max_height))
	valid_cells.clear()

	var cut_tl := Dice.range_i(0, balance.arena_max_corner_cut)
	var cut_tr := Dice.range_i(0, balance.arena_max_corner_cut)
	var cut_bl := Dice.range_i(0, balance.arena_max_corner_cut)
	var cut_br := Dice.range_i(0, balance.arena_max_corner_cut)

	for y in grid_size.y:
		for x in grid_size.x:
			if _is_corner_cut(x, y, cut_tl, cut_tr, cut_bl, cut_br):
				continue
			valid_cells[Vector2i(x, y)] = true

	_carve_arena_holes()

## Tenta remover uma fracao (BalanceConfig.arena_hole_ratio) das celulas pro MEIO da arena
## tambem, nao so' os cantos — cada remocao so' fica valendo se a arena
## inteira continuar conectada (BFS a partir de qualquer celula tem que
## alcançar todas as outras); senao desfaz e segue pra proxima candidata.
## E' o que da' os "buracos"/bifurcacoes pedidos sem arriscar isolar um
## pedaco do tabuleiro.
func _carve_arena_holes() -> void:
	var target := int(valid_cells.size() * BalanceConfig.current().arena_hole_ratio)
	if target <= 0:
		return
	var candidates: Array = valid_cells.keys()
	## Dice.shuffle e não Array.shuffle(): o shuffle do Array usa o RNG global
	## e os buracos mudariam com o mesmo seed.
	Dice.shuffle(candidates)
	var carved := 0
	for pos in candidates:
		if carved >= target:
			break
		valid_cells.erase(pos)
		if _is_arena_connected():
			carved += 1
		else:
			valid_cells[pos] = true

## Flood-fill simples sobre valid_cells (4-direcoes) — true se toda celula
## valida e' alcançavel a partir de qualquer outra.
func _is_arena_connected() -> bool:
	if valid_cells.is_empty():
		return true
	var keys: Array = valid_cells.keys()
	var start: Vector2i = keys[0]
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_back()
		for d in dirs:
			var n: Vector2i = cur + d
			if valid_cells.has(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return seen.size() == valid_cells.size()

func _is_corner_cut(x: int, y: int, cut_tl: int, cut_tr: int, cut_bl: int, cut_br: int) -> bool:
	if cut_tl > 0 and x + y < cut_tl:
		return true
	if cut_tr > 0 and (grid_size.x - 1 - x) + y < cut_tr:
		return true
	if cut_bl > 0 and x + (grid_size.y - 1 - y) < cut_bl:
		return true
	if cut_br > 0 and (grid_size.x - 1 - x) + (grid_size.y - 1 - y) < cut_br:
		return true
	return false

## Multiplayer usa sempre o retangulo padrao (sem cantos cortados) — nao
## sincronizamos o formato da arena entre host/cliente, mesma simplificacao
## ja documentada pro terreno (pedra/arvore) em partidas em rede.
func _use_default_rectangular_arena() -> void:
	grid_size = Vector2i(8, 6)
	valid_cells.clear()
	for y in grid_size.y:
		for x in grid_size.x:
			valid_cells[Vector2i(x, y)] = true

## Acha ate' `count` celulas validas comecando na coluna indicada, de cima
## pra baixo — substitui os antigos "cantos fixos" de spawn, ja' que a arena
## agora varia de tamanho/formato. Se os cortes de canto deixarem poucas
## celulas validas naquela coluna (raro, mas possivel com o corte maximo),
## expande a busca pras colunas vizinhas rumo ao centro da arena, em vez de
## empilhar duas unidades na mesma celula.
func _find_spawn_positions(column: int, count: int) -> Array[Vector2i]:
	var direction := 1 if column == 0 else -1
	var positions: Array[Vector2i] = []
	var search_column := column
	var columns_tried := 0

	while positions.size() < count and columns_tried < grid_size.x:
		for row in grid_size.y:
			var pos := Vector2i(search_column, row)
			if valid_cells.has(pos) and not positions.has(pos):
				positions.append(pos)
				if positions.size() >= count:
					break
		search_column += direction
		columns_tried += 1

	while positions.size() < count:
		positions.append(positions[-1] if not positions.is_empty() else Vector2i(column, 0))
	return positions

func start_combat(player_creatures: Array[CreatureData], enemy_creatures: Array[CreatureData]) -> void:
	## Seed antes de qualquer rolagem (arena, terreno, iniciativa): com o seed
	## do log (via forced_seed) dá para repetir a mesma luta. O cliente não
	## rola nada, então não sorteia seed: o que vale é o do log do host.
	if network_mode == "client":
		Log.info("combat", "Combate iniciado (cliente: as rolagens sao do host)")
	else:
		var combat_seed := Dice.begin_combat(forced_seed)
		Log.info("combat", "Combate iniciado (seed %d, modo %s)" % [combat_seed, network_mode])
	units.clear()
	log_lines.clear()
	terrain_heights.clear()
	terrain_obstacles.clear()
	trees.clear()

	if network_mode == "local":
		_generate_arena_shape()
	else:
		_use_default_rectangular_arena()

	_build_ui()

	var player_spawns := _find_spawn_positions(0, player_creatures.size())
	var enemy_spawns := _find_spawn_positions(grid_size.x - 1, enemy_creatures.size())

	## Camera comeca focada na primeira unidade do jogador, com o zoom
	## inicial ja' ajustado pro tamanho da arena (ver _apply_fit_zoom) — uma
	## arena pequena numa tela grande fica pequena/perdida no meio de tanto
	## espaco vazio sem isso, ja' que a janela da camera agora e' sempre a
	## tela inteira (ver _build_ui).
	_camera_focus_pos = player_spawns[0] if not player_spawns.is_empty() else Vector2i(grid_size.x / 2, grid_size.y / 2)
	_apply_fit_zoom()
	_apply_camera_offset()

	player_bench.clear()
	_player_creatures_used.clear()
	if network_mode == "local":
		## So' 1 criatura sua luta por vez agora — as outras ficam de fora
		## (ver player_bench) ate' voce trocar pela bolsa (ver
		## _swap_active_creature/_on_combat_swap_requested). So' vale pro
		## solo: a luta coop em rede continua 1 unidade POR PEER (nao por
		## criatura — cada indice de player_creatures ali e' um jogador
		## diferente, ver unit_owner_peer_by_index), entao mantem o
		## comportamento antigo nesse caso (branch "else" abaixo).
		## Entra a PRIMEIRA criatura viva (nao a [0] cega): uma derrota antiga
		## deixava a lider com vida 0 e toda luta seguinte virava derrota
		## instantanea. main.gd so' chama isso com pelo menos uma viva; as
		## caidas ficam no banco so' pra' aparecer na bolsa (a troca rejeita).
		var lead := _first_living_creature(player_creatures)
		if lead == null and not player_creatures.is_empty():
			lead = player_creatures[0]
		if lead != null:
			var u := CombatUnit.new()
			u.creature = lead
			u.team = TEAM_PLAYER
			u.grid_pos = player_spawns[0]
			units.append(u)
			_player_creatures_used[lead] = true
			for c in player_creatures:
				if c != lead:
					player_bench.append(c)
	else:
		for i in player_creatures.size():
			var u := CombatUnit.new()
			u.creature = player_creatures[i]
			u.team = TEAM_PLAYER
			u.grid_pos = player_spawns[i]
			units.append(u)

	for i in enemy_creatures.size():
		var u := CombatUnit.new()
		u.creature = enemy_creatures[i]
		u.team = TEAM_ENEMY
		u.grid_pos = enemy_spawns[i]
		units.append(u)

	if network_mode != "local":
		for i in units.size():
			if unit_owner_peer_by_index.has(i):
				unit_owner_peer[units[i]] = unit_owner_peer_by_index[i]

	if network_mode == "client":
		## O cliente nunca decide nada sozinho (sem dado, sem iniciativa, sem
		## terreno) — so' monta a lista de unidades/UI e espera o primeiro
		## rpc_apply_state() do host pra saber a posicao/HP/ordem de turno reais.
		_refresh_grid_ui()
		return

	## MVP multiplayer: sem pedra/arvore, pra nao precisar sincronizar HP/
	## estado de arvore entre os dois lados — simplificacao documentada.
	if network_mode == "local":
		_generate_terrain(player_spawns + enemy_spawns)
	_roll_initiative()
	turn_index = -1
	round_number = 1
	player_bonus_actions_remaining = BalanceConfig.current().bonus_actions_per_combat
	_player_chose_flee = false
	_awaiting_forced_swap = false
	for u in units:
		u.dodges_remaining = u.effective_max_dodges()
		u.is_defending = false
	_start_next_turn()

## Funcao pura (static) pra' facilitar teste: primeira criatura com vida, ou
## null se o time inteiro caiu.
static func _first_living_creature(creatures: Array[CreatureData]) -> CreatureData:
	for c in creatures:
		if c.is_alive():
			return c
	return null

func _build_ui() -> void:
	## Preto acinzentado, simples — o xadrez do grid (ver _refresh_grid_ui)
	## fica bem mais claro em compensacao, pra continuar contrastado.
	var background := ColorRect.new()
	background.color = Color(0.08, 0.08, 0.09, 1.0)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	## Ambiente de luz (addon Lit, ver addons/lit) proprio do combate — mais
	## escuro/dramatico que o do overworld. Um LitCanvasModulate novo por
	## combate (a UI inteira e' reconstruida a cada start_combat()) e' liberado
	## junto com o resto quando o combate termina; main.gd:_restore_overworld_ambient()
	## reaplica a escuridao do overworld nesse momento (o Lit nao restaura
	## sozinho o global shader param de quem ja nao esta' mais na arvore).
	var lit_ambient := LitCanvasModulate.new()
	lit_ambient.color = Color(0.42, 0.40, 0.50)
	lit_ambient.ambient_energy = 1.0
	add_child(lit_ambient)

	## Losango da celula (x-y) cresce pra esquerda/cima conforme y aumenta —
	## _grid_origin da' margem suficiente pra nenhuma celula ficar com
	## coordenada negativa dentro do container.
	_grid_origin = Vector2(grid_size.y * (ISO_TILE_W / 2.0), ISO_TILE_H / 2.0)
	_iso_grid_width = (grid_size.x + grid_size.y) * (ISO_TILE_W / 2.0)
	_iso_grid_height = (grid_size.x + grid_size.y) * (ISO_TILE_H / 2.0)

	var screen_size := get_viewport().get_visible_rect().size

	## O tabuleiro em si so' ocupa uma JANELA (grid_viewport, clip_contents
	## ligado) — com a arena podendo chegar a 20x20, o conteudo real quase
	## sempre "vaza" dessa janela, e a camera (zoom/arrasto/foco automatico —
	## ver _apply_camera_offset/_pan_camera/_zoom_camera) desloca
	## grid_container por dentro dela. A janela e' SEMPRE a tela inteira, nao
	## so' ate' o tamanho do tabuleiro (uma arena pequena so' fica centralizada
	## dentro da janela grande — ver _axis_offset — em vez de encolher a
	## janela junto) — todo o resto do HUD (turno/desfazer, log, inspecao,
	## barra de acao) flutua POR CIMA dela, com fundo escuro translucido pra
	## continuar legivel (ver _apply_label_backdrop e a barra de acao em si).
	var viewport_w := screen_size.x
	var viewport_h := screen_size.y
	_viewport_size = Vector2(viewport_w, viewport_h)

	var grid_origin_screen := (screen_size - _viewport_size) / 2.0

	grid_viewport = Control.new()
	grid_viewport.position = grid_origin_screen
	grid_viewport.custom_minimum_size = _viewport_size
	grid_viewport.clip_contents = true
	add_child(grid_viewport)

	grid_container = Control.new()
	## Posicao/escala reais (camera) so' sao conhecidas depois que
	## start_combat() souber onde a unidade do jogador nasceu — ver
	## _apply_camera_offset(). Ate' la' fica na origem (board pequeno, cabe
	## inteiro na janela, entao nem faz diferenca visualmente).
	grid_viewport.add_child(grid_container)

	## So' cria polygon/botao pras celulas que fazem parte da arena — como o
	## grid nao usa layout automatico (cada celula e' posicionada a mao em
	## coordenadas isometricas), "pular" uma celula cortada de canto ja' basta
	## pra ela aparecer como um buraco na forma, sem precisar de nenhum
	## placeholder invisivel.
	var empty_style := StyleBoxEmpty.new()
	for pos in valid_cells.keys():
		var center := _iso_cell_center(pos)

		var polygon := Polygon2D.new()
		polygon.polygon = _diamond_points(ISO_TILE_W / 2.0, ISO_TILE_H / 2.0)
		polygon.position = center
		polygon.material = LitReceiver.shared_material()
		grid_container.add_child(polygon)
		cell_polygons[pos] = polygon

		## Icone da celula (quadrado/triangulo/circulo — ver _marker_shape_points),
		## por cima do losango. Comeca escondido; _refresh_grid_ui decide forma/
		## cor/visibilidade a cada atualizacao, conforme o que estiver na celula.
		var marker := Polygon2D.new()
		marker.position = center
		marker.material = LitReceiver.shared_material()
		marker.visible = false
		grid_container.add_child(marker)
		cell_markers[pos] = marker

		## O botao e' sempre invisivel (nao desenha nada em nenhum estado) —
		## so' existe pra capturar clique/arrasto/hover (tooltip). Todo o
		## visual vem do Polygon2D. IsoCellButton (nao Button puro) restringe
		## o clique/hover ao losango de verdade, nao ao retangulo que o
		## envolve (celulas vizinhas se sobrepoem bastante numa grade iso —
		## ver iso_cell_button.gd), e encaminha clique/arrasto/roda do mouse
		## puro pra _on_cell_raw_input em vez do sinal nativo "pressed" (ver
		## nota em on_raw_input pro motivo: precisamos distinguir toque
		## simples de arrasto ANTES de decidir o que fazer).
		var button := IsoCellButton.new()
		button.half_width = ISO_TILE_W / 2.0
		button.half_height = ISO_TILE_H / 2.0
		button.custom_minimum_size = Vector2(ISO_TILE_W, ISO_TILE_H)
		button.position = center - Vector2(ISO_TILE_W / 2.0, ISO_TILE_H / 2.0)
		button.flat = true
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, empty_style)
		button.on_raw_input = _on_cell_raw_input.bind(pos)
		grid_container.add_child(button)
		cell_buttons[pos] = button

	## --- Topo-esquerda: turno, barra de vida da nossa criatura, e
	## (condicional) desfazer movimentacao ---
	turn_label = Label.new()
	turn_label.position = Vector2(20, 16)
	_apply_label_backdrop(turn_label)
	add_child(turn_label)

	hp_bar_label = Label.new()
	hp_bar_label.position = Vector2(20, 50)
	hp_bar_label.add_theme_font_size_override("font_size", 13)
	_apply_label_backdrop(hp_bar_label, 6.0)
	add_child(hp_bar_label)

	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(20, 80)
	hp_bar.custom_minimum_size = Vector2(200, 14)
	hp_bar.show_percentage = false
	add_child(hp_bar)

	action_panel = VBoxContainer.new()
	action_panel.position = Vector2(20, 102)
	action_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	add_child(action_panel)

	## --- Canto inferior-esquerdo, flutuando por cima do tabuleiro, logo
	## acima da barra de acao: linha de inspecao ---
	inspect_label = Label.new()
	inspect_label.position = Vector2(20, screen_size.y - ACTION_BAR_HEIGHT - INSPECT_HEIGHT - 12)
	inspect_label.custom_minimum_size = Vector2(INSPECT_WIDTH, INSPECT_HEIGHT)
	inspect_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	inspect_label.add_theme_font_size_override("font_size", 13)
	inspect_label.text = "Passe o mouse ou clique numa celula pra ver os detalhes."
	_apply_label_backdrop(inspect_label)
	add_child(inspect_label)

	## --- Topo-direita: log de combate (minimizavel) ---
	log_label = Label.new()
	log_label.position = Vector2(screen_size.x - LOG_WIDTH - 20, 16)
	log_label.custom_minimum_size = Vector2(LOG_WIDTH, LOG_HEIGHT)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_apply_label_backdrop(log_label)
	add_child(log_label)
	log_label.visible = not _log_minimized

	## Fica no canto superior direito do proprio log, por cima dele — sempre
	## visivel (mesmo minimizado), ja que e' o unico jeito de reabrir.
	log_minimize_btn = Button.new()
	log_minimize_btn.custom_minimum_size = Vector2(26, 26)
	log_minimize_btn.position = Vector2(screen_size.x - 20 - 26, 16)
	log_minimize_btn.pressed.connect(_toggle_log_minimized)
	add_child(log_minimize_btn)
	_update_log_minimize_button()

	## --- Barra de acao inferior: Ataque/Defesa/Bolsa/Fugir (+ submenus) ---
	## Fundo escuro atras dela pra destacar da arena clara; o menu fica
	## centralizado dentro da barra (ver BoxContainer.ALIGNMENT_CENTER),
	## qualquer que seja o numero de botoes (4 no repouso, ate 5 nos submenus).
	var action_bar_bg := ColorRect.new()
	action_bar_bg.color = Color(0.06, 0.06, 0.09, 0.88)
	action_bar_bg.anchor_left = 0.0
	action_bar_bg.anchor_right = 1.0
	action_bar_bg.anchor_top = 1.0
	action_bar_bg.anchor_bottom = 1.0
	action_bar_bg.offset_top = -ACTION_BAR_HEIGHT
	action_bar_bg.offset_bottom = 0.0
	add_child(action_bar_bg)

	main_action_menu = HBoxContainer.new()
	main_action_menu.add_theme_constant_override("separation", 12)
	main_action_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	main_action_menu.position = Vector2((screen_size.x - ACTION_MENU_WIDTH) / 2.0, screen_size.y - ACTION_BAR_HEIGHT + 12)
	main_action_menu.custom_minimum_size = Vector2(ACTION_MENU_WIDTH, ACTION_BAR_HEIGHT - 24)
	add_child(main_action_menu)

## Desloca grid_container dentro de grid_viewport (janela fixa, clip_contents
## ligado) pra manter _camera_focus_pos centralizado — a "camera" do
## tabuleiro quando ele e' maior que a janela visivel (ate' 20x20, ver
## BalanceConfig.arena_max_width/height). Chamada no fim de start_combat(), quando ja'
## sabemos onde a unidade do jogador nasceu.
## Fundo preto meio-transparente atras de um Label (turno/inspecao/log) —
## agora que o tabuleiro ocupa quase a tela toda, esses textos flutuam por
## CIMA dele em vez de terem uma faixa propria vazia; sem isso ficariam
## dificeis de ler dependendo do que estiver atras.
func _apply_label_backdrop(label: Label, padding: float = 8.0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	label.add_theme_stylebox_override("normal", style)

func _toggle_log_minimized() -> void:
	_log_minimized = not _log_minimized
	log_label.visible = not _log_minimized
	_update_log_minimize_button()

func _update_log_minimize_button() -> void:
	log_minimize_btn.text = "+" if _log_minimized else "-"
	log_minimize_btn.tooltip_text = "Mostrar log" if _log_minimized else "Minimizar log"

## Zoom inicial de cada combate: encaixa o tabuleiro inteiro na janela (que
## agora e' sempre a tela cheia — ver _build_ui) e aproxima mais um pouco (90%
## da folga exata, pra' sobrar uma margem). Sem isso uma arena pequena numa
## tela grande apareceria minuscula no meio de muito espaco vazio. Chamado
## uma vez por combate, antes do primeiro _apply_camera_offset(); depois
## disso o jogador pode zoomar livremente por conta propria (ver _zoom_camera).
func _apply_fit_zoom() -> void:
	if grid_container == null or _iso_grid_width <= 0.0 or _iso_grid_height <= 0.0:
		return
	var fit := minf(_viewport_size.x / _iso_grid_width, _viewport_size.y / _iso_grid_height)
	var zoom := clampf(fit * 0.9, MIN_ZOOM, MAX_ZOOM)
	grid_container.scale = Vector2(zoom, zoom)

func _apply_camera_offset() -> void:
	if grid_container == null:
		return
	var zoom: float = grid_container.scale.x
	var focus_center := _iso_cell_center(_camera_focus_pos) * zoom
	var raw := _viewport_size / 2.0 - focus_center
	grid_container.position = Vector2(
		_axis_offset(raw.x, _viewport_size.x, _iso_grid_width * zoom),
		_axis_offset(raw.y, _viewport_size.y, _iso_grid_height * zoom),
	)

## Se o conteudo cabe inteiro na janela, so' centraliza (independe do foco —
## e' o mesmo resultado visual de antes da camera existir). Senao, usa o
## deslocamento pedido (raw) mas travado pra' janela nunca mostrar area vazia
## alem da borda do tabuleiro.
func _axis_offset(raw: float, viewport: float, content: float) -> float:
	if content <= viewport:
		return (viewport - content) / 2.0
	return clampf(raw, viewport - content, 0.0)

const CAMERA_PAN_SPEED := 480.0  ## pixels/segundo, teclas de seta/WASD (ui_left/right/up/down)

## So' importa pra' saber se um ARRASTO NA PROPRIA UNIDADE pode virar
## movimento (ver _start_press) — olhar/zoomar/arrastar a camera funciona
## sempre, em qualquer turno (ver _process/_on_cell_raw_input).
func _is_local_player_turn() -> bool:
	if current_unit == null or current_unit.team != TEAM_PLAYER:
		return false
	if network_mode == "local":
		return true
	if not unit_owner_peer.has(current_unit):
		return false
	return _get_owner_peer_id(current_unit) == multiplayer.get_unique_id()

## Teclas de seta/WASD pra' olhar ao redor do mapa "quando quisermos" — nao
## depende de turno (ver nota em _is_local_player_turn). O arrasto do mouse
## (ver _on_cell_raw_input) faz a mesma coisa, so' que pelo clique-e-arraste.
func _process(delta: float) -> void:
	if grid_container == null:
		return
	var pan := Vector2.ZERO
	if Input.is_action_pressed("ui_left"):
		pan.x += 1.0
	if Input.is_action_pressed("ui_right"):
		pan.x -= 1.0
	if Input.is_action_pressed("ui_up"):
		pan.y += 1.0
	if Input.is_action_pressed("ui_down"):
		pan.y -= 1.0
	if pan == Vector2.ZERO:
		return
	_pan_camera(pan.normalized() * CAMERA_PAN_SPEED * delta)

## Desloca grid_container por conta propria (nao recalcula a partir de
## _camera_focus_pos, ao contrario de _apply_camera_offset) — trava cada
## eixo separado na borda do tabuleiro (ja' escalada pelo zoom atual), do
## mesmo jeito que _axis_offset faz pro foco automatico.
func _pan_camera(delta_vec: Vector2) -> void:
	var zoom: float = grid_container.scale.x
	var scaled_w := _iso_grid_width * zoom
	var scaled_h := _iso_grid_height * zoom
	var new_pos := grid_container.position + delta_vec
	if scaled_w > _viewport_size.x:
		new_pos.x = clampf(new_pos.x, _viewport_size.x - scaled_w, 0.0)
	else:
		new_pos.x = grid_container.position.x
	if scaled_h > _viewport_size.y:
		new_pos.y = clampf(new_pos.y, _viewport_size.y - scaled_h, 0.0)
	else:
		new_pos.y = grid_container.position.y
	grid_container.position = new_pos

## Zoom (rodinha do mouse — ver _on_cell_raw_input) mantendo o ponto embaixo
## do cursor fixo na tela, pra' sensacao de "aproximar daqui" em vez de
## sempre zoomar a partir do canto do tabuleiro. anchor e' a posicao do mouse
## em espaco local de grid_viewport (fixo, nao se move com pan/zoom).
func _zoom_camera(delta: float, anchor: Vector2) -> void:
	var old_zoom: float = grid_container.scale.x
	var new_zoom := clampf(old_zoom + delta, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, old_zoom):
		return
	var point_in_grid := (anchor - grid_container.position) / old_zoom
	grid_container.scale = Vector2(new_zoom, new_zoom)
	var new_pos := anchor - point_in_grid * new_zoom
	grid_container.position = Vector2(
		_axis_offset(new_pos.x, _viewport_size.x, _iso_grid_width * new_zoom),
		_axis_offset(new_pos.y, _viewport_size.y, _iso_grid_height * new_zoom),
	)

## --- Clique/arrasto na grade: toque simples (mira/inspecionar — igual
## sempre foi), arrastar a PROPRIA unidade (move — substitui o antigo botao
## "Mover"), ou arrastar em qualquer outro lugar (camera livre). Tudo entra
## por aqui via IsoCellButton.on_raw_input em vez do sinal nativo "pressed",
## porque so' da' pra' saber se um clique virou arrasto DEPOIS que o mouse se
## move — ver iso_cell_button.gd.
func _on_cell_raw_input(event: InputEvent, pos: Vector2i) -> void:
	if grid_viewport == null or grid_container == null:
		return
	## Troca obrigatoria aberta: combate pausado, nada de mover/mirar.
	if _awaiting_forced_swap:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_start_press(pos)
			else:
				_finish_press()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(ZOOM_STEP, grid_viewport.get_local_mouse_position())
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(-ZOOM_STEP, grid_viewport.get_local_mouse_position())
	elif event is InputEventMouseMotion and _press_pos != INVALID_CELL:
		_update_drag()

func _start_press(pos: Vector2i) -> void:
	_press_pos = pos
	_press_viewport_pos = grid_viewport.get_local_mouse_position()
	_drag_mode = ""
	## So' comeca um arrasto de MOVIMENTO se for a NOSSA unidade, no NOSSO
	## turno, sem outra acao pendente (mira de ataque/habilidade ja aberta) e
	## com movimento sobrando — as mesmas checagens que o antigo botao
	## "Mover" fazia antes de entrar no modo de selecionar celula.
	if pending_mode == "" and current_unit != null and _unit_at(pos) == current_unit \
			and _is_local_player_turn() and current_unit.effective_movement() - movement_used_this_turn > 0:
		_drag_mode = "unit"
		_enter_move_mode()

func _update_drag() -> void:
	var current := grid_viewport.get_local_mouse_position()
	if _drag_mode == "":
		## So' vira arrasto de camera se passar de um limiar minimo — senao
		## um clique simples de mira/inspecao tremeria a camera por alguns
		## pixels de folga do mouse.
		if current.distance_to(_press_viewport_pos) > DRAG_THRESHOLD:
			_drag_mode = "camera"
	if _drag_mode == "camera":
		_pan_camera(current - _press_viewport_pos)
		_press_viewport_pos = current

func _finish_press() -> void:
	var origin := _press_pos
	var mode := _drag_mode
	_press_pos = INVALID_CELL
	_drag_mode = ""

	var release_cell := _hit_test_cell(grid_container.get_local_mouse_position())

	if mode == "unit":
		if release_cell != INVALID_CELL and release_cell != origin:
			_on_cell_pressed(release_cell)
		else:
			## Largou em cima da propria unidade sem arrastar de verdade —
			## cancela o modo de mover e mostra a inspecao, igual um toque
			## simples faria em qualquer outra celula.
			pending_mode = ""
			_refresh_grid_ui()
			if release_cell != INVALID_CELL:
				_show_cell_inspection(release_cell)
	elif mode == "":
		## Nao passou do limiar de arrasto: toque simples de verdade (mira de
		## ataque/habilidade, inspecionar, etc — mesmo fluxo de sempre).
		if release_cell != INVALID_CELL:
			_on_cell_pressed(release_cell)
	## mode == "camera": ja' foi aplicado ao vivo durante o arrasto (ver
	## _update_drag), nada a fazer no solta.

## Testa o ponto (em espaco local de grid_container) contra o losango de
## cada celula valida — mesma formula de iso_cell_button.gd:_has_point.
func _hit_test_cell(local_point: Vector2) -> Vector2i:
	var hw := ISO_TILE_W / 2.0
	var hh := ISO_TILE_H / 2.0
	for pos in valid_cells.keys():
		var d := local_point - _iso_cell_center(pos)
		if absf(d.x) / hw + absf(d.y) / hh <= 1.0:
			return pos
	return INVALID_CELL

## Centro (em pixels, dentro de grid_container) da celula pos, ja' incluindo
## o "levantar" visual se ela tiver altura (pedra) — ver ISO_HEIGHT_LIFT.
func _iso_cell_center(pos: Vector2i) -> Vector2:
	var lift := _get_height(pos) * -ISO_HEIGHT_LIFT
	return Vector2(
		(pos.x - pos.y) * (ISO_TILE_W / 2.0) + _grid_origin.x,
		(pos.x + pos.y) * (ISO_TILE_H / 2.0) + _grid_origin.y + lift,
	)

func _diamond_points(hw: float, hh: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, -hh),
		Vector2(hw, 0),
		Vector2(0, hh),
		Vector2(-hw, 0),
	])

const MARKER_SIZE := 11.0

## Forma do icone de cada celula (ver cell_markers/_refresh_grid_ui) — reforca
## a cor com uma silhueta tambem, pra dar pra distinguir sem depender so' de
## cor (util tambem pra daltonismo, ja que jogador/inimigo so' diferiam antes
## por azul vs vermelho).
func _marker_shape_points(shape: String) -> PackedVector2Array:
	var s := MARKER_SIZE
	match shape:
		"square":
			return PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s), Vector2(-s, s)])
		"triangle":
			return PackedVector2Array([Vector2(0, -s * 1.15), Vector2(s, s * 0.75), Vector2(-s, s * 0.75)])
		"circle":
			var points := PackedVector2Array()
			var segments := 14
			for i in segments:
				var angle := (TAU / segments) * i
				points.append(Vector2(cos(angle) * s, sin(angle) * s))
			return points
	return PackedVector2Array()

func _log(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > MAX_LOG_LINES:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)

func _roll_initiative() -> void:
	for u in units:
		u.initiative = CombatRules.initiative(Dice.roll(20), u.get_attribute(CombatAttributes.AttributeType.SENTIDOS))
	turn_order.assign(CombatRules.sort_by_initiative(units, func(unit): return unit.initiative))

	var order_text := "Ordem de turno: "
	var parts: Array[String] = []
	for u in turn_order:
		parts.append("%s(%d)" % [u.creature.creature_name, u.initiative])
	_log(order_text + ", ".join(parts))

## Espalha pedras (elevam +1 de altura, nao bloqueiam) e arvores (bloqueiam a
## celula, altura normal) pela grade, evitando as celulas de spawn das unidades.
func _generate_terrain(excluded_positions: Array) -> void:
	var excluded := {}
	for pos in excluded_positions:
		excluded[pos] = true

	var balance := BalanceConfig.current()
	var obstacle_count := Dice.range_i(balance.min_obstacles, balance.max_obstacles)
	var attempts := 0
	var placed := 0
	while placed < obstacle_count and attempts < obstacle_count * 20:
		attempts += 1
		var pos := Vector2i(Dice.range_i(0, grid_size.x - 1), Dice.range_i(0, grid_size.y - 1))
		if not valid_cells.has(pos) or excluded.has(pos) or terrain_obstacles.has(pos):
			continue

		if Dice.chance(0.5):
			terrain_obstacles[pos] = "pedra"
			terrain_heights[pos] = balance.rock_height
		else:
			terrain_obstacles[pos] = "arvore"
			var hp := Dice.range_i(balance.tree_min_hp, balance.tree_max_hp)
			trees[pos] = {"hp": hp, "max_hp": hp, "fallen": false}

		placed += 1

func _get_height(pos: Vector2i) -> int:
	return terrain_heights.get(pos, 0)

## Uma pedra/plato bloqueia? So arvores (em pe, caida, ou o tronco extra que
## uma arvore caida ocupa) bloqueiam movimento; pedras sao caminhaveis (e' o
## que da a vantagem de altura pra quem sobe nelas). Celulas fora da arena
## (cortadas de canto pela geracao procedural — ver valid_cells) tambem
## contam como bloqueadas, e' o unico lugar que precisou saber disso: IA,
## clique de movimento, empurrao de queda de arvore etc ja passam todos por
## aqui, entao a forma irregular da arena "so funciona" sem tocar em mais nada.
func _is_movement_blocked(pos: Vector2i) -> bool:
	if not valid_cells.has(pos):
		return true
	var obstacle: String = terrain_obstacles.get(pos, "")
	return obstacle == "arvore" or obstacle == "arvore_caida"

## So conta diferenca de altura entre celulas coladas (adjacentes, distancia 1).
## -5 pra quem ataca de baixo pra cima, +5 pra quem ataca de cima pra baixo.
func _get_height_to_hit_modifier(attacker: CombatUnit, target: CombatUnit) -> int:
	return _height_to_hit_modifier_for_positions(attacker.grid_pos, target.grid_pos)

## Mesma regra acima, mas recebendo posicoes diretamente — usado tambem pra
## ataques contra arvores, que nao sao CombatUnit.
func _height_to_hit_modifier_for_positions(attacker_pos: Vector2i, target_pos: Vector2i) -> int:
	return CombatRules.height_to_hit_modifier(_get_height(attacker_pos), _get_height(target_pos), _grid_distance(attacker_pos, target_pos) == 1)

func _has_height_advantage(attacker: CombatUnit, target: CombatUnit) -> bool:
	return _grid_distance(attacker.grid_pos, target.grid_pos) == 1 and _get_height(attacker.grid_pos) > _get_height(target.grid_pos)

## Dano dobrado pra quem ataca de cima pra baixo, estando colado ao alvo.
func _apply_height_bonus(damage: int, attacker: CombatUnit, target: CombatUnit) -> int:
	if damage <= 0:
		return damage
	if _has_height_advantage(attacker, target):
		return damage * 2
	return damage

## Sufixo de log explicando o efeito da altura numa acao (vazio se nao ha diferenca).
func _terrain_note(attacker: CombatUnit, target: CombatUnit, include_damage: bool) -> String:
	var parts: Array[String] = []
	var mod := _get_height_to_hit_modifier(attacker, target)
	if mod != 0:
		parts.append("%+d de acerto por altura" % mod)
	if include_damage and _has_height_advantage(attacker, target):
		parts.append("dano dobrado por altura")
	if parts.is_empty():
		return ""
	return " [%s]" % ", ".join(parts)

func _is_valid_cell(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < grid_size.x and pos.y >= 0 and pos.y < grid_size.y

func _is_standing_tree(pos: Vector2i) -> bool:
	return trees.has(pos) and not trees[pos].fallen

## Barra de vida em texto (usada no tooltip ao passar o mouse sobre a arvore).
func _tree_health_bar_text(hp: int, max_hp: int) -> String:
	var filled: String = "▰".repeat(hp)
	var empty: String = "▱".repeat(max_hp - hp)
	return "Arvore em pe\nVida: %s (%d/%d)\nAtaque basico pode derruba-la." % [filled + empty, hp, max_hp]

## Descreve o que tem numa celula (criatura ou obstaculo) — usado tanto no
## tooltip nativo (hover) quanto em inspect_label (clique). String vazia
## pra celula vazia (nenhum tooltip, inspect mostra "celula vazia").
func _cell_description(pos: Vector2i) -> String:
	var occupant := _unit_at(pos)
	if occupant != null:
		var lines: Array[String] = []
		lines.append("%s (%s)" % [occupant.creature.creature_name, "Jogador" if occupant.team == TEAM_PLAYER else "Inimigo"])
		lines.append("Vida: %d/%d" % [occupant.creature.vida.current_value, occupant.creature.vida.max_value])
		var height := _get_height(pos)
		if height > 0:
			lines.append("Em terreno elevado (altura %d)" % height)
		return "\n".join(lines)

	match terrain_obstacles.get(pos, ""):
		"pedra":
			return "Pedra — terreno elevado (altura %d). Caminhavel; da vantagem a quem atacar de cima." % _get_height(pos)
		"arvore":
			if trees.has(pos) and trees[pos].fallen:
				return "Arvore caida — ainda bloqueia a passagem."
			var hp: int = trees[pos].hp
			var max_hp: int = trees[pos].max_hp
			return _tree_health_bar_text(hp, max_hp)
		"arvore_caida":
			return "Tronco de arvore caida — bloqueia a passagem."
		_:
			return ""

func _direction_name(dir: Vector2i) -> String:
	if dir.y == 0:
		return "leste" if dir.x > 0 else "oeste"
	if dir.x == 0:
		return "sul" if dir.y > 0 else "norte"
	if dir.x > 0:
		return "sudeste" if dir.y > 0 else "nordeste"
	return "sudoeste" if dir.y > 0 else "noroeste"

## Ataque basico direcionado a celula de uma arvore em pe (nao existe pra
## ataques customizados/habilidade, so o ataque basico "derruba" arvore).
## Acerto garantido, sempre — arvore e' um alvo parado, sem chance nenhuma
## de esquivar. Cada uso tira exatamente 1 HP da arvore, independente do
## atributo/dano do atacante.
func _attack_tree(attacker: CombatUnit, tree_pos: Vector2i) -> void:
	if not _is_standing_tree(tree_pos):
		_end_action()
		return

	trees[tree_pos].hp -= 1
	_log("%s acerta a arvore (%d/%d de vida restante)." % [attacker.creature.creature_name, trees[tree_pos].hp, trees[tree_pos].max_hp])

	if trees[tree_pos].hp <= 0:
		_fell_tree(attacker, tree_pos)

	_refresh_grid_ui()
	_end_action()

## A arvore cai no sentido OPOSTO a quem desferiu o golpe fatal e passa a
## ocupar 2 celulas (a original + a celula na direcao da queda — ela tem uns
## 2 metros deitada). Se alguem estiver na celula de pouso, toma dano de
## queda; se essa celula virou bloqueada pelo tronco, o empurrao e'
## obrigatorio (ver _knock_unit_out_of). Se a celula de pouso ja tinha outro
## obstaculo (ou fica fora da grade), o tronco nao se estende ate la e o
## empurrao continua sendo so um "bonus" condicional, como antes.
func _fell_tree(attacker: CombatUnit, tree_pos: Vector2i) -> void:
	trees[tree_pos].hp = 0
	trees[tree_pos].fallen = true

	var fall_dir := Vector2i(
		clampi(tree_pos.x - attacker.grid_pos.x, -1, 1),
		clampi(tree_pos.y - attacker.grid_pos.y, -1, 1),
	)
	_log("A arvore desaba, caindo para o %s!" % _direction_name(fall_dir))

	var landing_pos := tree_pos + fall_dir
	var trunk_blocks_landing := _is_valid_cell(landing_pos) and not terrain_obstacles.has(landing_pos)
	if trunk_blocks_landing:
		terrain_obstacles[landing_pos] = "arvore_caida"
		_log("O tronco se estende e bloqueia a celula vizinha tambem.")

	var victim := _unit_at(landing_pos)
	if victim == null:
		return

	var fall_damage := Dice.roll(BalanceConfig.current().tree_fall_damage_dice)
	_deal_damage(victim, fall_damage)
	_log("%s e' esmagado pela queda da arvore (%d de dano)!" % [victim.creature.creature_name, fall_damage])

	if not victim.is_alive():
		return

	if trunk_blocks_landing:
		_knock_unit_out_of(victim, landing_pos, fall_dir)
	else:
		var knockback_pos := landing_pos + fall_dir
		if _is_valid_cell(knockback_pos) and _unit_at(knockback_pos) == null and not _is_movement_blocked(knockback_pos):
			victim.grid_pos = knockback_pos
			_log("%s e' arremessado para tras pela queda!" % victim.creature.creature_name)

## Empurra obrigatoriamente uma unidade pra fora de from_pos, que acabou de
## virar tronco de arvore caida (bloqueada). Tenta primeiro seguir reto na
## direcao da queda, depois pros lados (perpendicular a queda) e, por ultimo,
## qualquer celula livre ao redor — pra garantir que ela sempre saia dali.
func _knock_unit_out_of(unit: CombatUnit, from_pos: Vector2i, fall_dir: Vector2i) -> void:
	var side_a := Vector2i(-fall_dir.y, fall_dir.x)
	var side_b := Vector2i(fall_dir.y, -fall_dir.x)
	var candidates: Array[Vector2i] = [from_pos + fall_dir, from_pos + side_a, from_pos + side_b]

	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var extra := from_pos + Vector2i(dx, dy)
			if not candidates.has(extra):
				candidates.append(extra)

	for candidate in candidates:
		if _is_valid_cell(candidate) and _unit_at(candidate) == null and not _is_movement_blocked(candidate):
			unit.grid_pos = candidate
			_log("%s e' arremessado para fora do caminho da arvore!" % unit.creature.creature_name)
			return

	_log("%s fica sem espaco pra ser empurrado — preso junto ao tronco!" % unit.creature.creature_name)

func _start_next_turn() -> void:
	## Troca obrigatoria (so' solo — coop nao sincroniza troca): checada ANTES
	## de avancar o indice, entao cobre queda por qualquer fonte (dano, area,
	## veneno, turno inimigo) e, se a queda foi no proprio turno da criatura,
	## a substituta nao age agora — o avanco ja' passa pra' proxima da ordem.
	if _awaiting_forced_swap:
		return
	if _needs_forced_swap():
		_open_forced_swap_bag()
		return
	if _check_victory():
		return

	var wrapped := false
	var attempts := 0
	while attempts <= turn_order.size():
		if turn_index == turn_order.size() - 1:
			wrapped = true
		turn_index = (turn_index + 1) % turn_order.size()
		current_unit = turn_order[turn_index]
		attempts += 1
		if current_unit.is_alive():
			break

	if not current_unit.is_alive():
		return

	if wrapped:
		_start_new_round()

	current_unit.is_defending = false

	var regen_heal := current_unit.tick_regen_start_of_turn()
	if regen_heal > 0:
		current_unit.creature.vida.modify(regen_heal)
		_log("%s regenera %d de vida." % [current_unit.creature.creature_name, regen_heal])

	var poison_dmg := current_unit.tick_start_of_turn()
	if poison_dmg > 0:
		_log("%s sofre %d de dano de veneno." % [current_unit.creature.creature_name, poison_dmg])
		_deal_damage(current_unit, poison_dmg)
	if not current_unit.is_alive():
		if current_unit.creature.is_alive():
			_log("%s escapou da batalha antes do veneno terminar o servico." % current_unit.creature.creature_name)
		else:
			_log("%s sucumbiu ao veneno." % current_unit.creature.creature_name)
		_start_next_turn()
		return

	if current_unit.consume_stun():
		_log("%s esta atordoado e perde o turno." % current_unit.creature.creature_name)
		current_unit.tick_end_of_turn()
		_start_next_turn()
		return

	movement_used_this_turn = 0
	turn_start_pos = current_unit.grid_pos
	pending_mode = ""
	_log("--- Turno de %s ---" % current_unit.creature.creature_name)

	## Camera re-centraliza em quem esta comecando o turno agora (protagonista
	## incluido) — so' nesse momento, nao a cada refresh, pra' nao brigar com
	## o pan manual do jogador durante o proprio turno dele (ver _process).
	_camera_focus_pos = current_unit.grid_pos
	_apply_camera_offset()

	_refresh_grid_ui()

	if network_mode == "local":
		if current_unit.team == TEAM_ENEMY:
			_run_ai_turn()
		else:
			_show_action_menu()
	elif not unit_owner_peer.has(current_unit):
		## Unidade sem dono numa partida em rede (ex: o monstro selvagem numa
		## luta coop) — so' o HOST roda a IA dela; o cliente so' espera o
		## resultado chegar pelo broadcast de estado, como qualquer outra acao.
		if network_mode == "host":
			_run_ai_turn()
		else:
			_show_waiting_message()
	elif _get_owner_peer_id(current_unit) == multiplayer.get_unique_id():
		_show_action_menu()
	else:
		_show_waiting_message()

## So' usado em modo host/client: mostra que e' a vez do OUTRO jogador,
## sem menu interativo local.
func _show_waiting_message() -> void:
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()
	var lbl := Label.new()
	lbl.text = "Aguardando %s..." % current_unit.creature.creature_name
	action_panel.add_child(lbl)

## --- Ponte de rede (MVP): cliente PEDE, host DECIDE, host TRANSMITE ---
## Nunca mandamos Resource (CreatureData/CombatUnit) por RPC — so' tipos
## primitivos (int/String/Array/Dictionary), que a serializacao de RPC do
## Godot suporta sem ambiguidade nenhuma. A partida inteira usa so' 2 RPCs.

func _send_remote_action(action: Dictionary) -> void:
	if remote_peer_id <= 0:
		return
	rpc_request_action.rpc_id(remote_peer_id, action)

## Recebida SO' no host. Reexecuta a intencao do cliente pelas MESMAS funcoes
## que ja existiam pro jogo solo (_use_basic_attack, _use_attack etc) — nao
## reimplementa a logica de combate, so' valida "e' a vez dele mesmo?" antes
## de deixar passar.
@rpc("any_peer", "call_remote", "reliable")
func rpc_request_action(action: Dictionary) -> void:
	if network_mode != "host" or current_unit == null:
		return
	if _get_owner_peer_id(current_unit) != multiplayer.get_remote_sender_id():
		return

	match String(action.get("kind", "")):
		"move":
			var pos := Vector2i(int(action["pos"][0]), int(action["pos"][1]))
			var remaining := current_unit.effective_movement() - movement_used_this_turn
			if remaining <= 0 or _unit_at(pos) != null or _is_movement_blocked(pos):
				return
			var dist := _grid_distance(current_unit.grid_pos, pos)
			if dist > remaining:
				return
			current_unit.grid_pos = pos
			movement_used_this_turn += dist
			_log("%s se move." % current_unit.creature.creature_name)
			_refresh_grid_ui()

		"undo_move":
			if movement_used_this_turn <= 0:
				return
			current_unit.grid_pos = turn_start_pos
			movement_used_this_turn = 0
			_log("%s desfaz a movimentacao e volta pra posicao inicial do turno." % current_unit.creature.creature_name)
			_refresh_grid_ui()

		"area_attack":
			var idx: int = action.get("attack_index", -1)
			if idx >= 0 and idx < current_unit.creature.attacks.size():
				var attack := current_unit.creature.attacks[idx]
				if attack.is_area_effect:
					_use_area_attack(attack)

		"basic_attack":
			var target := _unit_at(Vector2i(int(action["pos"][0]), int(action["pos"][1])))
			if target != null and target.is_alive() and _grid_distance(current_unit.grid_pos, target.grid_pos) <= 1:
				_use_basic_attack(target)

		"attack":
			var target := _unit_at(Vector2i(int(action["pos"][0]), int(action["pos"][1])))
			var idx: int = action.get("attack_index", -1)
			if target != null and target.is_alive() and idx >= 0 and idx < current_unit.creature.attacks.size():
				var attack := current_unit.creature.attacks[idx]
				if _grid_distance(current_unit.grid_pos, target.grid_pos) <= attack.range_squares:
					_use_attack(attack, target)

		"ability":
			var ability := current_unit.creature.special_ability
			var target := _unit_at(Vector2i(int(action["pos"][0]), int(action["pos"][1])))
			if ability != null and target != null and _grid_distance(current_unit.grid_pos, target.grid_pos) <= ability.range_squares:
				_use_special_ability(ability, target)

		"defend":
			current_unit.is_defending = true
			_log("%s entra em posicao de defesa (usara Resistencia contra ataques ate agir de novo)." % current_unit.creature.creature_name)
			_end_action()

		"flee":
			_try_flee()

		"pass":
			_end_action()

## Estado enxuto (so' o que muda de verdade: posicao/HP/vivo/log/de quem e' a
## vez). O MVP nao sincroniza terreno (nao existe em multiplayer) nem os
## efeitos ativos detalhados de cada unidade (Guardas/Controles/Defesas) —
## eles continuam funcionando no calculo de dano do HOST normalmente, so' o
## RESULTADO (HP final) chega no cliente, nao o "porque". Ver resumo.
func _serialize_state() -> Dictionary:
	var unit_states := []
	for u in units:
		unit_states.append({
			"pos": [u.grid_pos.x, u.grid_pos.y],
			"hp": u.creature.vida.current_value,
			"max_hp": u.creature.vida.max_value,
			"alive": u.is_alive(),
			"name": u.creature.creature_name,
		})

	var any_player_alive := false
	var any_enemy_alive := false
	for u in units:
		if u.is_alive():
			if u.team == TEAM_PLAYER:
				any_player_alive = true
			else:
				any_enemy_alive = true
	var game_over := units.size() >= 2 and (not any_player_alive or not any_enemy_alive)
	var winner_peer_id := -1
	if game_over:
		for u in units:
			if u.is_alive():
				winner_peer_id = _get_owner_peer_id(u)

	return {
		"units": unit_states,
		"current_unit_index": units.find(current_unit) if current_unit != null else -1,
		"movement_used": movement_used_this_turn,
		"log": log_lines.duplicate(),
		"game_over": game_over,
		"winner_peer_id": winner_peer_id,
	}

func _broadcast_state_to_client() -> void:
	if remote_peer_id <= 0:
		return
	rpc_apply_state.rpc_id(remote_peer_id, _serialize_state())

## Recebida SO' no cliente. So' aplica os valores recebidos nas unidades
## locais (mesma ordem/indice que o host, ja que ambos chamaram start_combat
## com os mesmos times) e redesenha — nunca recalcula nada por conta propria.
@rpc("authority", "call_remote", "reliable")
func rpc_apply_state(state: Dictionary) -> void:
	if network_mode != "client":
		return

	var unit_states: Array = state.get("units", [])
	for i in mini(unit_states.size(), units.size()):
		var s: Dictionary = unit_states[i]
		var u := units[i]
		u.grid_pos = Vector2i(int(s["pos"][0]), int(s["pos"][1]))
		u.creature.vida.max_value = int(s["max_hp"])
		u.creature.vida.current_value = int(s["hp"])
		u.has_fled = not bool(s["alive"]) and u.creature.is_alive()
		if s.has("name"):
			u.creature.creature_name = str(s["name"])

	var idx: int = state.get("current_unit_index", -1)
	current_unit = units[idx] if idx >= 0 and idx < units.size() else null
	movement_used_this_turn = int(state.get("movement_used", 0))

	var log_array: Array = state.get("log", [])
	log_lines.clear()
	for line in log_array:
		log_lines.append(str(line))
	if log_label != null:
		log_label.text = "\n".join(log_lines)

	_refresh_grid_ui()

	if state.get("game_over", false):
		var winner_peer_id: int = state.get("winner_peer_id", -1)
		for child in action_panel.get_children():
			child.queue_free()
		var won: bool = winner_peer_id == multiplayer.get_unique_id()
		outcome = Outcome.VITORIA if won else Outcome.DERROTA
		finished.emit(won)
		return

	if current_unit == null:
		return
	if _get_owner_peer_id(current_unit) == multiplayer.get_unique_id():
		_show_action_menu()
	else:
		_show_waiting_message()

func _start_new_round() -> void:
	round_number += 1
	for u in units:
		u.dodges_remaining = u.effective_max_dodges()
	_log("--- Rodada %d ---" % round_number)

func _check_victory() -> bool:
	var player_alive := false
	var enemy_alive := false
	for u in units:
		if u.is_alive():
			if u.team == TEAM_PLAYER:
				player_alive = true
			else:
				enemy_alive = true

	## Vitoria e' checada ANTES da derrota: se a mesma acao derruba os dois
	## lados (ex: dano refletido num ataque em area), o inimigo foi vencido —
	## e _needs_forced_swap ja' pulou a troca contando com isso. Na ordem
	## inversa o jogador desmaiava com banco vivo e o monstro ficava no mapa.
	if not enemy_alive:
		## Inimigo fugindo (Portal do Fim do selvagem) tambem cai aqui: conta
		## como vitoria com XP, como sempre foi.
		outcome = Outcome.VITORIA
		_log("Vitoria!")
		_apply_victory_xp()
		for child in action_panel.get_children():
			child.queue_free()
		if network_mode == "host":
			_broadcast_state_to_client()
		finished.emit(true)
		return true

	if not player_alive:
		## Unidade do jogador "nao viva" com has_fled = saiu da luta (Fugir ou
		## Portal do Fim sem banco vivo) -> FUGA; senao caiu -> DERROTA.
		var fled := false
		for u in units:
			if u.team == TEAM_PLAYER and u.has_fled:
				fled = true
		outcome = Outcome.FUGA if fled else Outcome.DERROTA
		_log("Voce saiu da luta." if fled else "Voce perdeu a luta...")
		for child in action_panel.get_children():
			child.queue_free()
		if network_mode == "host":
			_broadcast_state_to_client()
		finished.emit(false)
		return true

	return false

## Um inimigo de nivel N vale BalanceConfig.xp_percent_of_enemy_level (10%) do XP que o nivel N exige (ex: nivel 1 =
## 10% de 100 = 10 XP), somado entre todos os inimigos da luta. Em modo local,
## esse total e' DIVIDIDO entre toda criatura NOSSA que participou em algum
## momento (a que comecou + qualquer uma trocada pra' dentro pela bolsa — ver
## _player_creatures_used/_swap_active_creature): 1 = xp cheio, 2 = metade,
## 3 = um terco. Fora do modo local (coop em rede), cada unidade sobrevivente
## ganha o total cheio, como sempre foi (nao ha' troca de criatura nesse modo).
func _apply_victory_xp() -> void:
	var total_xp := 0
	for u in units:
		if u.team == TEAM_ENEMY:
			total_xp += int(round(CreatureData.xp_required_for_level(u.creature.level) * BalanceConfig.current().xp_percent_of_enemy_level))

	if total_xp <= 0:
		return

	if network_mode == "local":
		var participants := _player_creatures_used.keys()
		var share := int(total_xp / maxi(participants.size(), 1))
		if share <= 0:
			return
		for creature: CreatureData in participants:
			_award_xp(creature, share)
	else:
		for u in units:
			if u.team == TEAM_PLAYER and u.is_alive():
				_award_xp(u.creature, total_xp)

func _award_xp(creature: CreatureData, amount: int) -> void:
	var levels_gained := creature.add_xp(amount)
	if levels_gained > 0:
		var msg := "%s ganha %d XP e sobe para o nivel %d!" % [creature.creature_name, amount, creature.level]
		if creature.pending_attribute_points > 0:
			msg += " Tem ponto(s) de atributo pra distribuir!"
		_log(msg)
		for stage_label in creature.last_evolutions:
			_log("%s evolui para %s (%s)!" % [creature.creature_name, creature.species, stage_label])
	else:
		_log("%s ganha %d XP." % [creature.creature_name, amount])

## Mistura a cor "de base" de uma celula com a cor do destaque atual (se
## houver) — assim uma pedra/arvore/unidade dentro do alcance continua
## reconhecivel, so' fica tingida, em vez de perder a informacao por baixo.
func _apply_highlight_tint(base: Color, highlight: int) -> Color:
	match highlight:
		CellHighlight.MOVE_RANGE:
			return base.lerp(Color(0.25, 0.55, 1.0), 0.55)
		CellHighlight.ATTACK_RANGE:
			return base.lerp(Color(1.0, 0.3, 0.25), 0.5)
		CellHighlight.ATTACK_TARGET:
			return base.lerp(Color(0.9, 0.05, 0.05), 0.8)
		_:
			return base

## Recalcula quais celulas devem ficar destacadas AGORA, a partir do
## pending_mode atual — espelha exatamente a validacao que _on_cell_pressed
## ja faz pra cada modo, so' que pra TODAS as celulas em vez de uma so' (pra
## mostrar o alcance antes do jogador clicar, nao so' validar depois).
## So' unidades do proprio jogador local (ou dono, em partida em rede) geram
## destaque — a vez do inimigo/outro peer nao mostra nada.
func _compute_highlighted_cells() -> void:
	cell_highlights.clear()
	if current_unit == null:
		return
	if network_mode == "local":
		if current_unit.team != TEAM_PLAYER:
			return
	elif _get_owner_peer_id(current_unit) != multiplayer.get_unique_id():
		return

	match pending_mode:
		"move":
			var remaining := current_unit.effective_movement() - movement_used_this_turn
			for pos in cell_buttons.keys():
				if pos == current_unit.grid_pos:
					continue
				if remaining <= 0 or _unit_at(pos) != null or _is_movement_blocked(pos):
					continue
				if _grid_distance(current_unit.grid_pos, pos) <= remaining:
					cell_highlights[pos] = CellHighlight.MOVE_RANGE

		"target_attack":
			var max_range := pending_attack.range_squares if pending_attack != null else 1
			for pos in cell_buttons.keys():
				if pos == current_unit.grid_pos:
					continue
				var within_range := _grid_distance(current_unit.grid_pos, pos) <= max_range
				var target := _unit_at(pos)
				if target != null and target.is_alive() and within_range:
					cell_highlights[pos] = CellHighlight.ATTACK_TARGET
				elif network_mode == "local" and pending_attack == null and _is_standing_tree(pos) and _grid_distance(current_unit.grid_pos, pos) <= 1:
					cell_highlights[pos] = CellHighlight.ATTACK_TARGET
				elif within_range:
					cell_highlights[pos] = CellHighlight.ATTACK_RANGE

		"target_ability":
			if pending_ability == null:
				return
			for pos in cell_buttons.keys():
				if pos == current_unit.grid_pos:
					continue
				if _grid_distance(current_unit.grid_pos, pos) > pending_ability.range_squares:
					continue
				if _unit_at(pos) != null:
					cell_highlights[pos] = CellHighlight.ATTACK_TARGET
				else:
					cell_highlights[pos] = CellHighlight.ATTACK_RANGE

		"area_preview":
			## Pre-visualizacao de ataque de area (ver _enter_area_preview):
			## destaca TODO o raio ao redor de quem ataca (incluindo a propria
			## celula, pra ler como um circulo inteiro) — quem realmente seria
			## atingido (inimigo vivo) fica com o destaque de alvo, o resto do
			## raio fica so' com o destaque neutro de alcance.
			if pending_attack == null:
				return
			for pos in cell_buttons.keys():
				if _grid_distance(current_unit.grid_pos, pos) > pending_attack.range_squares:
					continue
				var target := _unit_at(pos)
				if target != null and target.is_alive() and target.team != current_unit.team:
					cell_highlights[pos] = CellHighlight.ATTACK_TARGET
				else:
					cell_highlights[pos] = CellHighlight.ATTACK_RANGE

		_:
			pass

func _refresh_grid_ui() -> void:
	_compute_highlighted_cells()

	for pos in cell_buttons.keys():
		var button: Button = cell_buttons[pos]
		var polygon: Polygon2D = cell_polygons[pos]
		var marker: Polygon2D = cell_markers[pos]
		var occupant := _unit_at(pos)
		var highlight: int = cell_highlights.get(pos, CellHighlight.NONE)

		var center := _iso_cell_center(pos)
		polygon.position = center
		marker.position = center
		button.position = center - Vector2(ISO_TILE_W / 2.0, ISO_TILE_H / 2.0)

		## So a cor do losango indica o que tem na celula — nome/vida/descricao
		## completos ficam no tooltip (hover) e em inspect_label (clique via
		## _on_cell_pressed), nunca escritos direto na celula.
		button.tooltip_text = _cell_description(pos)

		## Icone da celula (por cima do losango): quadrado azul/vermelho pra
		## unidade do jogador/inimiga, triangulo verde pra arvore em pe,
		## circulo marrom pra pedra — reforca a cor com uma forma tambem (ver
		## _marker_shape_points). Fica escondido em celulas vazias, arvore
		## caida ou tronco extra.
		marker.visible = true
		if occupant != null:
			var base_color := Color(0.45, 0.7, 1.0) if occupant.team == TEAM_PLAYER else Color(1.0, 0.45, 0.45)
			polygon.color = _apply_highlight_tint(base_color, highlight)
			marker.polygon = _marker_shape_points("square")
			marker.color = Color(0.15, 0.4, 0.95) if occupant.team == TEAM_PLAYER else Color(0.85, 0.15, 0.15)
		else:
			match terrain_obstacles.get(pos, ""):
				## Pedra fica com uma cor bem distinta (marrom-acinzentado) de
				## proposito — o chao agora e' preto e branco (ver "_" abaixo),
				## entao um cinza puro quase sumia no meio do xadrez. Pedra e'
				## a unica altura a mais (+1) fora do grid, precisa saltar aos
				## olhos.
				"pedra":
					polygon.color = _apply_highlight_tint(Color(0.55, 0.46, 0.38), highlight)
					marker.polygon = _marker_shape_points("circle")
					marker.color = Color(0.40, 0.28, 0.16)
				"arvore":
					if trees.has(pos) and trees[pos].fallen:
						polygon.color = _apply_highlight_tint(Color(0.5, 0.38, 0.22), highlight)
						marker.visible = false
					else:
						polygon.color = _apply_highlight_tint(Color(0.3, 0.55, 0.3), highlight)
						marker.polygon = _marker_shape_points("triangle")
						marker.color = Color(0.18, 0.7, 0.28)
				"arvore_caida":
					polygon.color = _apply_highlight_tint(Color(0.5, 0.38, 0.22), highlight)
					marker.visible = false
				_:
					## Cinza neutro (nem preto puro nem branco puro) — preto
					## demais some no fundo escuro da arena, branco demais
					## chama mais atencao que o azul/vermelho das unidades.
					## Sem saturacao de proposito, pra nao competir com eles.
					var is_even: bool = (pos.x + pos.y) % 2 == 0
					var neutral := Color(0.48, 0.48, 0.52) if is_even else Color(0.28, 0.28, 0.31)
					polygon.color = _apply_highlight_tint(neutral, highlight)
					marker.visible = false

		## Visao/tocha: escurece em faixas quanto mais longe de toda unidade
		## viva do jogador (ver VISION_* e _vision_darkness_factor). So'
		## visual — nao esconde nada da logica do jogo.
		var vision_factor := _vision_darkness_factor(pos)
		if vision_factor < 1.0:
			polygon.color = polygon.color.darkened(1.0 - vision_factor)
			if marker.visible:
				marker.color = marker.color.darkened(1.0 - vision_factor)

	if current_unit != null:
		turn_label.text = "Turno de %s (%s)" % [
			current_unit.creature.creature_name,
			"Jogador" if current_unit.team == TEAM_PLAYER else "Inimigo",
		]
		if current_unit.team == TEAM_PLAYER:
			_hud_tracked_unit = current_unit

	_refresh_hp_bar()

	## Todo refresh de grade reflete uma mudanca de estado real — e' o ponto
	## unico onde o host avisa o cliente do que aconteceu (ver _serialize_state).
	if network_mode == "host":
		_broadcast_state_to_client()

## Barra de vida (com numero exato ao lado — a barra sozinha so' daria a
## fracao) de _hud_tracked_unit, logo abaixo do turno. So' fica escondida se
## nenhuma unidade nossa teve turno ainda (nunca deveria acontecer depois do
## primeiro _refresh_grid_ui, mas e' defensivo pro instante entre
## start_combat() e o primeiro turno).
func _refresh_hp_bar() -> void:
	if hp_bar == null:
		return
	if _hud_tracked_unit == null:
		hp_bar.visible = false
		hp_bar_label.visible = false
		return
	var vida := _hud_tracked_unit.creature.vida
	hp_bar.visible = true
	hp_bar_label.visible = true
	hp_bar.max_value = maxi(vida.max_value, 1)
	hp_bar.value = vida.current_value
	hp_bar_label.text = "%s — Vida: %d/%d" % [_hud_tracked_unit.creature.creature_name, vida.current_value, vida.max_value]

## Menor fator de escurecimento (1.0 = visao limpa) entre todas as unidades
## vivas do time do jogador — quanto mais perto de QUALQUER uma delas, melhor
## a visao daquela celula (ver VISION_DIM_BAND/VISION_DARK_BAND e
## CombatUnit.vision_range).
func _vision_darkness_factor(pos: Vector2i) -> float:
	var best := VISION_FACTOR_HIDDEN
	for u in units:
		if u.team != TEAM_PLAYER or not u.is_alive():
			continue
		var dist := _grid_distance(u.grid_pos, pos)
		var factor := 1.0
		if dist > u.vision_range + VISION_DIM_BAND + VISION_DARK_BAND:
			factor = VISION_FACTOR_HIDDEN
		elif dist > u.vision_range + VISION_DIM_BAND:
			factor = VISION_FACTOR_DARK
		elif dist > u.vision_range:
			factor = VISION_FACTOR_DIM
		best = maxf(best, factor)
	return best

## Usa um item de cura na criatura do jogador que esta com o turno ativo.
## Nao consome o turno — o jogador continua podendo mover/agir normalmente
## (ou usar outra acao de jogador, se ainda tiver saldo). Chamado pelo dialog
## da bolsa (ver _open_combat_bag/_on_combat_bag_item_selected).
func _use_item_stack(stack: ItemStackData) -> void:
	var healing_item := stack.item as HealingItemData
	if healing_item == null or current_unit == null:
		return

	var magnitude := healing_item.effect.magnitude
	if healing_item.effect.uses_dice:
		magnitude = Dice.roll(healing_item.effect.magnitude)

	_apply_effect(current_unit.creature.creature_name, healing_item.item_name, healing_item.effect.effect_type, magnitude, current_unit)

	stack.quantity -= 1
	if stack.quantity <= 0:
		GameState.player.inventory.healing_items.erase(stack)

	player_bonus_actions_remaining -= 1
	_show_main_action_menu()

## Painel do topo-esquerda, logo abaixo de turn_label: agora so' mostra
## "Desfazer Movimentacao" (e so' quando ha' algo pra desfazer). Mover virou
## clicar-e-arrastar a propria unidade na grade (ver _on_cell_raw_input/
## _start_press) — sem botao dedicado. "Passar Turno" foi removido; Defesa
## (no menu de baixo — ver _show_main_action_menu) cobre o "nao quero agir".
func _show_action_menu() -> void:
	pending_mode = ""
	for child in action_panel.get_children():
		child.queue_free()

	if movement_used_this_turn > 0:
		var undo_move_btn := Button.new()
		undo_move_btn.text = "Desfazer Movimentacao"
		undo_move_btn.pressed.connect(_undo_movement)
		action_panel.add_child(undo_move_btn)

	_show_main_action_menu()

## Estado "de repouso" do menu principal (barra do rodape do HUD):
## Ataque abre um submenu (Basico/Tecnica/Magica[/Especial] — ver
## _show_attack_type_menu); Defesa/Fugir agem direto, iguais a antes; Bolsa
## abre o mesmo dialog da bolsa do overworld (ver _open_combat_bag).
func _show_main_action_menu() -> void:
	if main_action_menu == null:
		return
	for child in main_action_menu.get_children():
		child.queue_free()
	if current_unit == null or current_unit.team != TEAM_PLAYER or _awaiting_forced_swap:
		return

	var attack_btn := Button.new()
	attack_btn.text = "Ataque"
	attack_btn.pressed.connect(_show_attack_type_menu)
	main_action_menu.add_child(attack_btn)

	var defend_btn := Button.new()
	defend_btn.text = "Defesa"
	defend_btn.pressed.connect(_use_defend)
	main_action_menu.add_child(defend_btn)

	var bag_btn := Button.new()
	bag_btn.text = "Bolsa (%d/%d)" % [player_bonus_actions_remaining, BalanceConfig.current().bonus_actions_per_combat]
	## Acoes de jogador (usar item) nao sao sincronizadas em multiplayer — ver
	## limite em BalanceConfig.bonus_actions_per_combat.
	bag_btn.disabled = network_mode != "local" or player_bonus_actions_remaining <= 0
	bag_btn.pressed.connect(_open_combat_bag)
	main_action_menu.add_child(bag_btn)

	var flee_btn := Button.new()
	flee_btn.text = "Fugir"
	flee_btn.pressed.connect(_try_flee)
	main_action_menu.add_child(flee_btn)

## Submenu do botao "Ataque": Basico, Tecnica (AttackData.AttackKind.TECNICA),
## Magica (AttackKind.MAGIA) e a Habilidade Especial, se a criatura tiver uma.
func _show_attack_type_menu() -> void:
	for child in main_action_menu.get_children():
		child.queue_free()

	## Mudez/Inutilizacao: silenciado nao consegue usar tecnicas/magias com
	## custo nem a habilidade especial — so ataque basico, defender e fugir.
	var silenced := current_unit.active_negative_effect != null and SILENCE_NEGATIVE_KINDS.has(current_unit.active_negative_effect["kind"])

	var basic_btn := Button.new()
	basic_btn.text = "Ataque Basico"
	basic_btn.pressed.connect(_enter_target_mode.bind(null))
	main_action_menu.add_child(basic_btn)

	var tech_btn := Button.new()
	tech_btn.text = "Tecnica"
	tech_btn.disabled = silenced
	tech_btn.pressed.connect(_show_attack_slot_menu.bind(AttackData.AttackKind.TECNICA))
	main_action_menu.add_child(tech_btn)

	var magic_btn := Button.new()
	magic_btn.text = "Magica"
	magic_btn.disabled = silenced
	magic_btn.pressed.connect(_show_attack_slot_menu.bind(AttackData.AttackKind.MAGIA))
	main_action_menu.add_child(magic_btn)

	if current_unit.creature.special_ability != null:
		var ability := current_unit.creature.special_ability
		var ab_btn := Button.new()
		ab_btn.text = "%s [Especial]" % ability.ability_name
		ab_btn.disabled = silenced
		ab_btn.pressed.connect(_enter_ability_target_mode)
		main_action_menu.add_child(ab_btn)

	var back_btn := Button.new()
	back_btn.text = "Voltar"
	back_btn.pressed.connect(_show_main_action_menu)
	main_action_menu.add_child(back_btn)

## 4 slots fixos (ver ATTACK_SLOT_COUNT) com os ataques de creature.attacks
## que casam com "kind" — slots sem ataque correspondente ficam vazios/
## desabilitados. Passar o mouse mostra gasto/dano/descricao (ver
## _attack_tooltip); clicar entra no mesmo fluxo de sempre (mira ou
## confirmacao de area).
func _show_attack_slot_menu(kind: AttackData.AttackKind) -> void:
	for child in main_action_menu.get_children():
		child.queue_free()

	var silenced := current_unit.active_negative_effect != null and SILENCE_NEGATIVE_KINDS.has(current_unit.active_negative_effect["kind"])
	var matching: Array[AttackData] = []
	for attack in current_unit.creature.attacks:
		if attack.kind == kind:
			matching.append(attack)

	for i in ATTACK_SLOT_COUNT:
		var slot_btn := Button.new()
		if i < matching.size():
			var attack := matching[i]
			slot_btn.text = "%s (%s %d)" % [attack.attack_name, _cost_type_name(attack.cost_type), attack.cost_amount]
			slot_btn.tooltip_text = _attack_tooltip(attack)
			slot_btn.disabled = silenced or not _has_enough_resource(current_unit, attack.cost_type, attack.cost_amount)
			if attack.is_area_effect:
				## Ataque de area nao precisa de celula-alvo, mas ainda pede
				## confirmacao — ver _enter_area_preview.
				slot_btn.pressed.connect(_enter_area_preview.bind(attack))
			else:
				slot_btn.pressed.connect(_enter_target_mode.bind(attack))
		else:
			slot_btn.text = "(vazio)"
			slot_btn.disabled = true
		main_action_menu.add_child(slot_btn)

	var back_btn := Button.new()
	back_btn.text = "Voltar"
	back_btn.pressed.connect(_show_attack_type_menu)
	main_action_menu.add_child(back_btn)

## Tooltip (hover) de um slot de Tecnica/Magica: gasto, dano base +
## modificador = total (media, ja' que o dado e' aleatorio na hora de usar),
## alcance, tipo de dano (se tiver) e a descricao do ataque.
func _attack_tooltip(attack: AttackData) -> String:
	var mod := current_unit.get_attribute(attack.attribute_used)
	var dice_avg := (attack.damage_dice + 1) / 2.0
	var total_avg := dice_avg + float(mod)
	var attr_name: String = CombatAttributes.AttributeType.keys()[attack.attribute_used].capitalize()

	var lines: Array[String] = []
	lines.append("Custo: %d %s" % [attack.cost_amount, _cost_type_name(attack.cost_type)])
	lines.append("Dano: 1d%d (media %.1f) + %d (%s) = media %.1f" % [attack.damage_dice, dice_avg, mod, attr_name, total_avg])
	lines.append("Alcance: %d quadrado(s)" % attack.range_squares)
	if attack.has_damage_type:
		lines.append("Tipo: %s" % attack.damage_category_reference)
	if attack.has_bonus_effect:
		lines.append("Efeito extra: %s" % EffectCatalog.describe(attack.bonus_effect))
	if attack.description != "":
		lines.append("")
		lines.append(attack.description)
	return "\n".join(lines)

## Abre a MESMA bolsa do overworld (bag_ui.gd) como dialog dentro do combate —
## em combat_mode, clicar num item de cura pede pra' usa-lo, e uma criatura do
## banco pode ser trocada pra dentro (ver bag_ui.gd: item_use_requested/
## creature_swap_requested/combat_mode) em vez de so' mostrar detalhes.
## Continua sendo uma "acao de jogador" (bonus, nao consome o turno — ver
## player_bonus_actions_remaining).
##
## NOTA (bug corrigido): antes conectava bag.visibility_changed, mas
## CanvasLayer nao tem esse sinal (so' CanvasItem/Control tem) — a conexao
## dava erro e abortava a funcao ANTES de bag.open() rodar, entao o botao
## "Bolsa" nao abria nada. bag_ui.gd:close() agora se libera sozinha quando
## combat_mode esta ligado, entao nao precisa mais desse sinal.
func _open_combat_bag() -> void:
	if network_mode != "local" or player_bonus_actions_remaining <= 0:
		return
	var bag: CanvasLayer = bag_ui_scene.instantiate()
	bag.combat_mode = true
	bag.active_combat_creature = current_unit.creature if current_unit != null else null
	## Pra bolsa mostrar movimento/esquivas/reserva EFETIVOS da criatura ativa
	## (bonus de guardas/negativo vivem no CombatUnit, nao no CreatureData).
	bag.active_combat_unit = current_unit
	bag.bench_creatures = player_bench
	## CanvasLayer empilha por VALOR GLOBAL, nao por hierarquia pai/filho — o
	## proprio combate esta' no layer 20 (ver combat.tscn) e bag_ui.tscn vem
	## com layer 10 (pensado pro overworld, layer 1). Sem isso a bolsa abria
	## de verdade, so' que renderizada ATRAS do combate inteiro — por isso
	## "nada acontecia" ao clicar, sem erro nenhum.
	bag.layer = 25
	add_child(bag)
	bag.item_use_requested.connect(_on_combat_bag_item_selected.bind(bag))
	bag.creature_swap_requested.connect(_on_combat_swap_requested.bind(bag))
	bag.open()

func _on_combat_bag_item_selected(stack: ItemStackData, bag: CanvasLayer) -> void:
	bag.close()
	_use_item_stack(stack)

func _on_combat_swap_requested(creature: CreatureData, bag: CanvasLayer) -> void:
	bag.close()
	_swap_active_creature(creature)

## Troca a criatura ativa do jogador por uma do banco (ver player_bench) — o
## banco recebe a que estava lutando, e a estado de batalha (defesa/guardas/
## atordoamento/etc) e' resetado, ja que e' uma criatura "fresca" entrando.
## Custa uma acao de jogador (mesmo recurso que usar item — ver
## player_bonus_actions_remaining), nao consome o turno inteiro.
func _swap_active_creature(new_creature: CreatureData) -> void:
	if network_mode != "local" or player_bonus_actions_remaining <= 0:
		return
	var player_unit := _replace_player_creature(new_creature)
	if player_unit == null:
		return
	player_bonus_actions_remaining -= 1

	_log("Voce troca para %s!" % new_creature.creature_name)
	if current_unit == player_unit:
		_show_action_menu()
	_refresh_grid_ui()

func _get_player_unit() -> CombatUnit:
	for u in units:
		if u.team == TEAM_PLAYER:
			return u
	return null

## Nucleo comum da troca voluntaria (_swap_active_creature) e da obrigatoria
## (_on_forced_swap_chosen): so' a contabilidade do banco + reset do estado de
## batalha. Mesma unidade = mesma celula e mesma posicao na iniciativa.
## Rejeita criatura fora do banco ou sem vida (retorna null).
func _replace_player_creature(new_creature: CreatureData) -> CombatUnit:
	if not player_bench.has(new_creature) or not new_creature.is_alive():
		return null
	var player_unit := _get_player_unit()
	if player_unit == null:
		return null

	player_bench.erase(new_creature)
	player_bench.append(player_unit.creature)

	player_unit.creature = new_creature
	player_unit.reset_battle_state()

	_player_creatures_used[new_creature] = true
	return player_unit

func _needs_forced_swap() -> bool:
	if network_mode != "local" or _player_chose_flee:
		return false
	var player_unit := _get_player_unit()
	if player_unit == null or player_unit.is_alive():
		return false
	## Inimigos todos fora (ex: dano refletido derrubou os dois lados) -> a
	## luta ja' acabou em vitoria; nao faz sentido pedir substituta.
	var enemy_alive := false
	for u in units:
		if u.team == TEAM_ENEMY and u.is_alive():
			enemy_alive = true
	if not enemy_alive:
		return false
	return _first_living_creature(player_bench) != null

## Abre a bolsa em modo troca obrigatoria e "pausa" o combate: nao ha' await,
## entao pausar = nao avancar o turno ate _on_forced_swap_chosen chamar
## _start_next_turn de novo. O menu de acao some pra' nao agir com a caida.
func _open_forced_swap_bag() -> void:
	_awaiting_forced_swap = true
	pending_mode = ""
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()
	var player_unit := _get_player_unit()
	_log("%s nao pode continuar. Escolha a proxima criatura." % player_unit.creature.creature_name)
	_refresh_grid_ui()

	var bag: CanvasLayer = bag_ui_scene.instantiate()
	bag.combat_mode = true
	bag.forced_swap = true
	bag.active_combat_creature = player_unit.creature
	bag.active_combat_unit = player_unit
	bag.bench_creatures = player_bench
	## Mesmo layer da bolsa de combate normal (acima do combate, layer 20).
	bag.layer = 25
	add_child(bag)
	bag.creature_swap_requested.connect(_on_forced_swap_chosen.bind(bag))
	bag.open()

## Troca obrigatoria NAO gasta acao bonus (a queda nao foi escolha do jogador).
## Escolha invalida (caida/fora do banco) mantem a bolsa aberta.
func _on_forced_swap_chosen(creature: CreatureData, bag: CanvasLayer) -> void:
	if not _awaiting_forced_swap:
		return
	if _replace_player_creature(creature) == null:
		return
	bag.close()
	_awaiting_forced_swap = false
	_log("%s entra em campo!" % creature.creature_name)
	_refresh_grid_ui()
	_start_next_turn()

func _enter_move_mode() -> void:
	pending_mode = "move"
	var remaining := current_unit.effective_movement() - movement_used_this_turn
	_log("Selecione uma celula (ate %d quadrados restantes)." % remaining)
	_refresh_grid_ui()

## Volta current_unit pra posicao de INICIO do turno e devolve toda a
## movimentacao gasta ate agora — pode mover de novo normalmente depois.
func _undo_movement() -> void:
	if movement_used_this_turn <= 0:
		return
	if network_mode == "client":
		_send_remote_action({"kind": "undo_move"})
		return
	current_unit.grid_pos = turn_start_pos
	movement_used_this_turn = 0
	_log("%s desfaz a movimentacao e volta pra posicao inicial do turno." % current_unit.creature.creature_name)
	_refresh_grid_ui()
	_show_action_menu()

func _enter_target_mode(attack: AttackData) -> void:
	pending_mode = "target_attack"
	pending_attack = attack
	_log("Selecione um alvo.")
	_refresh_grid_ui()

func _enter_ability_target_mode() -> void:
	pending_mode = "target_ability"
	pending_ability = current_unit.creature.special_ability
	_log("Selecione um alvo para %s." % pending_ability.ability_name)
	_refresh_grid_ui()

## Fora de uma acao pendente (mover/atacar/habilidade), clicar numa celula
## so' inspeciona — nao depende de turno/dono, ja' que e' so' leitura (o
## clique nao fazia nada nesse caso antes; agora "fixa" a descricao da
## celula em inspect_label, ja' que o tooltip nativo some ao tirar o mouse).
func _on_cell_pressed(pos: Vector2i) -> void:
	if _awaiting_forced_swap:
		return
	if pending_mode == "":
		_show_cell_inspection(pos)
		return

	if current_unit == null:
		return
	if network_mode == "local":
		if current_unit.team != TEAM_PLAYER:
			return
	elif _get_owner_peer_id(current_unit) != multiplayer.get_unique_id():
		return

	match pending_mode:
		"move":
			var remaining := current_unit.effective_movement() - movement_used_this_turn
			if remaining <= 0 or _unit_at(pos) != null or _is_movement_blocked(pos):
				return
			var dist := _grid_distance(current_unit.grid_pos, pos)
			if dist > remaining:
				_log("Muito longe.")
				return
			pending_mode = ""
			if network_mode == "client":
				_send_remote_action({"kind": "move", "pos": [pos.x, pos.y]})
				_refresh_grid_ui()
				return
			current_unit.grid_pos = pos
			movement_used_this_turn += dist
			_log("%s se move." % current_unit.creature.creature_name)
			_refresh_grid_ui()
			_show_action_menu()

		"target_attack":
			var target := _unit_at(pos)
			if target != null and target.is_alive():
				var max_range := pending_attack.range_squares if pending_attack != null else 1
				if _grid_distance(current_unit.grid_pos, pos) > max_range:
					_log("Alvo fora de alcance.")
					return
				pending_mode = ""
				if network_mode == "client":
					var idx := current_unit.creature.attacks.find(pending_attack) if pending_attack != null else -1
					_send_remote_action({
						"kind": "basic_attack" if pending_attack == null else "attack",
						"pos": [pos.x, pos.y],
						"attack_index": idx,
					})
					_refresh_grid_ui()
					return
				if pending_attack == null:
					_use_basic_attack(target)
				else:
					_use_attack(pending_attack, target)
				return

			## So o ataque basico pode ser direcionado a uma arvore em pe — e
			## arvore nao existe no MVP multiplayer (sem terreno), entao isso
			## so' pode acontecer em modo local.
			if network_mode == "local" and pending_attack == null and _is_standing_tree(pos):
				if _grid_distance(current_unit.grid_pos, pos) > 1:
					_log("Alvo fora de alcance.")
					return
				pending_mode = ""
				_attack_tree(current_unit, pos)

		"target_ability":
			var target := _unit_at(pos)
			if target == null:
				return
			if _grid_distance(current_unit.grid_pos, pos) > pending_ability.range_squares:
				_log("Alvo fora de alcance.")
				return
			pending_mode = ""
			if network_mode == "client":
				_send_remote_action({"kind": "ability", "pos": [pos.x, pos.y]})
				_refresh_grid_ui()
				return
			_use_special_ability(pending_ability, target)

## Mostra em inspect_label a descricao da celula clicada (criatura ou
## obstaculo), ou uma mensagem generica se a celula estiver vazia.
func _show_cell_inspection(pos: Vector2i) -> void:
	var description := _cell_description(pos)
	inspect_label.text = description if description != "" else "Celula vazia — nada pra ver aqui."

## Resolve se um ataque acerta o alvo, dado o "natural" (1-20) ja rolado pelo
## atacante (o chamador trata 1/20 natural do ATACANTE antes de chegar aqui).
## Consome a esquiva do alvo se ele tiver. Sem esquivas restantes na rodada:
## acerta automatico. Com esquivas e "Defender" ativo: rolagem opostas
## (atacante vs 1d20+Resistencia do alvo, que tambem testa 1/20 natural).
## Caso contrario: atacante precisa alcancar a Classe de Esquiva do alvo.
## Cegueira/Ilusorio/Flutuar: o alvo nao consegue reagir de jeito nenhum,
## qualquer ataque acerta em cheio (mesmo mecanismo pros 3, so muda o nome/motivo).
const AUTO_HIT_NEGATIVE_KINDS: Array = [EffectCatalog.Kind.CEGUEIRA, EffectCatalog.Kind.ILUSORIO, EffectCatalog.Kind.FLUTUAR]
## Mudez/Inutilizacao: silenciado, so ataque basico/defender/fugir liberados.
const SILENCE_NEGATIVE_KINDS: Array = [EffectCatalog.Kind.MUDEZ, EffectCatalog.Kind.INUTILIZACAO]

func _resolve_attack_hit(natural: int, attacker: CombatUnit, target: CombatUnit, attack_attribute: CombatAttributes.AttributeType) -> bool:
	if target.active_negative_effect != null and AUTO_HIT_NEGATIVE_KINDS.has(target.active_negative_effect["kind"]):
		_log("%s esta %s e e' atingido em cheio!" % [target.creature.creature_name, EffectCatalog.name_of(target.active_negative_effect["kind"]).to_lower()])
		return true

	var blessing := attacker.guard_magnitude_sum(EffectCatalog.Kind.ABENCOAR)
	var attack_bonus := attacker.get_attribute(attack_attribute) + _get_height_to_hit_modifier(attacker, target) + blessing

	## O d20 de defesa só é rolado quando a regra o usa (alvo com esquiva e
	## defendendo), para não mudar a sequência de rolagens do seed.
	var def_natural := 0
	if target.dodges_remaining > 0 and target.is_defending:
		def_natural = Dice.roll(20)

	var result := CombatRules.resolve_hit(natural, attack_bonus, target.dodges_remaining, target.creature.dodge_class, target.is_defending, def_natural, target.get_attribute(CombatAttributes.AttributeType.RESISTENCIA))
	if result.dodge_used:
		target.dodges_remaining -= 1

	match result.reason:
		&"no_dodges":
			_log("%s ja esgotou as esquivas da rodada e e atingido em cheio." % target.creature.creature_name)
		&"defense_fumble":
			_log("%s tira 1 na defesa — falha critica, o ataque acerta em cheio!" % target.creature.creature_name)
		&"perfect_block":
			_log("%s tira 20 na defesa — bloqueio perfeito!" % target.creature.creature_name)
	return result.hit

## Ponto central de aplicacao de dano de combate. Toda fonte de dano (ataques,
## contra-ataques, veneno) passa por aqui, pra respeitar passivas de evolucao
## como Portal do Fim (escapar de um golpe fatal).
func _deal_damage(target: CombatUnit, amount: int) -> void:
	if amount <= 0 or not target.is_alive():
		return

	var would_die := target.creature.vida.current_value - amount <= 0

	## Guardas de "nao morrer" tem prioridade sobre a passiva Portal do Fim
	## (sao um recurso escolhido taticamente pelo jogador, entao consomem
	## primeiro). Ressurreicao (mais forte, volta com metade da vida) checa
	## antes de Sobrevida (mais fraca, so 1 HP).
	if would_die and target.has_guard(EffectCatalog.Kind.RESSURREICAO):
		target.remove_one_guard(EffectCatalog.Kind.RESSURREICAO)
		target.creature.vida.current_value = maxi(1, int(round(target.creature.vida.max_value * 0.5)))
		_log("%s cairia, mas Ressurreicao o traz de volta com metade da vida!" % target.creature.creature_name)
		_refresh_grid_ui()
		return

	if would_die and target.has_guard(EffectCatalog.Kind.SOBREVIDA):
		target.remove_one_guard(EffectCatalog.Kind.SOBREVIDA)
		target.creature.vida.current_value = 1
		_log("%s sobrevive com 1 de vida gracas a Sobrevida!" % target.creature.creature_name)
		_refresh_grid_ui()
		return

	if would_die and _get_passive_kind(target.creature) == PassiveTraitData.Kind.PORTAL_DO_FIM:
		var roll := Dice.roll(20)
		if roll > target.creature.passive_trait.escape_dc:
			## INTERPRETACAO da regra do Son of History pra' combate com time:
			## na criatura ativa do jogador (solo), escapar = sair de campo. Se
			## o banco tem criatura viva, abre a troca obrigatoria (ver
			## _needs_forced_swap); senao a luta acaba como FUGA (ver
			## _check_victory). A substituta entra sem has_fled (reset_battle_state).
			target.has_fled = true
			_log("%s ativa Portal do Fim e escapa da batalha com vida! (rolou %d)" % [target.creature.creature_name, roll])
			_refresh_grid_ui()
			return
		else:
			_log("%s tenta escapar pelo Portal do Fim mas falha! (rolou %d)" % [target.creature.creature_name, roll])

	target.creature.vida.modify(-amount)

func _get_passive_kind(creature: CreatureData) -> int:
	if creature.passive_trait == null:
		return -1
	return creature.passive_trait.kind

## Rei do Fim: dano de saida aumentado pelo acumulo de furia daquela unidade.
## Nao afeta dano ja zerado (imunidade continua zerando).
func _apply_rage_bonus(damage: int, unit: CombatUnit) -> int:
	if damage <= 0 or unit.rage_bonus_percent <= 0.0:
		return damage
	return maxi(1, int(round(damage * (1.0 + unit.rage_bonus_percent))))

## Garras do Fim: recupera 25% (configuravel) do maximo de cada energia.
func _refund_all_energy(creature: CreatureData, percent: float) -> void:
	for stat in [creature.energia.mana, creature.energia.ki, creature.energia.usos, creature.energia.runas, creature.energia.bruxarias, creature.energia.feiticarias]:
		stat.modify(int(round(stat.max_value * percent)))

## Ataque basico normalmente usa Combate. Garras do Fim troca por Combate,
## Fortuna ou Magia — o que for maior.
func _get_basic_attack_attribute_value(unit: CombatUnit) -> int:
	if _get_passive_kind(unit.creature) == PassiveTraitData.Kind.GARRAS_DO_FIM:
		var combate := unit.get_attribute(CombatAttributes.AttributeType.COMBATE)
		var fortuna := unit.get_attribute(CombatAttributes.AttributeType.FORTUNA)
		var magia := unit.get_attribute(CombatAttributes.AttributeType.MAGIA)
		return maxi(combate, maxi(fortuna, magia))
	return unit.get_attribute(CombatAttributes.AttributeType.COMBATE)

## Ataque garantido usado como punicao de 1 natural: sem esquiva, sem tipo, sem custo.
func _guaranteed_counter_attack(beneficiary: CombatUnit, victim: CombatUnit) -> void:
	if beneficiary == null or not beneficiary.is_alive() or not victim.is_alive():
		return
	var attr_value := _get_basic_attack_attribute_value(beneficiary)
	var dmg := _apply_rage_bonus(_apply_height_bonus(attr_value if attr_value > 0 else 1, beneficiary, victim), beneficiary)
	_deal_damage(victim, dmg)
	var height_suffix := " [dano dobrado por altura]" if _has_height_advantage(beneficiary, victim) else ""
	_log("%s aproveita a falha critica e acerta um ataque garantido em %s (%d de dano)%s." % [beneficiary.creature.creature_name, victim.creature.creature_name, dmg, height_suffix])
	_refresh_grid_ui()

func _use_basic_attack(target: CombatUnit) -> void:
	var natural := Dice.roll(20)
	var attr_value := _get_basic_attack_attribute_value(current_unit)

	if CombatRules.is_fumble(natural):
		_log("%s tira 1 no ataque basico — falha critica!" % current_unit.creature.creature_name)
		_guaranteed_counter_attack(target, current_unit)
		_end_action()
		return

	if CombatRules.is_critical(natural):
		var dmg := _apply_rage_bonus(_apply_height_bonus((attr_value if attr_value > 0 else 1) * 2, current_unit, target), current_unit)
		_deal_damage(target, dmg)
		_log("%s tira 20 — acerto critico garantido no ataque basico em %s (%d de dano)%s!" % [current_unit.creature.creature_name, target.creature.creature_name, dmg, _terrain_note(current_unit, target, true)])
		_on_basic_attack_hit(current_unit, target)
		_refresh_grid_ui()
		_end_action()
		return

	if _resolve_attack_hit(natural, current_unit, target, CombatAttributes.AttributeType.COMBATE):
		var dmg := _apply_rage_bonus(_apply_height_bonus(attr_value if attr_value > 0 else 1, current_unit, target), current_unit)
		_deal_damage(target, dmg)
		_log("%s acerta um ataque basico em %s (%d de dano)%s." % [current_unit.creature.creature_name, target.creature.creature_name, dmg, _terrain_note(current_unit, target, true)])
		_on_basic_attack_hit(current_unit, target)
	else:
		_log("%s erra o ataque em %s%s." % [current_unit.creature.creature_name, target.creature.creature_name, _terrain_note(current_unit, target, false)])
	_refresh_grid_ui()
	_end_action()

## Garras do Fim: abater um alvo com ataque basico recupera energia.
func _on_basic_attack_hit(attacker: CombatUnit, target: CombatUnit) -> void:
	if not target.creature.is_alive() and _get_passive_kind(attacker.creature) == PassiveTraitData.Kind.GARRAS_DO_FIM:
		_refund_all_energy(attacker.creature, attacker.creature.passive_trait.energy_refund_percent)
		_log("%s abate %s e recupera energia (Garras do Fim)." % [attacker.creature.creature_name, target.creature.creature_name])

## Ataque basico nunca usa tipo (sempre neutro). Um ataque com "has_damage_type"
## segue a categoria do DamageType (ver resources/damage_type/damage_type.gd):
## - Arcano: matriz pedra-papel-tesoura contra as arcane_affinities do alvo
##   (_apply_arcane_modifiers) — Resiste/Fraqueza refletem dano de volta.
## - Fisico/Magico: sem matriz de tipo, so as Defesas equipadas pelo alvo
##   (_apply_common_defense_modifiers) — Fisica/Magica reduzem pela metade,
##   Especifica anula por completo.
## Retorna {"damage": int, "reflect": int, "notes": PackedStringArray}.
## "reflect" e' quanto dano volta pro atacante (so acontece no caso Arcano).
func _apply_attack_type_modifiers(base_damage: int, attacker: CombatUnit, target: CombatUnit, attack: AttackData) -> Dictionary:
	if not attack.has_damage_type:
		return {"damage": maxi(1, base_damage), "reflect": 0, "notes": PackedStringArray()}

	var category := DamageType.category_of(attack.damage_type)
	if category == DamageType.Category.ARCANO:
		return _apply_arcane_modifiers(base_damage, attacker, target, attack)
	return _apply_common_defense_modifiers(base_damage, attacker, target, attack, category)

## Conta quantas Defesas de um certo tipo o alvo tem, somando as permanentes
## (creature.defenses) com as temporarias concedidas por Guardas (temp_defenses).
func _count_matching_defenses(unit: CombatUnit, kind: DefenseData.Kind) -> int:
	var count := 0
	for defense in unit.creature.defenses:
		if defense.kind == kind:
			count += 1
	for defense in unit.temp_defenses:
		if defense.kind == kind:
			count += 1
	return count

## Fraqueza Fisica/Magica/Arcana (Efeito Especial): +50% de dano recebido
## daquela categoria enquanto durar (multiplicador em
## BalanceConfig.category_weakness_multiplier).

func _get_vulnerability_multiplier(target: CombatUnit, category: DamageType.Category) -> float:
	if target.active_negative_effect == null:
		return 1.0
	var kind: int = target.active_negative_effect["kind"]
	var matches: bool = (
		(kind == EffectCatalog.Kind.FRAQUEZA_FISICA and category == DamageType.Category.FISICO)
		or (kind == EffectCatalog.Kind.FRAQUEZA_MAGICA and category == DamageType.Category.MAGICO)
		or (kind == EffectCatalog.Kind.FRAQUEZA_ARCANA and category == DamageType.Category.ARCANO)
	)
	return BalanceConfig.current().category_weakness_multiplier if matches else 1.0

## Combina as arcane_affinities do alvo (se tiver mais de uma) — usa a
## primeira relacao que nao seja Igualdade, pra nao empilhar varias
## reducoes/reflexos ao mesmo tempo.
func _get_defender_arcane_relation(target: CombatUnit, attack_type: DamageType.Type) -> DamageType.ArcaneRelation:
	for defender_type in target.creature.arcane_affinities:
		var relation := DamageType.get_arcane_relation(defender_type, attack_type)
		if relation != DamageType.ArcaneRelation.IGUALDADE:
			return relation
	return DamageType.ArcaneRelation.IGUALDADE

## NOTA: a fonte descreve "Resiste" e "Fraqueza" com o MESMO efeito mecanico
## (reduz o dano do defensor pela metade E reflete o dobro no atacante) — o
## que e' estranho pra uma "fraqueza" (normalmente deveria ser pior pro
## defensor, nao melhor). Implementado literalmente como veio da fonte,
## sem tentar consertar — ver resumo da conversa pra essa decisao.
func _apply_arcane_modifiers(base_damage: int, attacker: CombatUnit, target: CombatUnit, attack: AttackData) -> Dictionary:
	var notes := PackedStringArray()
	var multiplier := 1.0

	if attacker.creature.arcane_affinities.has(attack.damage_type):
		multiplier *= 1.25
		notes.append("mesmo tipo arcano (+25%)")

	var reforco_arcano := attacker.guard_magnitude_sum(EffectCatalog.Kind.REFORCO_ARCANO)
	if reforco_arcano > 0:
		multiplier *= 1.0 + (reforco_arcano / 100.0)
		notes.append("Reforco Arcano (+%d%%)" % reforco_arcano)

	var relation := _get_defender_arcane_relation(target, attack.damage_type)

	var rei_do_fim := _get_passive_kind(target.creature) == PassiveTraitData.Kind.REI_DO_FIM
	if rei_do_fim and relation == DamageType.ArcaneRelation.FRAQUEZA:
		relation = DamageType.ArcaneRelation.ANULA
		var trait_data := target.creature.passive_trait
		target.rage_bonus_percent = minf(target.rage_bonus_percent + trait_data.rage_increment_percent, trait_data.rage_cap_percent)
		notes.append("%s vira Anula por Rei do Fim e fica com +%d%% de dano (total %d%%)" % [
			target.creature.creature_name,
			int(trait_data.rage_increment_percent * 100),
			int(target.rage_bonus_percent * 100),
		])

	var reflect := 0
	match relation:
		DamageType.ArcaneRelation.ANULA:
			notes.append("%s anula %s" % [target.creature.creature_name, DamageType.type_name(attack.damage_type)])
			return {"damage": 0, "reflect": 0, "notes": notes}
		DamageType.ArcaneRelation.RESISTE:
			reflect = maxi(1, int(round(base_damage * multiplier))) * 2
			multiplier *= 0.5
			notes.append("%s resiste a %s (dano pela metade, reflete o dobro)" % [target.creature.creature_name, DamageType.type_name(attack.damage_type)])
		DamageType.ArcaneRelation.FRAQUEZA:
			reflect = maxi(1, int(round(base_damage * multiplier))) * 2
			multiplier *= 0.5
			notes.append("%s tem fraqueza a %s (dano pela metade, reflete o dobro)" % [target.creature.creature_name, DamageType.type_name(attack.damage_type)])
		DamageType.ArcaneRelation.IGUALDADE:
			pass

	var arcane_halvings := _count_matching_defenses(target, DefenseData.Kind.ARCANA)
	for i in arcane_halvings:
		multiplier *= 0.5
	if arcane_halvings > 0:
		notes.append("%s reduz dano Arcano pela metade (%dx, Defesa Arcana)" % [target.creature.creature_name, arcane_halvings])

	var vulnerability := _get_vulnerability_multiplier(target, DamageType.Category.ARCANO)
	if vulnerability > 1.0:
		multiplier *= vulnerability
		notes.append("%s esta com Fraqueza Arcana (+50%% de dano)" % target.creature.creature_name)

	return {"damage": maxi(1, int(round(base_damage * multiplier))), "reflect": reflect, "notes": notes}

## Fisico ignora armadura magica, Magico ignora armadura fisica (regra da
## fonte) — na pratica isso ja' cai de graca aqui, ja que so' olhamos pra
## Defesa da MESMA categoria do ataque. Defesa Especifica anula por completo
## se o damage_type exato estiver na lista dela. Reforco Fisico/Magico
## (Guarda ativa no ATACANTE) entra como bonus percentual antes da reducao.
func _apply_common_defense_modifiers(base_damage: int, attacker: CombatUnit, target: CombatUnit, attack: AttackData, category: DamageType.Category) -> Dictionary:
	var notes := PackedStringArray()

	for defense in target.creature.defenses + target.temp_defenses:
		if defense.kind == DefenseData.Kind.ESPECIFICA and defense.blocked_damage_types.has(attack.damage_type):
			notes.append("%s tem Defesa Especifica contra %s — dano anulado" % [target.creature.creature_name, DamageType.type_name(attack.damage_type)])
			return {"damage": 0, "reflect": 0, "notes": notes}

	var multiplier := 1.0
	var reforco_kind := EffectCatalog.Kind.REFORCO_FISICO if category == DamageType.Category.FISICO else EffectCatalog.Kind.REFORCO_MAGICO
	var reforco := attacker.guard_magnitude_sum(reforco_kind)
	if reforco > 0:
		multiplier *= 1.0 + (reforco / 100.0)
		notes.append("%s (+%d%%)" % [EffectCatalog.name_of(reforco_kind), reforco])

	var matching_kind: DefenseData.Kind = DefenseData.Kind.FISICA if category == DamageType.Category.FISICO else DefenseData.Kind.MAGICA
	var halvings := _count_matching_defenses(target, matching_kind)
	for i in halvings:
		multiplier *= 0.5
	if halvings > 0:
		notes.append("%s reduz dano %s pela metade (%dx, Defesa %s)" % [target.creature.creature_name, DamageType.category_name(category), halvings, DamageType.category_name(category)])

	var vulnerability := _get_vulnerability_multiplier(target, category)
	if vulnerability > 1.0:
		multiplier *= vulnerability
		notes.append("%s esta com Fraqueza %s (+50%% de dano)" % [target.creature.creature_name, DamageType.category_name(category)])

	return {"damage": maxi(1, int(round(base_damage * multiplier))), "reflect": 0, "notes": notes}

## Reflexo de dano arcano (Resiste/Fraqueza): o atacante recebe de volta uma
## parte do proprio ataque. Passa por _deal_damage() como qualquer outro
## dano (respeita Portal do Fim etc.).
func _apply_reflect_damage(amount: int, attacker: CombatUnit, target: CombatUnit) -> void:
	if amount <= 0 or not attacker.is_alive():
		return
	_deal_damage(attacker, amount)
	_log("%s reflete %d de dano de volta em %s!" % [target.creature.creature_name, amount, attacker.creature.creature_name])

func _format_notes(notes: PackedStringArray) -> String:
	if notes.is_empty():
		return ""
	return " [%s]" % ", ".join(notes)

func _use_attack(attack: AttackData, target: CombatUnit) -> void:
	if not _has_enough_resource(current_unit, attack.cost_type, attack.cost_amount):
		_log("Recursos insuficientes para %s." % attack.attack_name)
		_show_action_menu()
		return

	var natural := Dice.roll(20)

	if CombatRules.is_fumble(natural):
		_spend_resource(current_unit, attack.cost_type, attack.cost_amount)
		_log("%s tira 1 usando %s — falha critica!" % [current_unit.creature.creature_name, attack.attack_name])
		_guaranteed_counter_attack(target, current_unit)
		_end_action()
		return

	if CombatRules.is_critical(natural):
		var base_dmg := Dice.roll(attack.damage_dice) + maxi(current_unit.get_attribute(attack.attribute_used), 0)
		var result := _apply_attack_type_modifiers(base_dmg, current_unit, target, attack)
		var dmg: int = _apply_rage_bonus(_apply_height_bonus(int(result["damage"]) * 2, current_unit, target), current_unit)
		_deal_damage(target, dmg)
		var suffix := _format_notes(result["notes"]) + _terrain_note(current_unit, target, true)
		_log("%s tira 20 — acerto critico gratuito e garantido com %s em %s (%d de dano)%s!" % [current_unit.creature.creature_name, attack.attack_name, target.creature.creature_name, dmg, suffix])
		_apply_reflect_damage(int(result["reflect"]), current_unit, target)
		if dmg > 0:
			_apply_attack_bonus_effect(current_unit, target, attack)
		_refresh_grid_ui()
		_end_action()
		return

	_spend_resource(current_unit, attack.cost_type, attack.cost_amount)

	if _resolve_attack_hit(natural, current_unit, target, attack.attribute_used):
		var base_dmg := Dice.roll(attack.damage_dice) + maxi(current_unit.get_attribute(attack.attribute_used), 0)
		var result := _apply_attack_type_modifiers(base_dmg, current_unit, target, attack)
		var dmg: int = _apply_rage_bonus(_apply_height_bonus(int(result["damage"]), current_unit, target), current_unit)
		var suffix := _format_notes(result["notes"]) + _terrain_note(current_unit, target, true)
		_deal_damage(target, dmg)
		if dmg == 0:
			_log("%s usa %s, mas %s e imune a esse tipo!%s" % [current_unit.creature.creature_name, attack.attack_name, target.creature.creature_name, suffix])
		else:
			_log("%s usa %s em %s (%d de dano)%s." % [current_unit.creature.creature_name, attack.attack_name, target.creature.creature_name, dmg, suffix])
			_apply_attack_bonus_effect(current_unit, target, attack)
		_apply_reflect_damage(int(result["reflect"]), current_unit, target)
	else:
		_log("%s usa %s mas erra%s." % [current_unit.creature.creature_name, attack.attack_name, _terrain_note(current_unit, target, false)])
	_refresh_grid_ui()
	_end_action()

## Se o ataque tiver um efeito bonus marcado (has_bonus_effect), aplica ele
## no alvo depois de um acerto que causou dano de verdade. Escala por nivel
## de quem atacou se bonus_effect_use_level_scaling estiver marcado.
func _apply_attack_bonus_effect(attacker: CombatUnit, target: CombatUnit, attack: AttackData) -> void:
	if not attack.has_bonus_effect:
		return
	var magnitude := attack.bonus_effect_magnitude
	var duration_turns := BalanceConfig.current().effect_duration_turns
	if attack.bonus_effect_use_level_scaling:
		magnitude = EffectLevelScaling.scale_magnitude(attack.bonus_effect_magnitude, attacker.creature.level)
		duration_turns = EffectLevelScaling.scale_duration_turns(attacker.creature.level)
	_apply_catalog_effect(attacker, target, attack.bonus_effect, magnitude, duration_turns)

## Quem SERIA atingido por um ataque de area se usado agora, dado onde
## current_unit esta (raio attack.range_squares, so' inimigos vivos). Usado
## tanto pra pre-visualizar (_show_area_attack_confirmation/highlight) quanto
## pra resolver de verdade (_use_area_attack) — a mesma lista, sem duplicar
## a regra de quem entra no alcance.
func _area_attack_targets(attack: AttackData) -> Array[CombatUnit]:
	var targets: Array[CombatUnit] = []
	for u in units:
		if u == current_unit or not u.is_alive() or u.team == current_unit.team:
			continue
		if _grid_distance(current_unit.grid_pos, u.grid_pos) <= attack.range_squares:
			targets.append(u)
	return targets

## Ataque de area nao dispara direto ao clicar — primeiro entra em modo de
## pre-visualizacao (destaca no grid quem seria atingido, ver
## _compute_highlighted_cells "area_preview") e pede confirmacao explicita
## (ver _show_area_attack_confirmation) antes de gastar recurso/resolver.
func _enter_area_preview(attack: AttackData) -> void:
	pending_mode = "area_preview"
	pending_attack = attack
	_refresh_grid_ui()
	_show_area_attack_confirmation(attack)

## Troca o action_panel por um resumo de quem seria atingido + Confirmar/Cancelar
## (e esconde o submenu de slots, que senao ficaria duplicado ao lado).
func _show_area_attack_confirmation(attack: AttackData) -> void:
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()

	var targets := _area_attack_targets(attack)

	var summary := Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD
	summary.custom_minimum_size = Vector2(220, 0)
	if targets.is_empty():
		summary.text = "%s (raio %d): ninguem no alcance a partir daqui." % [attack.attack_name, attack.range_squares]
	else:
		var names: Array[String] = []
		for t in targets:
			names.append(t.creature.creature_name)
		summary.text = "%s (raio %d) vai atingir: %s." % [attack.attack_name, attack.range_squares, ", ".join(names)]
	action_panel.add_child(summary)

	var confirm_btn := Button.new()
	confirm_btn.text = "Confirmar"
	confirm_btn.pressed.connect(_confirm_area_attack.bind(attack))
	action_panel.add_child(confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.pressed.connect(_cancel_area_attack)
	action_panel.add_child(cancel_btn)

func _confirm_area_attack(attack: AttackData) -> void:
	pending_mode = ""
	pending_attack = null
	if network_mode == "client":
		_send_remote_action({"kind": "area_attack", "attack_index": current_unit.creature.attacks.find(attack)})
		_refresh_grid_ui()
		return
	_use_area_attack(attack)

func _cancel_area_attack() -> void:
	pending_mode = ""
	pending_attack = null
	_refresh_grid_ui()
	_show_action_menu()

## Ataque de area (AttackData.is_area_effect): sem celula-alvo — mira TODAS
## as unidades inimigas vivas dentro de attack.range_squares (raio em volta
## de quem ataca, ver _area_attack_targets), sem ser bloqueado por quem
## estiver "no meio". So' e' chamado depois de confirmado (ver
## _confirm_area_attack) — nunca dispara so' de clicar no ataque. Um unico
## 1d20 e' rolado pelo conjurador pro feitico inteiro: 1 natural erra em
## todo mundo (fraqueja), 20 natural acerta em dobro em todo mundo sem
## chance de esquiva (critico gratuito, como qualquer outro ataque). Fora
## esses dois casos, esse MESMO d20 e' comparado contra a Classe de Esquiva
## de CADA alvo individualmente (_resolve_attack_hit, a mesma logica de
## qualquer ataque com alvo unico) — cada um pode esquivar por conta propria,
## so quem falhar em esquivar toma o dano.
func _use_area_attack(attack: AttackData) -> void:
	if not _has_enough_resource(current_unit, attack.cost_type, attack.cost_amount):
		_log("Recursos insuficientes para %s." % attack.attack_name)
		_show_action_menu()
		return

	var targets := _area_attack_targets(attack)

	if targets.is_empty():
		_spend_resource(current_unit, attack.cost_type, attack.cost_amount)
		_log("%s usa %s, mas ninguem esta dentro do alcance de %d quadrados." % [current_unit.creature.creature_name, attack.attack_name, attack.range_squares])
		_refresh_grid_ui()
		_end_action()
		return

	## Mesma regra de custo do ataque com alvo unico (_use_attack): 1 natural
	## gasta o custo e falha; 20 natural NAO gasta custo (critico gratuito
	## garantido); qualquer outro valor gasta o custo normalmente.
	var natural := Dice.roll(20)

	if CombatRules.is_fumble(natural):
		_spend_resource(current_unit, attack.cost_type, attack.cost_amount)
		_log("%s tira 1 conjurando %s — o feitico fraqueja e nao causa dano!" % [current_unit.creature.creature_name, attack.attack_name])
		_refresh_grid_ui()
		_end_action()
		return

	var critical := CombatRules.is_critical(natural)
	if not critical:
		_spend_resource(current_unit, attack.cost_type, attack.cost_amount)

	var base_dmg := Dice.roll(attack.damage_dice) + maxi(current_unit.get_attribute(attack.attribute_used), 0)
	_log("%s conjura %s, atingindo %d alvo(s) num raio de %d quadrados%s!" % [
		current_unit.creature.creature_name, attack.attack_name, targets.size(), attack.range_squares,
		" (critico gratuito!)" if critical else "",
	])

	for target in targets:
		if not critical and not _resolve_attack_hit(natural, current_unit, target, attack.attribute_used):
			_log("  %s desvia de %s." % [target.creature.creature_name, attack.attack_name])
			continue

		var result := _apply_attack_type_modifiers(base_dmg, current_unit, target, attack)
		var dmg: int = int(result["damage"]) * (2 if critical else 1)
		dmg = _apply_rage_bonus(_apply_height_bonus(dmg, current_unit, target), current_unit)
		var suffix := _format_notes(result["notes"])
		_deal_damage(target, dmg)
		if dmg == 0:
			_log("  %s e imune a esse tipo!%s" % [target.creature.creature_name, suffix])
		else:
			_log("  %d de dano em %s%s." % [dmg, target.creature.creature_name, suffix])
			_apply_attack_bonus_effect(current_unit, target, attack)
		_apply_reflect_damage(int(result["reflect"]), current_unit, target)

	_refresh_grid_ui()
	_end_action()

func _use_defend() -> void:
	if network_mode == "client":
		_send_remote_action({"kind": "defend"})
		return
	current_unit.is_defending = true
	_log("%s entra em posicao de defesa (usara Resistencia contra ataques ate agir de novo)." % current_unit.creature.creature_name)
	_end_action()

## Aplica um efeito da lista compartilhada (Guarda/Efeito Negativo/Controle)
## com um valor final ja resolvido (chamador rola o dado se for o caso).
## Usado tanto pela habilidade especial da criatura quanto por itens.
## duration_turns e' opcional (-1 = BalanceConfig.effect_duration_turns; o
## padrao de parametro precisa ser constante em GDScript) — quem chama
## pode passar um valor vindo de EffectLevelScaling pra escalar por nivel
## (ver AbilityData.use_level_scaling / _use_special_ability abaixo).
func _apply_effect(user_name: String, source_label: String, effect_type: EffectData.EffectType, magnitude: int, target: CombatUnit, duration_turns: int = -1) -> void:
	if duration_turns == -1:
		duration_turns = BalanceConfig.current().effect_duration_turns
	match effect_type:
		EffectData.EffectType.CURA:
			target.creature.vida.modify(magnitude)
			_log("%s usa %s e cura %d de vida em %s." % [user_name, source_label, magnitude, target.creature.creature_name])
		EffectData.EffectType.BUFF_ATAQUE:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, magnitude, duration_turns)
			_log("%s usa %s: +%d de Combate em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, duration_turns])
		EffectData.EffectType.DEBUFF_ATAQUE:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			_log("%s usa %s: -%d de Combate em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, duration_turns])
		EffectData.EffectType.BUFF_DEFESA:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, magnitude, duration_turns)
			_log("%s usa %s: +%d de Resistencia em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, duration_turns])
		EffectData.EffectType.DEBUFF_DEFESA:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, -magnitude, duration_turns)
			_log("%s usa %s: -%d de Resistencia em %s por %d turnos." % [user_name, source_label, magnitude, target.creature.creature_name, duration_turns])
		EffectData.EffectType.ATORDOAR:
			target.stunned_turns += 1
			_log("%s usa %s e atordoa %s." % [user_name, source_label, target.creature.creature_name])
		EffectData.EffectType.ENVENENAR:
			target.poison_turns += duration_turns
			target.poison_damage = magnitude
			_log("%s usa %s e envenena %s." % [user_name, source_label, target.creature.creature_name])

	_refresh_grid_ui()

## --- EffectCatalog (Guardas/Controles de Grupo/Efeitos Especiais) ---
## Ponto de entrada unico pra quem aplica um efeito do catalogo novo (habilidade
## especial com has_catalog_reference, ou ataque com has_bonus_effect). As 3
## listas (64 efeitos) tem mecanica agora.
func _apply_catalog_effect(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	match EffectCatalog.group_of(kind):
		EffectCatalog.Group.GUARDA:
			_apply_guard(caster, target, kind, magnitude, duration_turns)
		EffectCatalog.Group.CONTROLE_DE_GRUPO:
			if _is_instant_group_control(kind):
				_apply_instant_group_control(caster, target, kind, magnitude)
			else:
				_apply_group_control(caster, target, kind, magnitude, duration_turns)
		EffectCatalog.Group.EFEITO_ESPECIAL:
			_apply_special_effect(caster, target, kind, magnitude, duration_turns)
		_:
			pass

## As 20 Guardas do EffectCatalog. A fonte so trazia nome/tipo/duracao, entao
## a MECANICA de cada uma (o que ela realmente faz) e' uma interpretacao
## pra ficar jogavel — ajustavel depois. Todas empilham livremente (regra
## do sistema: positivos sem limite).
func _apply_guard(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	var name := EffectCatalog.name_of(kind)
	match kind:
		EffectCatalog.Kind.SOBREVIDA:
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: %s sobrevive com 1 de vida na proxima vez que levaria um golpe fatal (%d turnos)." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.PURIFICACAO:
			var had_negative := target.active_negative_effect != null
			target.active_negative_effect = null
			if had_negative:
				_log("%s usa %s e purifica o efeito negativo de %s." % [caster.creature.creature_name, name, target.creature.creature_name])
			else:
				_log("%s usa %s em %s (sem efeito negativo pra purificar agora)." % [caster.creature.creature_name, name, target.creature.creature_name])

		EffectCatalog.Kind.ENERGIZACAO:
			var percent := clampf(magnitude / 100.0, 0.0, 1.0)
			_refund_all_energy(target.creature, percent)
			_log("%s usa %s e recupera energia de %s (%d%%)." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude])

		EffectCatalog.Kind.SOBREMANA:
			## Reserva temporaria (interpretacao provisoria — ver CombatUnit.reserve_total).
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: %s ganha uma reserva de %d de mana por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.REVIGOR:
			target.creature.vigor.modify(magnitude)
			_log("%s usa %s e recupera %d de vigor em %s." % [caster.creature.creature_name, name, magnitude, target.creature.creature_name])

		EffectCatalog.Kind.CAMUFLAGEM:
			## O +1 no maximo vem de CombatUnit.effective_max_dodges(); aqui so'
			## libera a esquiva extra ja nesta rodada.
			target.dodges_remaining += 1
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: %s ganha +1 esquiva por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.RESISTENCIA_MAGICA:
			_apply_temp_defense(target, kind, DefenseData.Kind.MAGICA, duration_turns)
			_log("%s usa %s: %s resiste a dano Magico por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.RESISTENCIA_FISICA:
			_apply_temp_defense(target, kind, DefenseData.Kind.FISICA, duration_turns)
			_log("%s usa %s: %s resiste a dano Fisico por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.RESISTENCIA_ARCANA:
			_apply_temp_defense(target, kind, DefenseData.Kind.ARCANA, duration_turns)
			_log("%s usa %s: %s resiste a dano Arcano por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.INVISIBILIDADE:
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: %s fica fora da mira de inimigos por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.RESSURREICAO:
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: se %s cair em combate nos proximos %d turnos, volta com metade da vida." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.REFORCO_FISICO, EffectCatalog.Kind.REFORCO_MAGICO, EffectCatalog.Kind.REFORCO_ARCANO:
			target.add_guard(kind, duration_turns, magnitude)
			var category_label := "Fisico"
			if kind == EffectCatalog.Kind.REFORCO_MAGICO:
				category_label = "Magico"
			elif kind == EffectCatalog.Kind.REFORCO_ARCANO:
				category_label = "Arcano"
			_log("%s usa %s: dano %s de %s +%d%% por %d turnos." % [caster.creature.creature_name, name, category_label, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.REGENERACAO:
			target.regen_turns += duration_turns
			target.regen_amount = magnitude
			_log("%s usa %s: %s regenera %d de vida por turno, por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.SOBREVIGOR:
			## Reserva temporaria (interpretacao provisoria — ver CombatUnit.reserve_total).
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: %s ganha uma reserva de %d de vigor por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.PROTECAO:
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: %s fica protegido contra roubo de recursos por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.CURA:
			target.creature.vida.modify(magnitude)
			_log("%s usa %s e cura %d de vida em %s." % [caster.creature.creature_name, name, magnitude, target.creature.creature_name])

		EffectCatalog.Kind.ACELERACAO:
			## Somado em CombatUnit.effective_movement(), nunca no CreatureData.
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: +%d de movimento em %s por %d turnos." % [caster.creature.creature_name, name, magnitude, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.ABENCOAR:
			target.add_guard(kind, duration_turns, magnitude)
			_log("%s usa %s: +%d de acerto em %s por %d turnos." % [caster.creature.creature_name, name, magnitude, target.creature.creature_name, duration_turns])

		_:
			_log("%s tenta usar %s em %s, mas essa Guarda ainda nao tem mecanica implementada." % [caster.creature.creature_name, name, target.creature.creature_name])

	_refresh_grid_ui()

## Concede uma Defesa temporaria (Resistencia Fisica/Magica/Arcana) e registra
## a Guarda pra _revert_expired_guard remove-la na expiracao.
func _apply_temp_defense(target: CombatUnit, kind: EffectCatalog.Kind, defense_kind: DefenseData.Kind, duration_turns: int) -> void:
	var defense := DefenseData.new()
	defense.kind = defense_kind
	target.temp_defenses.append(defense)
	target.add_guard(kind, duration_turns, 0)

func _remove_one_temp_defense(unit: CombatUnit, defense_kind: DefenseData.Kind) -> void:
	for i in unit.temp_defenses.size():
		if unit.temp_defenses[i].kind == defense_kind:
			unit.temp_defenses.remove_at(i)
			return

## Chamado de _end_action logo apos tick_guards_end_of_turn() pra cada Guarda
## que acabou de expirar. Quase todas sao so um flag/bonus consultado ao vivo
## (has_guard()/guard_magnitude_sum() e os efetivos de CombatUnit —
## Camuflagem/Aceleracao/Sobremana/Sobrevigor NAO tocam o CreatureData, entao
## nao ha nada a desfazer). So as Resistencias guardam uma defesa temporaria
## no CombatUnit que precisa sair junto.
func _revert_expired_guard(unit: CombatUnit, guard: Dictionary) -> void:
	var kind: int = guard["kind"]
	match kind:
		EffectCatalog.Kind.RESISTENCIA_MAGICA:
			_remove_one_temp_defense(unit, DefenseData.Kind.MAGICA)
		EffectCatalog.Kind.RESISTENCIA_FISICA:
			_remove_one_temp_defense(unit, DefenseData.Kind.FISICA)
		EffectCatalog.Kind.RESISTENCIA_ARCANA:
			_remove_one_temp_defense(unit, DefenseData.Kind.ARCANA)
		_:
			pass
	_log("O efeito de %s em %s termina." % [EffectCatalog.name_of(kind), unit.creature.creature_name])

## --- Controles de Grupo (26, negativos) ---
## Regra do sistema: no maximo 1 negativo ativo por alvo — aplicar um novo
## SUBSTITUI o anterior. 10 deles tem duracao "Ataque Direto"/instantanea na
## fonte (roubos, execucoes, justica/impureza, penetracao/perfuracao) e por
## isso resolvem na hora sem ocupar o slot de efeito persistente; os outros
## 16 usam active_negative_effect (com resistencia por CD+atributo ou
## bloqueio por Guarda especifica, como a fonte descreve em "Necessario X").
const INSTANT_GROUP_CONTROLS: Array = [
	EffectCatalog.Kind.ROUBO_DE_ENERGIA, EffectCatalog.Kind.ROUBO_DE_VIDA, EffectCatalog.Kind.ROUBO_DE_VIGOR,
	EffectCatalog.Kind.ROUBO_DE_RESISTENCIAS, EffectCatalog.Kind.EXECUCAO_VERDADEIRA, EffectCatalog.Kind.EXECUCAO_FALSA,
	EffectCatalog.Kind.JUSTICA, EffectCatalog.Kind.IMPUREZA, EffectCatalog.Kind.PENETRACAO, EffectCatalog.Kind.PERFURACAO,
]

func _is_instant_group_control(kind: EffectCatalog.Kind) -> bool:
	return INSTANT_GROUP_CONTROLS.has(kind)

## 1d20 + soma dos atributos indicados >= cd conta como RESISTIU (efeito nao
## aplica). Loga o resultado nos dois casos.
func _roll_resistance(target: CombatUnit, cd: int, attrs: Array, kind: EffectCatalog.Kind) -> bool:
	var roll := Dice.roll(20)
	var total := roll
	for attr in attrs:
		total += target.get_attribute(attr)
	var resisted := total >= cd
	if resisted:
		_log("%s resiste a %s! (%d contra CD %d)" % [target.creature.creature_name, EffectCatalog.name_of(kind), total, cd])
	return resisted

## "Necessario qualquer Guarda": QUALQUER Guarda ativa bloqueia e e' consumida.
func _consume_any_guard_to_resist(target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	if target.active_guards.is_empty():
		return false
	var blocking: Dictionary = target.active_guards[0]
	target.remove_guard_at(0)
	_log("%s usa %s pra resistir a %s!" % [target.creature.creature_name, EffectCatalog.name_of(blocking["kind"]), EffectCatalog.name_of(kind)])
	return true

## "Necessario X": so a Guarda X especifica bloqueia (e e' consumida).
func _consume_guard_to_resist(target: CombatUnit, required_guard: EffectCatalog.Kind, kind: EffectCatalog.Kind) -> bool:
	if not target.has_guard(required_guard):
		return false
	target.remove_one_guard(required_guard)
	_log("%s usa %s pra resistir a %s!" % [target.creature.creature_name, EffectCatalog.name_of(required_guard), EffectCatalog.name_of(kind)])
	return true

## Testa se o alvo resiste a um Controle de Grupo PERSISTENTE (os instantaneos
## fazem sua propria checagem em _apply_instant_group_control). Retorna true
## se resistiu (efeito nao aplica).
func _resist_group_control(target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	var lvl := target.creature.level
	match kind:
		EffectCatalog.Kind.MUDEZ, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.PROVOCAR, EffectCatalog.Kind.ENVENENADO:
			return _consume_any_guard_to_resist(target, kind)
		EffectCatalog.Kind.EPIDEMIA:
			return _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind)
		EffectCatalog.Kind.TRAICAO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.PESADELO, EffectCatalog.Kind.SONHO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.FORTUNA], kind)
		EffectCatalog.Kind.CEGUEIRA, EffectCatalog.Kind.SURDEZ:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.SENTIDOS], kind)
		EffectCatalog.Kind.AFOGADO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.PERICIA], kind)
		EffectCatalog.Kind.QUEIMADURA:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.CONHECIMENTO], kind)
		EffectCatalog.Kind.CONGELADO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.COMBATE], kind)
		EffectCatalog.Kind.SUFOCADO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.SENTIDOS], kind)
		EffectCatalog.Kind.AMALDICOAR:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA], kind)
		_:
			return false

## CD "Classe de Esquiva Inimiga" usa o dodge_class de quem CASTOU, nao um
## calculo por nivel — usado por Seducao/Execucao Falsa.
func _resist_group_control_vs_caster(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	match kind:
		EffectCatalog.Kind.SEDUCAO:
			return _roll_resistance(target, caster.creature.dodge_class, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.EXECUCAO_FALSA:
			return _roll_resistance(target, caster.creature.dodge_class, [
				CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA,
				CombatAttributes.AttributeType.CONHECIMENTO, CombatAttributes.AttributeType.PERICIA,
				CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.CARISMA,
				CombatAttributes.AttributeType.FORTUNA, CombatAttributes.AttributeType.SENTIDOS,
			], kind)
		_:
			return false

## "Ate fim do combate" na fonte vira uma duracao bem longa (nao ha' um
## conceito de "combate infinito" no sistema de turnos, entao uso um teto alto).
const GROUP_CONTROL_INDEFINITE_TURNS := 999

func _resolve_group_control_duration(kind: EffectCatalog.Kind, scaled_duration: int) -> int:
	if EffectCatalog.DATA[kind]["duration"] == "Ate fim do combate":
		return GROUP_CONTROL_INDEFINITE_TURNS
	return scaled_duration

## Os 16 Controles de Grupo com duracao persistente (multi-turno). Reaproveita
## a infraestrutura que ja existe pra cada "sabor" de mecanica: atordoar
## (stunned_turns), veneno (poison_turns/poison_damage), debuff de atributo
## (apply_modifier) — active_negative_effect e' so o "marcador" que garante a
## regra de 1-por-vez e permite Purificacao limpar.
func _apply_group_control(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	var resisted := false
	match kind:
		EffectCatalog.Kind.SEDUCAO:
			resisted = _resist_group_control_vs_caster(caster, target, kind)
		_:
			resisted = _resist_group_control(target, kind)
	if resisted:
		return

	duration_turns = _resolve_group_control_duration(kind, duration_turns)
	var name := EffectCatalog.name_of(kind)

	if target.active_negative_effect != null:
		_log("%s substitui o efeito anterior (%s) em %s." % [name, EffectCatalog.name_of(target.active_negative_effect["kind"]), target.creature.creature_name])
	target.active_negative_effect = {"kind": kind, "turns_left": duration_turns, "magnitude": magnitude, "source": caster}

	match kind:
		EffectCatalog.Kind.TRAICAO, EffectCatalog.Kind.PESADELO, EffectCatalog.Kind.CONGELADO, EffectCatalog.Kind.SONHO:
			target.stunned_turns += duration_turns
			_log("%s usa %s em %s: perde os proximos %d turno(s)." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.MUDEZ:
			_log("%s usa %s em %s: fica silenciado (so ataque basico/defender/fugir) por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.CEGUEIRA:
			_log("%s usa %s em %s: fica cego (todo ataque acerta) por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.AFOGADO, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.QUEIMADURA, EffectCatalog.Kind.EPIDEMIA, EffectCatalog.Kind.SUFOCADO, EffectCatalog.Kind.ENVENENADO:
			target.poison_turns = duration_turns
			target.poison_damage = magnitude
			_log("%s usa %s em %s: %d de dano por turno, por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.SURDEZ:
			target.apply_modifier(CombatAttributes.AttributeType.SENTIDOS, -magnitude, duration_turns)
			_log("%s usa %s em %s: -%d de Sentidos por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.SEDUCAO:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			_log("%s seduz %s: -%d de Combate por %d turnos." % [caster.creature.creature_name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.AMALDICOAR:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			target.apply_modifier(CombatAttributes.AttributeType.MAGIA, -magnitude, duration_turns)
			_log("%s amaldicoa %s: -%d de Combate e Magia por %d turnos." % [caster.creature.creature_name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.PROVOCAR:
			_log("%s provoca %s: ele e' forcado a atacar %s por %d turnos." % [caster.creature.creature_name, target.creature.creature_name, caster.creature.creature_name, duration_turns])

		_:
			pass

	_refresh_grid_ui()

## Os 10 Controles de Grupo "instantaneos" (duracao Ataque Direto/1 na fonte)
## — nao ocupam o slot de efeito negativo persistente, resolvem na hora.
func _apply_instant_group_control(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int) -> void:
	match kind:
		EffectCatalog.Kind.ROUBO_DE_ENERGIA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind):
				return
			var stolen := 0
			for stat in [target.creature.energia.mana, target.creature.energia.ki, target.creature.energia.usos, target.creature.energia.runas, target.creature.energia.bruxarias, target.creature.energia.feiticarias]:
				var to_steal := magnitude
				## Reserva de Sobremana conta como mana disponivel: sai primeiro,
				## mesma regra do gasto (ver _spend_resource).
				if stat == target.creature.energia.mana:
					var from_reserve := to_steal - target.consume_reserve(EffectCatalog.Kind.SOBREMANA, to_steal)
					stolen += from_reserve
					to_steal -= from_reserve
				var amount := mini(stat.current_value, to_steal)
				stat.modify(-amount)
				stolen += amount
			_log("%s rouba %d de energia de %s!" % [caster.creature.creature_name, stolen, target.creature.creature_name])

		EffectCatalog.Kind.ROUBO_DE_VIDA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind):
				return
			var amount := mini(target.creature.vida.current_value, magnitude)
			target.creature.vida.modify(-amount)
			caster.creature.vida.modify(amount)
			_log("%s rouba %d de vida de %s!" % [caster.creature.creature_name, amount, target.creature.creature_name])

		EffectCatalog.Kind.ROUBO_DE_VIGOR:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind):
				return
			## Reserva de Sobrevigor sai primeiro (mesma regra do gasto); o
			## ladrao recebe tudo no vigor base dele.
			var from_reserve := magnitude - target.consume_reserve(EffectCatalog.Kind.SOBREVIGOR, magnitude)
			var from_base := mini(target.creature.vigor.current_value, magnitude - from_reserve)
			target.creature.vigor.modify(-from_base)
			var amount := from_reserve + from_base
			caster.creature.vigor.modify(amount)
			_log("%s rouba %d de vigor de %s!" % [caster.creature.creature_name, amount, target.creature.creature_name])

		EffectCatalog.Kind.ROUBO_DE_RESISTENCIAS:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind) or _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			if target.temp_defenses.is_empty():
				_log("%s tenta roubar uma resistencia de %s, mas ele nao tem nenhuma temporaria pra roubar." % [caster.creature.creature_name, target.creature.creature_name])
			else:
				var stolen_defense: DefenseData = target.temp_defenses.pop_back()
				caster.temp_defenses.append(stolen_defense)
				_log("%s rouba a %s de %s!" % [caster.creature.creature_name, DefenseData.kind_name(stolen_defense.kind), target.creature.creature_name])

		EffectCatalog.Kind.EXECUCAO_VERDADEIRA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			_log("%s executa %s!" % [caster.creature.creature_name, target.creature.creature_name])
			_deal_damage(target, target.creature.vida.current_value)

		EffectCatalog.Kind.EXECUCAO_FALSA:
			if _resist_group_control_vs_caster(caster, target, kind):
				return
			_log("%s finge um golpe fraco em %s, mas e' letal de verdade!" % [caster.creature.creature_name, target.creature.creature_name])
			_deal_damage(target, target.creature.vida.current_value)

		EffectCatalog.Kind.JUSTICA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			_deal_damage(target, magnitude)
			_log("%s invoca Justica contra %s (%d de dano extra)!" % [caster.creature.creature_name, target.creature.creature_name, magnitude])

		EffectCatalog.Kind.IMPUREZA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			target.poison_turns = maxi(target.poison_turns, 1)
			target.poison_damage = magnitude
			_log("%s corrompe %s com Impureza!" % [caster.creature.creature_name, target.creature.creature_name])

		EffectCatalog.Kind.PENETRACAO, EffectCatalog.Kind.PERFURACAO:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			_deal_damage(target, magnitude)
			_log("%s causa %d de dano extra em %s com %s (ignora defesas)!" % [caster.creature.creature_name, magnitude, target.creature.creature_name, EffectCatalog.name_of(kind)])

		_:
			pass

	_refresh_grid_ui()

## --- Efeitos Especiais (18, negativos) ---
## Mesma arquitetura dos Controles de Grupo persistentes (active_negative_effect,
## 1 por vez, reaproveita stun/veneno/debuff de atributo) — so' 3 mecanicas
## novas: silencio (INUTILIZACAO, ver SILENCE_NEGATIVE_KINDS), acerto
## automatico (ILUSORIO/FLUTUAR, ver AUTO_HIT_NEGATIVE_KINDS) e vulnerabilidade
## de dano (as 3 Fraquezas, ver _get_vulnerability_multiplier).
func _resist_special_effect(target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	var lvl := target.creature.level
	match kind:
		EffectCatalog.Kind.DESCARGA:
			return _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind) or _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind)
		EffectCatalog.Kind.SANGRAMENTO:
			return _consume_guard_to_resist(target, EffectCatalog.Kind.REGENERACAO, kind) or _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind)
		EffectCatalog.Kind.FRAQUEZA_ARCANA, EffectCatalog.Kind.FRAQUEZA_MAGICA, EffectCatalog.Kind.FRAQUEZA_FISICA:
			return _consume_any_guard_to_resist(target, kind)
		EffectCatalog.Kind.ABALADO:
			return _consume_any_guard_to_resist(target, kind) or _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.INUTILIZACAO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.PERICIA], kind)
		EffectCatalog.Kind.LOUCURA:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.CONHECIMENTO], kind)
		EffectCatalog.Kind.PRISAO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.PERICIA], kind)
		EffectCatalog.Kind.LENTIDAO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.SENTIDOS, CombatAttributes.AttributeType.RESISTENCIA], kind)
		EffectCatalog.Kind.ANEMICO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.CONHECIMENTO], kind)
		EffectCatalog.Kind.EMBURRECIDO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.RESISTENCIA], kind)
		EffectCatalog.Kind.AMEDRONTADO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.ILUSORIO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.SENTIDOS, CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.NECROSE:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.FORTUNA], kind)
		EffectCatalog.Kind.ATORDOAMENTO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.SENTIDOS], kind)
		EffectCatalog.Kind.DESLEIXO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.SENTIDOS, CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA], kind)
		EffectCatalog.Kind.FLUTUAR:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.MAGIA], kind)
		_:
			return false

func _apply_special_effect(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	if _resist_special_effect(target, kind):
		return

	duration_turns = _resolve_group_control_duration(kind, duration_turns)
	var name := EffectCatalog.name_of(kind)

	if target.active_negative_effect != null:
		_log("%s substitui o efeito anterior (%s) em %s." % [name, EffectCatalog.name_of(target.active_negative_effect["kind"]), target.creature.creature_name])
	target.active_negative_effect = {"kind": kind, "turns_left": duration_turns, "magnitude": magnitude, "source": caster}

	match kind:
		EffectCatalog.Kind.DESCARGA, EffectCatalog.Kind.PRISAO, EffectCatalog.Kind.ATORDOAMENTO:
			target.stunned_turns += duration_turns
			_log("%s usa %s em %s: perde os proximos %d turno(s)." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.SANGRAMENTO, EffectCatalog.Kind.ANEMICO, EffectCatalog.Kind.NECROSE:
			target.poison_turns = duration_turns
			target.poison_damage = magnitude
			_log("%s usa %s em %s: %d de dano por turno, por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.LOUCURA, EffectCatalog.Kind.AMEDRONTADO, EffectCatalog.Kind.DESLEIXO:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			_log("%s usa %s em %s: -%d de Combate por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.EMBURRECIDO:
			target.apply_modifier(CombatAttributes.AttributeType.PERICIA, -magnitude, duration_turns)
			_log("%s usa %s em %s: -%d de Pericia por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.ABALADO:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, -magnitude, duration_turns)
			_log("%s usa %s em %s: -%d de Resistencia por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.LENTIDAO:
			## Subtraido em CombatUnit.effective_movement() enquanto este for o
			## active_negative_effect — Purificacao/substituicao/fim da luta
			## devolvem o movimento sozinhos, o CreatureData nunca muda.
			_log("%s usa %s em %s: -%d de movimento por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, magnitude, duration_turns])

		EffectCatalog.Kind.INUTILIZACAO:
			_log("%s usa %s em %s: fica incapaz de usar tecnicas com custo por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.ILUSORIO, EffectCatalog.Kind.FLUTUAR:
			_log("%s usa %s em %s: qualquer ataque acerta em cheio por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		EffectCatalog.Kind.FRAQUEZA_ARCANA, EffectCatalog.Kind.FRAQUEZA_MAGICA, EffectCatalog.Kind.FRAQUEZA_FISICA:
			_log("%s usa %s em %s: +50%% de dano recebido daquela categoria por %d turnos." % [caster.creature.creature_name, name, target.creature.creature_name, duration_turns])

		_:
			pass

	_refresh_grid_ui()

## Desfaz o mecanismo por baixo de um Controle de Grupo/Efeito Especial
## persistente que acabou de expirar (chamado de _end_action). Os "de veneno"
## encerram poison_turns na forca (caso o marcador expire antes/depois do
## proprio contador por qualquer motivo de sincronia). Lentidao nao precisa de
## nada aqui: e' derivada de active_negative_effect em
## CombatUnit.effective_movement(), entao some sozinha quando o marcador sai.
func _revert_expired_negative_effect(unit: CombatUnit, negative: Dictionary) -> void:
	var kind: int = negative["kind"]
	match kind:
		EffectCatalog.Kind.AFOGADO, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.QUEIMADURA, EffectCatalog.Kind.EPIDEMIA, EffectCatalog.Kind.SUFOCADO, EffectCatalog.Kind.ENVENENADO, EffectCatalog.Kind.IMPUREZA, EffectCatalog.Kind.SANGRAMENTO, EffectCatalog.Kind.ANEMICO, EffectCatalog.Kind.NECROSE:
			unit.poison_turns = 0
		_:
			pass
	_log("O efeito de %s em %s termina." % [EffectCatalog.name_of(kind), unit.creature.creature_name])

## Se a habilidade estiver marcada com use_level_scaling, magnitude e duracao
## vem de EffectLevelScaling (faixas de nivel 1-5/6-10/.../26-30) em vez dos
## valores fixos exportados na propria AbilityData. has_catalog_reference
## decide se a execucao real vem do EffectCatalog novo (Guardas etc, via
## _apply_catalog_effect) ou do sistema mecanico antigo de 7 efeitos (effect/
## _apply_effect) — o antigo continua sendo o padrao pra nao quebrar .tres existentes.
func _use_special_ability(ability: AbilityData, target: CombatUnit) -> void:
	var magnitude := ability.magnitude
	var duration_turns := BalanceConfig.current().effect_duration_turns
	if ability.use_level_scaling:
		magnitude = EffectLevelScaling.scale_magnitude(ability.magnitude, current_unit.creature.level)
		duration_turns = EffectLevelScaling.scale_duration_turns(current_unit.creature.level)

	if ability.has_catalog_reference:
		_apply_catalog_effect(current_unit, target, ability.catalog_effect, magnitude, duration_turns)
	else:
		_apply_effect(current_unit.creature.creature_name, ability.ability_name, ability.effect, magnitude, target, duration_turns)
	_end_action()

func _try_flee() -> void:
	if network_mode == "client":
		_send_remote_action({"kind": "flee"})
		return
	var roll := Dice.roll(20)
	if CombatRules.is_fumble(roll):
		_log("%s tira 1 tentando fugir — falha critica!" % current_unit.creature.creature_name)
		_guaranteed_counter_attack(_closest_enemy_of(current_unit), current_unit)
	elif CombatRules.is_critical(roll):
		current_unit.has_fled = true
		if current_unit.team == TEAM_PLAYER:
			_player_chose_flee = true
		_log("%s tira 20 e foge do combate com sucesso garantido!" % current_unit.creature.creature_name)
	elif roll > BalanceConfig.current().flee_threshold:
		current_unit.has_fled = true
		if current_unit.team == TEAM_PLAYER:
			_player_chose_flee = true
		_log("%s fugiu do combate! (rolou %d)" % [current_unit.creature.creature_name, roll])
	else:
		_log("%s tentou fugir mas falhou. (rolou %d)" % [current_unit.creature.creature_name, roll])
	_end_action()

func _end_action() -> void:
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()
	if current_unit != null:
		current_unit.tick_end_of_turn()
		for expired_guard in current_unit.tick_guards_end_of_turn():
			_revert_expired_guard(current_unit, expired_guard)
		var expired_negative = current_unit.tick_negative_effect_end_of_turn()
		if expired_negative != null:
			_revert_expired_negative_effect(current_unit, expired_negative)
	_start_next_turn()

## Decisao da IA: primeiro tenta se posicionar numa celula elevada colada ao
## alvo (neutraliza ou inverte a desvantagem de atacar de baixo — ver
## _find_height_advantage_move). So depois disso entra a logica de perseguir
## (que pode contornar obstaculos) ate ficar colada no alvo; se a rota exigir
## um desvio grande demais (ou nem existir), prefere atacar uma arvore em pe
## que esteja no caminho — especialmente se derruba-la vai deixar a arvore
## cair em cima do alvo — em vez de insistir em rodear.
func _run_ai_turn() -> void:
	var target := _get_forced_taunt_target(current_unit)
	if target == null:
		target = _closest_enemy_of(current_unit)
	if target == null:
		_end_action()
		return

	var height_path := _find_height_advantage_move(current_unit, target)
	if not height_path.is_empty():
		current_unit.grid_pos = height_path[height_path.size() - 1]
		_log("%s busca uma posicao elevada pra atacar com vantagem." % current_unit.creature.creature_name)
		_refresh_grid_ui()

	var dist := _grid_distance(current_unit.grid_pos, target.grid_pos)
	if dist > 1:
		var path := _bfs_path_to_adjacent(current_unit.grid_pos, target.grid_pos)
		var detour_is_short := not path.is_empty() and path.size() <= dist + AI_DETOUR_ALLOWANCE

		if not detour_is_short:
			var blocking_tree := _find_attackable_tree_towards(current_unit, target)
			if blocking_tree != INVALID_CELL:
				_log("%s desiste de rodear e ataca a arvore no caminho." % current_unit.creature.creature_name)
				_attack_tree(current_unit, blocking_tree)
				return

		if path.is_empty():
			_end_action()
			return

		## Movimento efetivo pode ser 0 (Lentidao) — sem o guard, path[-1]
		## teleportaria a IA pro fim do caminho.
		var steps := mini(path.size(), current_unit.effective_movement())
		if steps > 0:
			current_unit.grid_pos = path[steps - 1]
			_log("%s se aproxima." % current_unit.creature.creature_name)
			_refresh_grid_ui()
			dist = _grid_distance(current_unit.grid_pos, target.grid_pos)

	if dist <= 1:
		_use_basic_attack(target)
	else:
		_end_action()

## Provocar: se a unidade estiver provocada e quem provocou ainda estiver
## vivo, ela e' forcada a mirar nele em vez do inimigo mais proximo.
func _get_forced_taunt_target(unit: CombatUnit) -> CombatUnit:
	if unit.active_negative_effect == null or unit.active_negative_effect["kind"] != EffectCatalog.Kind.PROVOCAR:
		return null
	var source = unit.active_negative_effect.get("source")
	if source is CombatUnit and source.is_alive():
		return source
	return null

## Ignora unidades invisiveis (Guarda Invisibilidade) como alvo — a IA nao
## consegue mira-las enquanto durar.
func _closest_enemy_of(unit: CombatUnit) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := 9999
	for u in units:
		if u.team != unit.team and u.is_alive() and not u.has_guard(EffectCatalog.Kind.INVISIBILIDADE):
			var d := _grid_distance(unit.grid_pos, u.grid_pos)
			if d < best_dist:
				best_dist = d
				best = u
	return best

## Busca em largura (8 direcoes, custo 1 por celula) evitando obstaculos que
## bloqueiam movimento e celulas ocupadas por outras unidades. Retorna o
## caminho completo (sem contar a celula de partida) ate a celula MAIS
## PROXIMA que fique colada ao alvo, ou um array vazio se nao existir rota.
func _bfs_path_to_adjacent(from: Vector2i, target: Vector2i) -> Array[Vector2i]:
	if _grid_distance(from, target) <= 1:
		return []

	var came_from := {}
	var visited := {from: true}
	var queue: Array[Vector2i] = [from]
	var goal := INVALID_CELL

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if _grid_distance(current, target) == 1:
			goal = current
			break
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var next_pos := current + Vector2i(dx, dy)
				if not _is_valid_cell(next_pos) or visited.has(next_pos) or _is_movement_blocked(next_pos) or _unit_at(next_pos) != null:
					continue
				visited[next_pos] = true
				came_from[next_pos] = current
				queue.append(next_pos)

	if goal == INVALID_CELL:
		return []

	var path: Array[Vector2i] = []
	var step := goal
	while step != from:
		path.push_front(step)
		step = came_from[step]
	return path

## Mesma busca em largura de _bfs_path_to_adjacent, mas mirando numa celula
## EXATA (nao "qualquer uma colada") — usado pra IA subir numa celula
## elevada especifica (ver _find_height_advantage_move).
func _bfs_path_to_exact_cell(from: Vector2i, destination: Vector2i) -> Array[Vector2i]:
	if from == destination or _is_movement_blocked(destination):
		return []
	var occupant := _unit_at(destination)
	if occupant != null and occupant.grid_pos != from:
		return []

	var came_from := {}
	var visited := {from: true}
	var queue: Array[Vector2i] = [from]
	var found := false

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if current == destination:
			found = true
			break
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var next_pos := current + Vector2i(dx, dy)
				if not _is_valid_cell(next_pos) or visited.has(next_pos) or _is_movement_blocked(next_pos) or _unit_at(next_pos) != null:
					continue
				visited[next_pos] = true
				came_from[next_pos] = current
				queue.append(next_pos)

	if not found:
		return []

	var path: Array[Vector2i] = []
	var step := destination
	while step != from:
		path.push_front(step)
		step = came_from[step]
	return path

## Se a IA estiver numa celula MAIS BAIXA que o alvo (desvantagem: -5 pra
## acertar), procura entre as celulas coladas ao alvo uma que neutralize
## (mesma altura) ou inverta (mais alta: +5 e dano dobrado) essa desvantagem,
## e so' considera se der pra alcanca-la dentro do movimento deste turno.
## Prefere a mais alta entre as opcoes alcancaveis. Retorna vazio se a IA ja
## estiver bem posicionada ou se nao achar nenhuma opcao alcancavel — nesse
## caso quem chamou segue com o comportamento normal (perseguir/atacar de
## onde estiver, mesmo em desvantagem).
func _find_height_advantage_move(unit: CombatUnit, target: CombatUnit) -> Array[Vector2i]:
	var target_height := _get_height(target.grid_pos)
	if _get_height(unit.grid_pos) >= target_height:
		return []

	var best_path: Array[Vector2i] = []
	var best_height := target_height - 1

	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var candidate := target.grid_pos + Vector2i(dx, dy)
			if not _is_valid_cell(candidate):
				continue
			var candidate_height := _get_height(candidate)
			if candidate_height < target_height or candidate_height <= best_height:
				continue

			var path := _bfs_path_to_exact_cell(unit.grid_pos, candidate)
			if path.is_empty() or path.size() > unit.effective_movement():
				continue

			best_height = candidate_height
			best_path = path

	return best_path

## Escolhe uma arvore em pe colada a IA pra atacar quando o caminho normal
## esta bloqueado ou e' longo demais. Prioriza uma cuja queda (sentido oposto
## a IA, a mesma regra de _fell_tree) vai acertar exatamente a celula do
## alvo; na falta de uma "perfeita", qualquer arvore adjacente serve pra
## tentar abrir caminho.
func _find_attackable_tree_towards(unit: CombatUnit, target: CombatUnit) -> Vector2i:
	var fallback := INVALID_CELL
	var to_target := target.grid_pos - unit.grid_pos
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var pos := unit.grid_pos + Vector2i(dx, dy)
			if not _is_standing_tree(pos):
				continue
			if pos + Vector2i(dx, dy) == target.grid_pos:
				return pos
			## Fallback so considera arvores que nao fiquem no sentido
			## totalmente oposto ao alvo (produto escalar >= 0) — nao faz
			## sentido cortar uma arvore as costas do alvo.
			if fallback == INVALID_CELL and (dx * to_target.x + dy * to_target.y) >= 0:
				fallback = pos
	return fallback

func _grid_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))

func _unit_at(pos: Vector2i) -> CombatUnit:
	for u in units:
		if u.is_alive() and u.grid_pos == pos:
			return u
	return null

func _get_resource_stat(unit: CombatUnit, cost_type: AttackData.CostType) -> Stat:
	match cost_type:
		AttackData.CostType.VIGOR: return unit.creature.vigor
		AttackData.CostType.MANA: return unit.creature.energia.mana
		AttackData.CostType.KI: return unit.creature.energia.ki
		AttackData.CostType.USOS: return unit.creature.energia.usos
		AttackData.CostType.RUNAS: return unit.creature.energia.runas
		AttackData.CostType.BRUXARIAS: return unit.creature.energia.bruxarias
		AttackData.CostType.FEITICARIAS: return unit.creature.energia.feiticarias
		_: return null

## Guarda cuja reserva temporaria cobre esse custo (Sobremana → Mana,
## Sobrevigor → Vigor), ou -1 se nenhuma.
func _reserve_guard_for(cost_type: AttackData.CostType) -> int:
	match cost_type:
		AttackData.CostType.MANA: return EffectCatalog.Kind.SOBREMANA
		AttackData.CostType.VIGOR: return EffectCatalog.Kind.SOBREVIGOR
		_: return -1

func _has_enough_resource(unit: CombatUnit, cost_type: AttackData.CostType, amount: int) -> bool:
	var stat := _get_resource_stat(unit, cost_type)
	if stat == null:
		return true
	var reserve_kind := _reserve_guard_for(cost_type)
	var reserve := unit.reserve_total(reserve_kind) if reserve_kind >= 0 else 0
	return stat.current_value + reserve >= amount

## A reserva temporaria (Sobremana/Sobrevigor) e' gasta primeiro; so' o que
## sobrar sai do recurso base da criatura.
func _spend_resource(unit: CombatUnit, cost_type: AttackData.CostType, amount: int) -> void:
	var stat := _get_resource_stat(unit, cost_type)
	if stat == null:
		return
	var reserve_kind := _reserve_guard_for(cost_type)
	var rest := unit.consume_reserve(reserve_kind, amount) if reserve_kind >= 0 else amount
	stat.modify(-rest)

func _cost_type_name(cost_type: AttackData.CostType) -> String:
	match cost_type:
		AttackData.CostType.NENHUM: return "Gratis"
		AttackData.CostType.VIGOR: return "Vigor"
		AttackData.CostType.MANA: return "Mana"
		AttackData.CostType.KI: return "Ki"
		AttackData.CostType.USOS: return "Usos"
		AttackData.CostType.RUNAS: return "Runas"
		AttackData.CostType.BRUXARIAS: return "Bruxarias"
		AttackData.CostType.FEITICARIAS: return "Feiticarias"
		_: return ""
