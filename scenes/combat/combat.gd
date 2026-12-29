extends CanvasLayer

const Loc := preload("res://common/loc.gd")
## Nomes com acento de custo e atributo, os mesmos da ficha.
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")
const LitReceiver := preload("res://common/lit_receiver.gd")
const StudentPanel := preload("res://scenes/combat/student_panel.gd")
const StudentActionMenu := preload("res://scenes/combat/student_action_menu.gd")
const ReactionPrompt := preload("res://scenes/combat/reaction_prompt.gd")
const NetBridgeScript := preload("res://systems/net/combat_net_bridge.gd")
const CombatSoundsScript := preload("res://scenes/combat/combat_sounds.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const ArenaScenery := preload("res://scenes/combat/arena_scenery.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## Peças da HUD (Story 9.5): só mostram o estado; quem manda é este arquivo.
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")
const CreaturePanel := preload("res://scenes/combat/hud/creature_panel.gd")
const InitiativeBar := preload("res://scenes/combat/hud/initiative_bar.gd")
const CombatLog := preload("res://scenes/combat/hud/combat_log.gd")
const ActionMenu := preload("res://scenes/combat/hud/action_menu.gd")
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const HoldButton := preload("res://scenes/ui/hold_button.gd")
const AccessState := preload("res://common/access_state.gd")
const GridCursor := preload("res://scenes/combat/grid_cursor.gd")
const DetailsPanel := preload("res://scenes/combat/details_panel.gd")
const Rumble := preload("res://common/rumble.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const FloatingMarks := preload("res://scenes/combat/floating_marks.gd")
const TurnClock := preload("res://scenes/combat/turn_clock.gd")
## Do centro da célula até acima da cabeça da criatura.
const HEAD_LIFT := 26.0
## Camada do prompt de reação (project-context: combate 20, prompt 22, dado 23).
const REACTION_PROMPT_LAYER := 22
## Relógio do turno e aviso de tempo esgotado (Story 9.13): acima da bolsa (25),
## para o tempo seguir à vista com ela aberta.
const CLOCK_LAYER := 26
const TIME_UP_SECONDS := 1.6
## Do topo até o relógio com a bolsa aberta: acima do couro dela.
const CLOCK_TOP_OVER_BAG := T.SAFE_MARGIN + 14.0
## Do pé da tela até o aviso: logo acima do menu de ações.
const TIME_UP_BOTTOM := T.SAFE_MARGIN + HudLayout.ACTION_MAX_HEIGHT + 8.0
## HUD escurecida 30% com a janela de reação aberta (a grade não: UX-DR8).
const REACTION_HUD_DIM := Color(0.7, 0.7, 0.7)

signal finished(victory: bool)
## PvP: um estado saiu (host) ou foi aplicado (cliente). A fumaça de dois
## processos compara os dois lados por aqui.
signal net_state_synced(snapshot: Dictionary)
## A luta se decidiu (Outcome), antes do XP, do banner e do finished: é quando
## se ouve a vitória ou a derrota (Story 9.7).
signal resolved(result: int)
## O que estava na tela (rolagem, número, deslize) acabou de ser mostrado.
signal presentation_ended

## Resultado detalhado da luta, setado ANTES de emitir finished. O sinal
## continua so' com o bool, mas o solo precisa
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

## Estado de regra da luta (CombatState), eventos e controlador (Story 1.4).
## As variáveis de estado abaixo são atalhos para `state`, para o resto do
## arquivo continuar igual; a regra do ataque básico e o dano moram no
## controller, e as outras ações são handlers de transição registrados nele.
var state := CombatState.new()
var events := CombatEvents.new()
var controller := CombatController.new(state, events)

@export var grid_size: Vector2i = Vector2i(8, 6):
	get: return state.grid_size
	set(value): state.grid_size = value

## --- Arena procedural (so' combate local — ver CombatArena.generate_shape) ---
## Os numeros da arena vivem no BalanceConfig: arena_min/max_width,
## arena_min/max_height, arena_max_corner_cut e arena_hole_ratio.
## Profundidade maxima do corte em cada canto, em celulas
## (BalanceConfig.arena_max_corner_cut).
## Fracao de celulas (do que sobrou depois dos cantos) que CombatArena.carve_holes
## tenta transformar em buraco (celula intransponivel, fora de valid_cells) —
## da' bifurcacoes/corredores em vez de sempre um octogono cheio. So' aceita
## a remocao se a arena continuar 100% conectada (ver CombatArena.is_arena_connected);
## senao desiste daquela celula e tenta a proxima candidata.
## (BalanceConfig.arena_hole_ratio)
## Celulas que realmente fazem parte da arena deste combate (grid_size e' so'
## a caixa delimitadora — pode ter cantos cortados fora dela). Preenchido por
## CombatArena.generate_shape(state) (ou generate_seeded, no PvP) no inicio de
## start_combat(), antes de _build_ui() montar a grade visual.
var valid_cells: Dictionary:
	get: return state.valid_cells
	set(value): state.valid_cells = value

## --- Layout do HUD (tabuleiro na tela toda, o resto flutua ao redor) ---
## As âncoras ficam no HudLayout; o que sobra em telas maiores fica para a grade.
const PANEL_WIDTH := 180.0
## Linhas de texto da inspeção de célula.
const INSPECT_LINES := 4
## Com o texto maior a coluna não comporta as quatro linhas.
const INSPECT_LINES_BIG := 2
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
## Níveis de zoom do tabuleiro na base 640x360 (Story 9.3): a arte é 2x dentro
## da célula, então cada nível dá um número inteiro de pixels da base por pixel
## da arte (1, 2, 3 e 4) e o desenho não treme.
const ZOOM_LEVELS: Array[float] = [0.5, 1.0, 1.5, 2.0]
const MIN_ZOOM := 0.5
const MAX_ZOOM := 2.0

## O nível de zoom mais perto de `value`, sempre dentro de MIN_ZOOM a MAX_ZOOM.
static func clamp_zoom(value: float) -> float:
	var best := MIN_ZOOM
	for level in ZOOM_LEVELS:
		if absf(level - value) < absf(best - value):
			best = level
	return best
## Luz ambiente da arena: clara o bastante para os sprites (a escuridão que
## conta na tela é a da visão, por célula).
const ARENA_AMBIENT := Color(0.92, 0.90, 0.98)
## Folga em volta das unidades para elas contarem como visíveis (base 640x360).
const FIGHT_MARGIN := Vector2(128, 112)
## Quanto a câmera passa da beirada do tabuleiro na vertical, para a unidade da
## ponta não ficar atrás do HUD.
const CAMERA_SLACK_Y := 64.0
## Quanto a névoa escurece, no máximo, a unidade e o anel do time.
const UNIT_MAX_DARK := 0.4
## Opacidade da cor do time na célula ocupada.
const TEAM_CELL_ALPHA := 0.42
## Abaixo disso (em pixels) um clique na grade conta como toque simples, nao
## arrasto — evita que a camera treme 1-2px num clique normal de mira/inspecao.
const DRAG_THRESHOLD := 6.0
var grid_viewport: Control
## Que chão a arena usa (ArenaScenery.THEMES): só apresentação, definido por
## quem abre a luta antes do start_combat().
var arena_place: StringName = ArenaScenery.DEFAULT_THEME
var scenery: ArenaScenery
## Posição da câmera antes de arredondar para pixel inteiro (arrasto e setas).
var _pan_exact := Vector2.ZERO
var _iso_grid_width: float = 0.0
var _iso_grid_height: float = 0.0
var _viewport_size: Vector2 = Vector2.ZERO
var _camera_focus_pos: Vector2i = Vector2i.ZERO
## Estado do gesto atual na grade — ver _on_cell_raw_input.
var _press_pos: Vector2i = INVALID_CELL
var _press_viewport_pos: Vector2 = Vector2.ZERO
var _drag_mode: String = ""  ## "" (ainda indefinido) | "unit" | "camera"

var units: Array[CombatUnit]:
	get: return state.units
	set(value): state.units = value
## Criaturas domadas que NAO estao lutando agora (so' preenchido em modo
## local — ver start_combat/a troca no controlador). Trocar pela bolsa poe a
## ativa aqui e tira uma daqui pra' dentro.
var player_bench: Array[CreatureData]:
	get: return state.player_bench
	set(value): state.player_bench = value
## Toda criatura NOSSA que esteve ativa em algum momento desta luta (a
## inicial + qualquer uma trocada pra' dentro) — usado pra' dividir o XP no
## final entre todo mundo que participou, nao so' quem terminou a luta (ver
## _apply_victory_xp). Chave = CreatureData, valor sempre true (so' um set).
var _player_creatures_used: Dictionary:
	get: return state.player_creatures_used
	set(value): state.player_creatures_used = value
## Quem subiu/evoluiu na última vitória (Story 3.5), para o banner:
## [{"name", "level", "evolutions": [{"species", "stage"}]}].
var _level_up_events: Array = []
## Banner aberto no fim da vitória (null sem subida/evolução).
var level_up_banner: LevelUpBanner
## Os sons do estado da luta (Story 9.7); a referência os mantém vivos.
var _sounds: RefCounted
## Ovos que as fêmeas derrotadas deixaram nesta vitória (Story 5.3): só os ids
## das espécies; quem mexe no PlayerData é a região, no fim da luta.
var egg_drops: Array[StringName] = []
## Quanto a luta espera em cada rolagem de ovo, para o popup ser lido.
var egg_roll_seconds := DicePopup.SHOW_SECONDS
## A vitória já foi tratada: XP e rolagens acontecem uma vez só, mesmo que o fim
## seja conferido de novo enquanto os popups passam.
var _victory_resolved := false
var turn_order: Array[CombatUnit]:
	get: return state.turn_order
	set(value): state.turn_order = value
var turn_index: int:
	get: return state.turn_index
	set(value): state.turn_index = value
var round_number: int:
	get: return state.round_number
	set(value): state.round_number = value
var current_unit: CombatUnit:
	get: return state.current_unit
	set(value): state.current_unit = value
## Quantos quadrados current_unit ja andou NESTE turno — pode mover em
## varias vezes seguidas, contanto que a soma nao ultrapasse
## current_unit.effective_movement() (ver _enter_move_mode e o undo_move do controlador). Reseta a cada
## turno (CombatController.start_next_turn).
var movement_used_this_turn: int:
	get: return state.movement_used_this_turn
	set(value): state.movement_used_this_turn = value
## Posicao de current_unit no INICIO do turno atual — "Desfazer Movimentacao"
## volta pra ca e zera movement_used_this_turn.
var turn_start_pos: Vector2i:
	get: return state.turn_start_pos
	set(value): state.turn_start_pos = value

var pending_mode: String = ""
var pending_attack: AttackData
var pending_ability: AbilityData

## Os numeros de terreno (altura da pedra, quantidade de obstaculos, vida e
## dano de queda da arvore) vivem no BalanceConfig.

## Sentinela de "celula invalida/nao encontrada" (coordenadas de grade sao sempre >= 0).
const INVALID_CELL := Vector2i(-1, -1)

## grid_pos -> altura extra da celula (pedras elevam +1; ausente = chao normal, altura 0).
var terrain_heights: Dictionary:
	get: return state.terrain_heights
	set(value): state.terrain_heights = value
## grid_pos -> "pedra" (eleva altura, NAO bloqueia movimento) ou "arvore" (bloqueia
## movimento, altura normal). Usado tanto pra regras de combate quanto pro desenho da grade.
var terrain_obstacles: Dictionary:
	get: return state.terrain_obstacles
	set(value): state.terrain_obstacles = value
## grid_pos -> {"hp": int, "max_hp": int, "fallen": bool}. So existe uma entrada
## aqui pra celulas onde terrain_obstacles[pos] == "arvore".
var trees: Dictionary:
	get: return state.trees
	set(value): state.trees = value

## Container "livre" (sem layout automatico) — cada celula e' posicionada a
## mao em coordenadas isometricas, nao numa grade de linhas/colunas.
var grid_container: Control
## pos -> nos da celula: Polygon2D (losango translúcido por cima do chão: time,
## alcance e escuridão) e Button (invisivel — clique/hover). Sem texto fixo na celula:
## nome/vida/descricao so' aparecem no tooltip (hover) e em inspect_label
## (clique), ver _cell_description().
var cell_polygons: Dictionary = {}
var cell_buttons: Dictionary = {}
## pos -> Polygon2D de icone (quadrado azul/vermelho pra unidade do jogador/
## inimiga); pedra e arvore sao desenho do cenario (ArenaScenery) —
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
## Abre e recolhe o log (também L e Select).
var log_minimize_btn: Button
var turn_label: Label
## A última unidade NOSSA que teve turno: é a do painel de baixo, também no turno
## do inimigo.
var _hud_tracked_unit: CombatUnit
## Peças da HUD (Story 9.5).
var _player_panel: CreaturePanel
var _enemy_panel: CreaturePanel
var _initiative_bar: InitiativeBar
var _log_box: CombatLog
var _actions: ActionMenu
## Inimigo que o jogador está olhando (mira, mouse, iniciativa, golpe); null =
## o da vez.
var _enemy_focus: CombatUnit
## Contorno que mostra na arena a unidade em foco na HUD.
var _focus_mark: Line2D
## O que o Esc/B faz no menu aberto (inválido = menu principal).
var _menu_back := Callable()
## Câmera de antes da janela de reação (null = fechada).
var _pan_before_reaction: Variant = null
## O último comando veio de teclado ou controle: os menus abrem com foco.
var _wants_focus := false
## Mostra a descricao da ultima celula clicada (ver _cell_description) —
## unico jeito de "fixar" a info na tela, ja' que o tooltip nativo some
## quando o mouse sai de cima. Funciona em qualquer turno (so' leitura).
var inspect_label: Label
## Linha de glifos abaixo da inspeção: o que o teclado e o controle fazem aqui.
var _keys_row: HBoxContainer
## Cursor de célula do teclado e do controle (Story 9.8).
var cursor: GridCursor
var details_panel: DetailsPanel
var rumble := Rumble.new()
var log_lines: Array[String] = []

## Acoes bonus da bolsa por combate: BalanceConfig.bonus_actions_per_combat.
var player_bonus_actions_remaining: int:
	get: return state.player_bonus_actions_remaining
	set(value): state.player_bonus_actions_remaining = value

## true enquanto a bolsa de troca obrigatoria esta aberta (ativa caiu com
## banco vivo) — o combate fica "pausado": o controlador nao avanca o turno, e
## cliques na grade/menu sao ignorados ate a escolha (ver _open_forced_swap_bag).
var _awaiting_forced_swap: bool = false

## Menu principal de acao (Ataque/Defesa/Bolsa/Fugir + submenus — ver
## _show_main_action_menu), no miolo de baixo, entre os dois painéis.
var main_action_menu: GridContainer
const bag_ui_scene := preload("res://scenes/bag_ui/bag_ui.tscn")
const ArtLibrary := preload("res://common/art_library.gd")
const ArtSprite := preload("res://scenes/common/art_sprite.gd")

## --- PvP em rede (Story 8.3, ver CombatNetBridge) ---
## "local" (padrão) | "host" (autoritativo: rola e resolve, manda o resultado) |
## "client" (só pede ações e espelha o que o host manda).
var network_mode: String:
	get: return state.network_mode
	set(value): state.network_mode = value
## Id do outro peer; quem monta a partida define antes de start_combat().
var remote_peer_id: int = -1
## Lado desta máquina (0 = host, 1 = cliente; no solo, o jogador). Tudo que é
## visual (cores, HUD, câmera, visão, menu, vitória) olha para ele, e não para
## TEAM_PLAYER.
var local_side: int = TEAM_PLAYER
## Seed da arena do PvP, a mesma nos dois lados (CombatArena.generate_seeded).
var arena_seed: int = 0
var net_bridge: NetBridgeScript
## PvP (Story 8.4): a bolsa de cada lado ([host, cliente]), quem monta a partida
## define antes de start_combat(). No cliente a do host vem vazia.
var team_items: Array = [[], []]
## Só no cliente: quantas criaturas o host tem fora de campo (-1 = contar).
var rival_reserves := -1
## Host: motivo de uma recusa que vai só para o cliente no próximo estado.
var _client_notice: Array = []
## Último motivo de recusa mostrado aqui (sai no próximo pedido).
var _notice_text := ""
## Quantas criaturas o adversário ainda tem (só em rede).
var _reserve_label: Label
var _combat_bag: CanvasLayer
## Cliente: o host espera um comando meu (falso entre o pedido e a resposta).
var _client_can_act := false
## A partida em rede acabou: nada mais é pedido nem enviado.
var _net_over := false
## Linhas de log que valem para os dois lados (as dicas da tela ficam de fora).
var _shared_log: Array[String] = []
## Seed fixo para repetir uma luta (o do log "Combate iniciado"). -1 = sortear.
## Quem monta a luta (debug, partida PvP, script de teste) define antes de
## start_combat().
var forced_seed: int = -1

## Popup do dado e log de rolagens (ver DicePopup).
var _dice_popup: DicePopup

## Aluno do jogador (Story 2.3). Quem monta a luta seta antes de
## start_combat(), como network_mode; só vale no solo. Null = luta sem aluno e
## sem painel.
var student: StudentData
## PvP (Story 8.5): o aluno de cada lado ([host, cliente]), em cópia com os
## recursos cheios. No cliente o do host tem só o nome.
var team_students: Array = [null, null]
## Só no cliente: o que o host está esperando (CombatNetBridge.flow_of).
var _net_swap: Array = []
var _net_window: Dictionary = {}
## Número da janela de reação no prompt e da última que este lado respondeu (o
## cliente não a reabre enquanto a resposta viaja).
var _shown_window := -1
var _answered_window := -1
## Host: o comando em resolução veio do outro jogador (não apaga a minha mira).
var _applying_remote := false
## Bolsa da troca obrigatória em rede (não fecha pelo cancelar).
var _forced_bag: CanvasLayer
## A luta de treino da escola não dá XP às criaturas: elas crescem explorando.
## Quem monta a luta ajusta antes do start_combat.
var grants_creature_xp := true
## Luta contra selvagens (Story 5.4): quem monta liga antes do start_combat,
## como o `student`. Só nela há ajudante (ver CombatState.wild_fight).
var wild_fight := false
## Painel do aluno (canto inferior direito); só existe com aluno.
var _student_panel: Node
## Menu do Intervir (Story 2.4), ao lado do painel; só existe com aluno.
var _student_menu: Node
## Ritmo da IA com aluno (Story 2.4 e 9.12): cada passo da IA espera o
## resultado anterior ser lido, para dar tempo de entender e de intervir; o token
## descarta um passo que ficou velho.
var _ai_step_token := 0
var _ai_pending := false
var _ai_wait_left := 0.0
## Fim de luta à espera da última ação ser lida (Story 9.12).
var _end_action := Callable()
var _end_wait_left := 0.0
var _presenting := false
## Números sobre as criaturas e a Vida que a tela já mostrou de cada uma
## (unidade -> [criatura, vida]): cura, veneno e outros sem golpe saem daqui.
var _marks: FloatingMarks
var _hp_seen := {}
var _crit_next := {}
## Deslize na grade: unidade -> célula desenhada e o caminho em andamento
## ({points, time, duration}). A regra já está na célula nova.
var _shown_cells := {}
var _walks := {}
## O passo da IA chegou com o menu do aluno aberto: volta quando ele fechar.
var _ai_waiting_for_menu := false
## Bolsa voluntária do combate aberta: o Intervir espera ela fechar.
var _combat_bag_open := false
## Prompt de reação (Story 2.5), numa CanvasLayer própria; só existe com aluno.
var _reaction_prompt: Node
## modulate de cada nó da HUD antes de escurecer (devolvido ao clarear).
var _hud_modulate_before_dim: Dictionary = {}
## Story 9.13: o relógio do turno em rede (null no solo) e o aviso curto de
## tempo esgotado. No cliente, `_net_clock` é a última mensagem do host.
var turn_clock: TurnClock
var _time_up: PanelContainer
var _time_up_left := 0.0
var _net_clock := {}
var _sent_clock := []
var _seen_timeout := 0
var _warned_turn := -1
## Host: quantas escolhas o relógio já fez (para redesenhar depois).
var _seen_swap_timeouts := 0
## A janela do jogo está em foco (o tempo de reagir no solo para sem ele).
var _app_focused := true
## Falso na Provação (Story 7.1): quem monta a luta desliga antes do
## start_combat (vai para CombatState.items_allowed).
var items_allowed: bool = true
## Aluno cujo repertório esta luta travou (Story 2.6): guardado à parte para
## destravar em _exit_tree mesmo se o state mudar.
var _locked_student: StudentData

func _ready() -> void:
	## A UI so' e' construida dentro de start_combat(), depois que o formato
	## da arena (variavel agora — ver CombatArena.generate_shape) e' decidido.
	## _ready() roda antes de quem monta a luta ter chance de setar
	## network_mode/etc, entao construir aqui usaria sempre o grid_size
	## padrao do @export, errado pra combates locais com arena procedural.
	pass

## A luta sai da árvore no queue_free do fim (vitória, fuga, derrota) ou se a
## cena for fechada: o repertório do aluno destrava sempre (Story 2.6).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_app_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_app_focused = true


func _exit_tree() -> void:
	if _locked_student != null:
		_locked_student.unlock_repertoire(self)
		_locked_student = null

func start_combat(player_creatures: Array[CreatureData], enemy_creatures: Array[CreatureData]) -> void:
	_connect_controller()
	## A música da luta vale enquanto o combate estiver na árvore.
	if is_inside_tree():
		MusicDirector.hold(music_context(), self)
	_sounds = CombatSoundsScript.new()
	_sounds.watch(self)
	## Seed antes de qualquer rolagem (arena, terreno, iniciativa): com o seed
	## do log (via forced_seed) dá para repetir a mesma luta. O cliente não
	## rola nada, então não sorteia seed: o que vale é o do log do host.
	if network_mode == "client":
		Log.info("combat", "Combate iniciado (cliente: as rolagens sao do host)")
	else:
		var combat_seed := Dice.begin_combat(forced_seed)
		Log.info("combat", "Combate iniciado (seed %d, modo %s)" % [combat_seed, network_mode])
	units.clear()
	_hp_seen.clear()
	_crit_next.clear()
	_shown_cells.clear()
	_walks.clear()
	_end_action = Callable()
	_ai_pending = false
	log_lines.clear()
	_shared_log.clear()
	_net_over = false
	_client_can_act = false
	terrain_heights.clear()
	terrain_obstacles.clear()
	trees.clear()
	## Banco, fuga, ações bônus e bolsa de cada lado começam zerados.
	state.reset_sides()
	_client_notice = []
	_notice_text = ""
	## No solo só o lado do jogador tem aluno; em rede, o de cada lado.
	if network_mode == "local":
		state.student = student
	else:
		for side in 2:
			state.side_state(side).student = team_students[side]
	state.student_action_available.clear()
	_net_swap = []
	_net_window = {}
	_shown_window = -1
	_answered_window = -1
	_net_clock = {}
	_sent_clock = []
	_seen_timeout = 0
	_warned_turn = -1
	_time_up_left = 0.0
	_apply_reaction_time()
	## O relógio do turno é do host (Story 9.13); o cliente só mostra.
	controller.turn_time_limit = BalanceConfig.current().pvp_turn_sec if network_mode == "host" else 0.0
	controller.swap_time_limit = BalanceConfig.current().pvp_forced_swap_sec if network_mode == "host" else 0.0
	state.wild_fight = wild_fight
	state.items_allowed = items_allowed
	## Repertório travado durante a luta (Story 2.6, FR20): as ativas não mudam.
	if network_mode == "local" and state.student != null:
		_locked_student = state.student
		_locked_student.lock_repertoire(self)

	if network_mode == "local":
		CombatArena.generate_shape(state)
	else:
		CombatArena.generate_seeded(state, arena_seed)

	_build_ui()

	## No PvP só entra uma de cada lado, e o cliente nem recebe o time todo do
	## host: a célula inicial não pode depender do tamanho do time.
	var player_spawns := CombatArena.spawn_positions(state, 0, player_creatures.size() if network_mode == "local" else 1)
	var enemy_spawns := CombatArena.spawn_positions(state, grid_size.x - 1, enemy_creatures.size() if network_mode == "local" else 1)

	## Camera comeca focada na primeira unidade do jogador, com o zoom
	## inicial ja' ajustado pro tamanho da arena (ver _apply_fit_zoom) — uma
	## arena pequena numa tela grande fica pequena/perdida no meio de tanto
	## espaco vazio sem isso, ja' que a janela da camera agora e' sempre a
	## tela inteira (ver _build_ui).
	var own_spawns := enemy_spawns if local_side == TEAM_ENEMY else player_spawns
	_camera_focus_pos = own_spawns[0] if not own_spawns.is_empty() else Vector2i(grid_size.x / 2, grid_size.y / 2)
	_apply_fit_zoom()
	_apply_camera_offset()

	if network_mode == "local":
		## A bolsa do solo é a própria lista do inventário.
		if GameState.player != null and GameState.player.inventory != null:
			state.side_state(TEAM_PLAYER).bag = GameState.player.inventory.healing_items
		## So' 1 criatura sua luta por vez agora — as outras ficam de fora
		## (ver player_bench) ate' voce trocar pela bolsa (ver
		## _on_combat_swap_requested/CombatController._handle_swap).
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
		for i in enemy_creatures.size():
			_add_unit(enemy_creatures[i], TEAM_ENEMY, enemy_spawns[i])
	else:
		## PvP: a primeira criatura viva de cada lado em campo, na ordem host
		## (lado 0) e cliente (lado 1) nos dois processos; o resto no banco.
		_add_net_side(TEAM_PLAYER, player_creatures, player_spawns[0])
		_add_net_side(TEAM_ENEMY, enemy_creatures, enemy_spawns[0])
		for u in units:
			if _is_own(u):
				_hud_tracked_unit = u
		_setup_net()

	## A Vida de partida de cada um, para os números mostrarem só o que mudar.
	_flush_hp()
	## De novo, agora com as unidades em campo: o quadro inicial mostra a luta.
	_apply_fit_zoom()
	_apply_camera_offset()

	if network_mode == "client":
		## O cliente nunca decide nada (sem dado, sem iniciativa): monta a arena
		## e as unidades e espera o primeiro estado do host.
		_refresh_grid_ui()
		return

	if network_mode == "local":
		CombatArena.generate_terrain(state, player_spawns + enemy_spawns)
	_roll_initiative()
	turn_index = -1
	round_number = 1
	_awaiting_forced_swap = false
	for u in units:
		u.dodges_remaining = u.effective_max_dodges()
		u.is_defending = false
	## Rodada 1: acende a ação do aluno (as próximas vêm do start_new_round).
	controller.begin_first_round()
	## Story 5.4: a rival muda de lado antes do primeiro turno.
	controller.apply_rivalry()
	controller.start_next_turn()


## PvP e Provação têm música própria; o resto é a de combate.
func music_context() -> StringName:
	if network_mode != "local":
		return &"pvp"
	return &"provacao" if arena_place in [&"provacao", &"confronto"] else &"combate"


func _add_unit(creature: CreatureData, team: int, pos: Vector2i) -> void:
	var u := CombatUnit.new()
	u.creature = creature
	u.team = team
	u.grid_pos = pos
	units.append(u)


func _add_net_side(team: int, creatures: Array[CreatureData], pos: Vector2i) -> void:
	var side := state.side_state(team)
	var lead := _first_living_creature(creatures)
	for i in creatures.size():
		side.roster[i] = creatures[i]
		if creatures[i] != lead:
			side.bench.append(creatures[i])
	side.creatures_used[lead] = true
	side.bag.assign(team_items[team])
	if network_mode == "client" and team != local_side:
		side.hidden_reserves = rival_reserves
	_add_unit(lead, team, pos)


## Liga a ponte de rede desta luta: o host recebe pedidos e manda estado e
## rolagens; o cliente só espelha.
func _setup_net() -> void:
	net_bridge = NetBridgeScript.new()
	net_bridge.name = "NetBridge"
	net_bridge.remote_peer_id = remote_peer_id
	add_child(net_bridge)
	if network_mode == "host":
		net_bridge.request_received.connect(_on_net_request)
		events.roll_made.connect(func(roll: Dictionary) -> void: net_bridge.send_roll(NetBridgeScript.pack_roll(roll, state)))
		events.state_changed.connect(_push_state)
	else:
		net_bridge.state_received.connect(_on_net_state)
		net_bridge.mark_received.connect(_apply_mark)
		net_bridge.clock_received.connect(_apply_clock)
		net_bridge.roll_received.connect(func(data: Dictionary) -> void: events.roll_made.emit(NetBridgeScript.unpack_roll(data, state)))

static func _first_living_creature(creatures: Array[CreatureData]) -> CreatureData:
	for c in creatures:
		if c.is_alive():
			return c
	return null

func _build_ui() -> void:
	## Preto acinzentado, simples — o xadrez do grid (ver _refresh_grid_ui)
	## fica bem mais claro em compensacao, pra continuar contrastado.
	var background := ColorRect.new()
	background.color = T.NIGHT_900
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	## Fundo em -2 e tabuleiro em -1: o ícone com crista ou cauda sobe um nível
	## (z 0) sem passar por cima dos menus e painéis, que vêm depois na árvore.
	background.z_index = -2
	add_child(background)

	## Ambiente de luz (addon Lit, ver addons/lit) proprio do combate — mais
	## escuro/dramatico que o do overworld. Um LitCanvasModulate novo por
	## combate (a UI inteira e' reconstruida a cada start_combat()) e' liberado
	## junto com o resto quando o combate termina; main.gd:_restore_overworld_ambient()
	## reaplica a escuridao do overworld nesse momento (o Lit nao restaura
	## sozinho o global shader param de quem ja nao esta' mais na arvore).
	var lit_ambient := LitCanvasModulate.new()
	lit_ambient.color = ARENA_AMBIENT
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
	## continuar legivel (ver as variações Hud do tema e a barra de acao em si).
	var viewport_w := screen_size.x
	var viewport_h := screen_size.y
	_viewport_size = Vector2(viewport_w, viewport_h)

	var grid_origin_screen := (screen_size - _viewport_size) / 2.0

	grid_viewport = Control.new()
	grid_viewport.position = grid_origin_screen
	grid_viewport.custom_minimum_size = _viewport_size
	grid_viewport.clip_contents = true
	grid_viewport.z_index = -1
	grid_viewport.gui_input.connect(_on_free_click)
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
	scenery = ArenaScenery.new()
	scenery.build(grid_container, arena_place, valid_cells, grid_size, _grid_origin)

	var empty_style := StyleBoxEmpty.new()
	## De trás para a frente: o que é alto numa célula não é pintado por cima
	## pelo destaque das células atrás.
	var ordered := valid_cells.keys()
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x + a.y < b.x + b.y or (a.x + a.y == b.x + b.y and a.x < b.x))
	for pos in ordered:
		var center := _iso_cell_center(pos)

		var polygon := Polygon2D.new()
		polygon.polygon = _diamond_points(ISO_TILE_W / 2.0, ISO_TILE_H / 2.0)
		polygon.position = center
		polygon.material = LitReceiver.shared_material()
		grid_container.add_child(polygon)
		cell_polygons[pos] = polygon

		## Icone da unidade sem arte (ver _marker_shape_points),
		## por cima do losango. Comeca escondido; _refresh_grid_ui decide forma/
		## cor/visibilidade a cada atualizacao, conforme o que estiver na celula.
		var marker := Polygon2D.new()
		marker.position = center
		marker.material = LitReceiver.shared_material()
		marker.visible = false
		grid_container.add_child(marker)
		cell_markers[pos] = marker

		## Base da ajudante (Story 5.4): um losango por baixo do ícone, que muda a
		## silhueta sem cobrir a crista nem a cauda.
		var ally_base := Polygon2D.new()
		ally_base.name = "AllyBase"
		ally_base.polygon = _ally_base_points()
		ally_base.material = LitReceiver.shared_material()
		ally_base.show_behind_parent = true
		ally_base.visible = false
		marker.add_child(ally_base)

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
		button.mouse_entered.connect(_on_cell_hovered.bind(pos))
		grid_container.add_child(button)
		cell_buttons[pos] = button

	_focus_mark = Line2D.new()
	_focus_mark.name = "FocusMark"
	var outline := _diamond_points(ISO_TILE_W / 2.0, ISO_TILE_H / 2.0)
	outline.append(outline[0])
	_focus_mark.points = outline
	_focus_mark.width = 2.0
	_focus_mark.default_color = T.STAR_GOLD
	_focus_mark.z_index = 2
	_focus_mark.visible = false
	grid_container.add_child(_focus_mark)

	## Antes da HUD e acima das unidades.
	_marks = FloatingMarks.new()
	_marks.z_index = 2
	_marks.locate = _mark_anchor
	_marks.blocked = func() -> Array: return _popup_zones({})["hud"]
	add_child(_marks)

	_build_hud(screen_size)

	## --- Canto inferior-direito: painel do aluno (Story 2.3, UX-DR7).
	_student_panel = null
	if _my_student() != null:
		_student_panel = StudentPanel.new()
		_anchor(_student_panel, 1.0, 1.0)
		_student_panel.offset_left = -T.SAFE_MARGIN
		_student_panel.offset_right = -T.SAFE_MARGIN
		_student_panel.offset_top = -T.SAFE_MARGIN
		_student_panel.offset_bottom = -T.SAFE_MARGIN
		_student_panel.can_intervene = _intervene_open
		_student_panel.theme = AccessState.narrow_theme
		add_child(_student_panel)
		_keep_tight(_student_panel)
		_student_panel.bind(_my_student())
		_student_panel.intervene_requested.connect(_open_student_menu)

		## Menu do Intervir: no miolo de baixo, no lugar do menu de ações.
		_student_menu = StudentActionMenu.new()
		_student_menu.list_max_height = HudLayout.STUDENT_MENU_LIST_HEIGHT
		_anchor(_student_menu, 0.0, 1.0)
		_student_menu.offset_left = HudLayout.center_left()
		_student_menu.offset_right = HudLayout.center_left() + HudLayout.center_width(screen_size)
		_student_menu.offset_top = -T.SAFE_MARGIN
		_student_menu.offset_bottom = -T.SAFE_MARGIN
		add_child(_student_menu)
		_keep_tight(_student_menu)
		_student_menu.action_chosen.connect(_on_student_action_chosen)
		_student_menu.closed.connect(_on_student_menu_closed)

		## Prompt de reação (Story 2.5): embaixo, no miolo (o menu de ações sai
		## com a janela aberta), sem cobrir os painéis nem escurecer a grade.
		## Camada 22: acima da HUD, abaixo do popup do dado.
		var reaction_layer := CanvasLayer.new()
		reaction_layer.layer = REACTION_PROMPT_LAYER
		add_child(reaction_layer)
		_reaction_prompt = ReactionPrompt.new()
		_reaction_prompt.theme = AccessState.narrow_theme
		_reaction_prompt.anchor_left = 0.5
		_reaction_prompt.anchor_right = 0.5
		_reaction_prompt.anchor_top = 1.0
		_reaction_prompt.anchor_bottom = 1.0
		_reaction_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_reaction_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_reaction_prompt.offset_top = -T.SAFE_MARGIN
		_reaction_prompt.offset_bottom = -T.SAFE_MARGIN
		_reaction_prompt.max_width = HudLayout.center_width(screen_size)
		## Só o cliente conta por conta própria; no solo e no host o tempo é o do
		## controlador.
		_reaction_prompt.auto_run = network_mode == "client"
		_reaction_prompt.warning_seconds = BalanceConfig.current().reaction_warning_sec
		reaction_layer.add_child(_reaction_prompt)
		_reaction_prompt.visibility_changed.connect(_on_reaction_visibility)
		_reaction_prompt.accepted.connect(_on_reaction_accepted)
		_reaction_prompt.declined.connect(_on_reaction_declined)
		_refresh_student_panel()

## As peças da HUD nas suas âncoras (UX-DR3): iniciativa e turno no alto ao
## centro, a minha criatura embaixo à esquerda, o inimigo no alto à direita, o
## menu no miolo de baixo e o log à esquerda.
func _build_hud(screen_size: Vector2) -> void:
	var m := float(T.SAFE_MARGIN)
	_wants_focus = _wants_focus or not Input.get_connected_joypads().is_empty()

	_initiative_bar = InitiativeBar.new()
	_initiative_bar.max_width = HudLayout.center_width(screen_size)
	_anchor(_initiative_bar, 0.5, 0.0)
	_initiative_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_initiative_bar.offset_top = m
	_initiative_bar.offset_bottom = m
	add_child(_initiative_bar)
	_initiative_bar.unit_focused.connect(_focus_unit)
	_initiative_bar.unit_unfocused.connect(_unfocus_unit)

	turn_label = Label.new()
	turn_label.theme_type_variation = UiTheme.LABEL_HUD
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	turn_label.visible = false
	turn_label.position = Vector2(HudLayout.center_left(), HudLayout.TURN_TOP)
	turn_label.size = Vector2(HudLayout.center_width(screen_size), 0)
	add_child(turn_label)

	_player_panel = CreaturePanel.new()
	_player_panel.name = "PlayerPanel"
	_anchor(_player_panel, 0.0, 1.0)
	_player_panel.offset_left = m
	_player_panel.offset_right = m
	_player_panel.offset_top = -m
	_player_panel.offset_bottom = -m
	_player_panel.visible = false
	add_child(_player_panel)
	_keep_tight(_player_panel)

	_enemy_panel = CreaturePanel.new()
	_enemy_panel.name = "EnemyPanel"
	_anchor(_enemy_panel, 1.0, 0.0)
	_enemy_panel.offset_left = -m
	_enemy_panel.offset_right = -m
	_enemy_panel.offset_top = m
	_enemy_panel.offset_bottom = m
	_enemy_panel.visible = false
	add_child(_enemy_panel)
	_keep_tight(_enemy_panel)

	## Em rede: quantas criaturas o adversário ainda tem, no pé do painel dele.
	_reserve_label = null
	if network_mode != "local":
		_reserve_label = _enemy_panel.footer
		_reserve_label.name = "RivalReserves"
		_reserve_label.visible = true

	## Linha de inspeção, logo acima do painel da minha criatura (cresce para cima).
	inspect_label = Label.new()
	inspect_label.theme_type_variation = UiTheme.LABEL_HUD_HINT
	_anchor(inspect_label, 0.0, 1.0)
	inspect_label.offset_left = m
	inspect_label.offset_right = m + HudLayout.SIDE_WIDTH
	inspect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspect_label.max_lines_visible = INSPECT_LINES
	inspect_label.text = _idle_hint()
	add_child(inspect_label)
	_keep_tight(inspect_label)
	_keys_row = InputGlyph.row([])
	_keys_row.name = "Keys"
	_anchor(_keys_row, 0.0, 1.0)
	_keys_row.offset_left = m
	_keys_row.offset_right = m
	add_child(_keys_row)
	_keep_tight(_keys_row)
	_refresh_keys_row()
	Controls.glyphs_changed.connect(_on_glyphs_changed)
	_player_panel.resized.connect(_place_inspect)
	_player_panel.visibility_changed.connect(_place_inspect)
	_place_inspect()

	_log_box = CombatLog.new()
	_log_box.position = Vector2(m, m)
	add_child(_log_box)
	## As colunas laterais têm largura fixa: no texto grande elas crescem só na
	## altura (Story 9.9). O miolo (turno, ações e dado) alarga também.
	for side: Control in [_player_panel, _enemy_panel, inspect_label, _keys_row, _log_box, turn_label]:
		side.theme = AccessState.narrow_theme
	_place_inspect()
	log_label = _log_box.messages
	_log_box.resized.connect(_place_inspect)
	_place_inspect()
	log_minimize_btn = _log_box.toggle
	log_minimize_btn.pressed.connect(_toggle_log)
	InputGlyph.attach(log_minimize_btn, &"combat_log")
	_log_box.show_rolls(_dice_popup.history)

	_actions = ActionMenu.new()
	_actions.name = "Actions"
	add_child(_actions)
	_actions.place(HudLayout.center_left(), HudLayout.center_width(screen_size))
	action_panel = _actions.context
	main_action_menu = _actions.options

	_build_clock()
	cursor = GridCursor.new(self)
	add_child(cursor)
	details_panel = DetailsPanel.new()
	add_child(details_panel)


func _build_clock() -> void:
	var layer := CanvasLayer.new()
	layer.layer = CLOCK_LAYER
	add_child(layer)
	turn_clock = null
	if network_mode != "local":
		turn_clock = TurnClock.new()
		turn_clock.name = "TurnClock"
		turn_clock.theme = AccessState.narrow_theme
		layer.add_child(turn_clock)
	_time_up = PanelContainer.new()
	_time_up.name = "TimeUp"
	_time_up.theme_type_variation = UiTheme.PANEL_REACTION
	_time_up.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_up.visible = false
	_anchor(_time_up, 0.5, 1.0)
	_time_up.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_time_up.offset_top = -TIME_UP_BOTTOM
	_time_up.offset_bottom = -TIME_UP_BOTTOM
	var label := Label.new()
	label.theme_type_variation = UiTheme.LABEL_ACCENT
	_time_up.add_child(label)
	layer.add_child(_time_up)


static func _anchor(node: Control, x: float, y: float) -> void:
	node.anchor_left = x
	node.anchor_right = x
	node.anchor_top = y
	node.anchor_bottom = y
	if x == 1.0:
		node.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if y == 1.0:
		node.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Um Control não encolhe sozinho quando o conteúdo diminui: volta a altura a
## zero para o mínimo crescer de novo a partir da âncora.
func _keep_tight(node: Control) -> void:
	var tighten := func() -> void:
		if node.anchor_top == 1.0:
			node.offset_top = node.offset_bottom
		else:
			node.offset_bottom = node.offset_top
	node.minimum_size_changed.connect(tighten)
	tighten.call()


func _place_inspect() -> void:
	var above := float(T.SAFE_MARGIN)
	if _player_panel.visible:
		above += _player_panel.size.y + T.SPACE_2
	_keys_row.offset_bottom = -above
	_keys_row.offset_top = -above - _keys_row.get_combined_minimum_size().y
	above += _keys_row.get_combined_minimum_size().y
	inspect_label.offset_bottom = -above
	inspect_label.offset_top = -above
	if AccessState.text_size != AccessState.TextSize.NORMAL:
		inspect_label.max_lines_visible = _inspect_lines_that_fit(above)
		## O rótulo não encolhe sozinho quando o teto de linhas desce.
		inspect_label.update_minimum_size()
		inspect_label.offset_top = -above - inspect_label.get_combined_minimum_size().y


## Com o texto maior, quantas linhas cabem entre o log fechado e as teclas.
func _inspect_lines_that_fit(below: float) -> int:
	var top := T.SAFE_MARGIN + T.SPACE_2
	if _log_box != null:
		top += _log_box.get_combined_minimum_size().y
	var font := inspect_label.get_theme_font("font")
	var line := font.get_height(inspect_label.get_theme_font_size("font_size")) + inspect_label.get_theme_constant("line_spacing")
	var frame := inspect_label.get_theme_stylebox("normal").get_minimum_size().y
	var free := inspect_label.get_viewport_rect().size.y - below - top - frame
	return clampi(int(free / line), INSPECT_LINES_BIG, INSPECT_LINES)


## O aluno de quem joga nesta máquina (null sem aluno).
func _my_student() -> StudentData:
	return state.side_state(local_side).student


## Em rede: o host espera uma troca obrigatória ou a resposta de uma reação.
func _net_flow_blocked() -> bool:
	if network_mode == "client":
		return not _net_swap.is_empty() or not _net_window.is_empty()
	return controller.is_reaction_window_open() or not controller.pending_forced_swaps().is_empty()


## Dá para intervir agora? Em qualquer turno (inclusive o do outro lado), mas
## não com o combate pausado (troca obrigatória, janela de reação) nem com a
## luta acabada.
func _intervene_open() -> bool:
	if _awaiting_forced_swap or _combat_bag_open:
		return false
	if network_mode != "local":
		return not _net_over and not _net_flow_blocked()
	return controller.phase() != CombatController.Phase.FINISHED and controller.phase() != CombatController.Phase.REACTION_WINDOW

## Painel do aluno relê os recursos e a ação da rodada (barato: 3 Stat e um bool).
## O menu do Intervir fecha sozinho se intervir deixou de valer (luta acabou,
## troca obrigatória abriu, ação gasta); aberto, relê as opções (recurso,
## alvos, itens mudaram no meio do turno inimigo).
func _refresh_student_panel(_ctx: Dictionary = {}) -> void:
	if _student_panel == null:
		return
	_student_panel.refresh(state.student_action_ready(local_side))
	if _student_menu == null or not _student_menu.is_open():
		return
	if not _can_open_student_menu():
		_student_menu.close()
	else:
		_student_menu.update_options(_student_menu_options())


func _can_open_student_menu() -> bool:
	return _my_student() != null and state.student_action_ready(local_side) and _intervene_open()


## Intervir (Story 2.4, FR17): abre o menu com as 4 skills ativas, Atacar e os
## itens. A escolha vira comando student_action no _on_student_action_chosen.
func _open_student_menu() -> void:
	if _student_menu == null or not _can_open_student_menu():
		return
	_cancel_pending_for_student_menu()
	_actions.set_covered(true)
	_student_menu.open(_student_menu_options())


## Mira, movimento, prévia de área ou arrasto abertos viram estado velho
## depois da ação do aluno: o Intervir cancela tudo e volta o menu de ações.
func _cancel_pending_for_student_menu() -> void:
	var had_pending := pending_mode != ""
	pending_mode = ""
	pending_attack = null
	pending_ability = null
	_press_pos = INVALID_CELL
	_drag_mode = ""
	if had_pending:
		_refresh_grid_ui()
		if _is_local_player_turn():
			_show_action_menu()


## Opções do menu: texto (com custo e, se desabilitada, o motivo), se dá para
## usar agora, os alvos (inimigos vivos; o aluno está fora da grade e não tem
## alcance) e o que o comando precisa. Só lê o estado; a regra é do controlador.
func _student_menu_options() -> Array:
	var aluno := _my_student()
	var own := state.side_state(local_side)
	var options: Array = []
	var enemies := _student_enemy_targets()
	var ally := state.side_unit(local_side)
	var ally_ok := ally != null and ally.is_alive()
	var ids := aluno.active_skill_ids()
	for i in StudentData.ACTIVE_SKILL_SLOTS:
		if i >= ids.size():
			options.append({"id": &"", "text": tr("COMBAT.STUDENT.EMPTY_SLOT"), "enabled": false, "targets": []})
			continue
		var skill_id: StringName = ids[i]
		if not ContentDB.has_student_skill(skill_id):
			options.append(_student_option(skill_id, String(skill_id), "COMBAT.STUDENT.REASON_UNKNOWN", {}))
			continue
		var skill: StudentSkillData = ContentDB.student_skill(skill_id)
		var label := tr("COMBAT.STUDENT.OPTION").format({"name": tr(skill.name_key), "detail": _student_cost_text(skill)})
		var reason := ""
		if skill.kind == StudentSkillData.Kind.REACAO:
			reason = "COMBAT.STUDENT.REASON_REACTION"
		elif not CombatController.student_can_pay(aluno, skill):
			reason = "COMBAT.STUDENT.REASON_NO_RESOURCE"
		elif skill.effect == StudentSkillData.Effect.ATAQUE and enemies.is_empty():
			reason = "COMBAT.STUDENT.REASON_NO_TARGET"
		elif skill.effect == StudentSkillData.Effect.CURA_PERCENTUAL and not ally_ok:
			reason = "COMBAT.STUDENT.REASON_NO_ALLY"
		elif skill.effect == StudentSkillData.Effect.CURA_PERCENTUAL and CombatController.student_heal_target_full(ally):
			reason = "COMBAT.STUDENT.REASON_FULL_HP"
		elif skill.effect == StudentSkillData.Effect.AUXILIO:
			reason = controller.charm_block_reason()
		var option := _student_option(skill_id, label, reason, {"action": CombatController.STUDENT_SKILL, "skill_id": skill_id}, _student_resource_name(skill))
		if skill.effect == StudentSkillData.Effect.ATAQUE or skill.effect == StudentSkillData.Effect.AUXILIO:
			option["targets"] = enemies
		options.append(option)

	var attack_label := tr("COMBAT.STUDENT.OPTION").format({"name": tr("COMBAT.STUDENT.ATTACK"), "detail": tr("COMBAT.STUDENT.ATTACK_DETAIL")})
	var attack := _student_option(&"attack", attack_label, "" if not enemies.is_empty() else "COMBAT.STUDENT.REASON_NO_TARGET", {"action": CombatController.STUDENT_ATTACK})
	attack["targets"] = enemies
	options.append(attack)

	## No solo a bolsa do lado é a própria lista do inventário.
	for stack: ItemStackData in own.bag:
		if stack == null or stack.item == null or stack.quantity <= 0:
			continue
		var item_label := tr("COMBAT.STUDENT.OPTION").format({"name": Loc.t(stack.item.item_name), "detail": tr("COMBAT.STUDENT.ITEM_DETAIL").format({"qty": stack.quantity})})
		var reason := ""
		if not state.items_allowed:
			reason = "COMBAT.STUDENT.REASON_NO_ITEMS"
		elif own.bonus_actions <= 0:
			reason = "COMBAT.STUDENT.REASON_NO_BONUS"
		elif not ally_ok:
			reason = "COMBAT.STUDENT.REASON_NO_ALLY"
		options.append(_student_option(&"item", item_label, reason,
				{"action": CombatController.STUDENT_ITEM, "item": stack, "icon": ItemIcon.of(stack.item)}))
	return options


func _student_option(id: StringName, label: String, reason_key: String, command: Dictionary, resource_name: String = "") -> Dictionary:
	var option := {"id": id, "text": label, "enabled": reason_key == "", "targets": []}
	option.merge(command)
	if reason_key != "":
		var reason := tr(reason_key).format({"resource": resource_name})
		option["text"] = tr("COMBAT.STUDENT.DISABLED").format({"option": label, "reason": reason})
	return option


## Inimigos vivos como alvo do aluno: {name, value = índice em state.units}.
func _student_enemy_targets() -> Array:
	var targets: Array = []
	for u in state.units:
		if u.team != local_side and u.is_alive():
			targets.append({"name": Loc.t(u.creature.creature_name), "value": state.index_of(u)})
	return targets


func _student_resource_name(skill: StudentSkillData) -> String:
	match skill.cost_resource:
		StudentSkillData.CostResource.VIGOR:
			return tr("RESOURCE.VIGOR")
		StudentSkillData.CostResource.ENERGIA:
			var key := _my_student().energy_resource_key
			return tr(key) if key != "" else tr("RESOURCE.ENERGY")
	return ""


func _student_cost_text(skill: StudentSkillData) -> String:
	if skill.cost_resource == StudentSkillData.CostResource.NENHUM or skill.cost_amount <= 0:
		return tr("COMBAT.STUDENT.FREE")
	return tr("COMBAT.STUDENT.COST").format({"amount": skill.cost_amount, "resource": _student_resource_name(skill)})


## Escolha do menu -> comando do aluno pelo mesmo submit() de todo mundo. O
## controlador executa no próximo ponto de interrupção (agora, com nada
## resolvendo) e diz se gastou a ação; o painel relê. O cliente só pede.
func _on_student_action_chosen(option: Dictionary, target: int) -> void:
	if network_mode != "local" and _net_over:
		return
	_hurry_presentation()
	var extra := {}
	if option.has("skill_id"):
		extra["skill_id"] = option.skill_id
	if option.has("item"):
		extra["item"] = option.item
	if target >= 0:
		extra["target"] = target
	if network_mode == "client":
		var request := {"type": String(CombatController.STUDENT_ACTION), "action": String(option.get("action", &""))}
		if extra.has("skill_id"):
			request["skill_id"] = String(extra.skill_id)
		if extra.has("item"):
			request["item_id"] = String(extra.item.item.id)
		if extra.has("target"):
			request["target"] = extra.target
		net_bridge.send_request(request)
		return
	controller.submit(CombatController.student_command(local_side, option.get("action", &""), extra))
	_refresh_student_panel()
	## A ação que não aconteceu não passa a vez: o outro lado ainda lê o log.
	_push_state()


# --- Janela de reação (Story 2.5, FR18, UX-DR8) ---

func _reaction_prompt_open() -> bool:
	return _reaction_prompt != null and _reaction_prompt.is_open()


## O controlador pausou numa janela de reação: o resto da HUD escurece (a
## grade não), mira/menu do Intervir/barra de ações saem (voltam pelo
## turn_ready da continuação) e o prompt mostra as opções. Em rede o dono é
## quem vê o prompt; o outro só espera.
func _on_reaction_window_opened(ctx: Dictionary) -> void:
	_flush_hp()
	_dice_popup.jump_to_latest()
	if network_mode != "local":
		_apply_net_flow(NetBridgeScript.flow_of(controller, local_side))
		_push_state()
		return
	if _reaction_prompt == null:
		## Sem prompt (não deveria acontecer: só há janela com aluno) a luta
		## não pode travar: recusa.
		controller.submit(CombatController.reaction_command(ctx.side, &"", false))
		return
	_clear_for_window()
	_set_hud_dimmed(true)
	_open_reaction_prompt(_reaction_prompt_options(ctx.options, ctx.triggers.map(NetBridgeScript.trigger_data)))
	_reaction_prompt.show_time(ctx.get("left", 0.0), ctx.get("limit", 0.0))
	_refresh_student_panel()


## O cartão aparece com som: é um momento de botão (Story 9.13).
func _open_reaction_prompt(options: Array) -> void:
	_reaction_prompt.open(options)
	Sfx.play(&"amostra")


## Com os cartões na tela o dado vai para o alto, no lugar da linha do turno.
func _on_reaction_visibility() -> void:
	var open := _reaction_prompt_open()
	if _dice_popup != null:
		_dice_popup.set_compact(open)
	turn_label.visible = not open and current_unit != null
	## A criatura da vez sobe para o vão entre o dado e os cartões, e volta.
	if open and current_unit != null:
		if _pan_before_reaction == null:
			_pan_before_reaction = _pan_exact
		var zoom: float = grid_container.scale.x
		var at := grid_viewport.position + grid_container.position + _iso_cell_center(current_unit.grid_pos) * zoom
		_place_board(_pan_exact + (Vector2(_viewport_size.x / 2.0, HudLayout.REACTION_FOCUS_Y) - at))
	elif not open and _pan_before_reaction != null:
		_place_board(_pan_before_reaction)
		_pan_before_reaction = null


## Com a janela aberta saem o menu do Intervir, a mira e a barra de ações.
func _clear_for_window() -> void:
	_close_cursor_tools()
	if _student_menu != null and _student_menu.is_open():
		_student_menu.close()
	_cancel_pending_for_student_menu()
	pending_mode = ""
	_clear_menus()


func _on_reaction_window_closed() -> void:
	_close_reaction_prompt()
	_refresh_student_panel()


func _close_reaction_prompt() -> void:
	_set_hud_dimmed(false)
	if _reaction_prompt_open():
		_reaction_prompt.close()


## Resposta recusada pelo controlador não pode travar a luta (o prompt já
## fechou): aceitar recusado vira recusa; se nem a recusa vale, a janela já não
## está aberta e a HUD volta ao normal.
func _on_reaction_accepted(skill_id: StringName) -> void:
	_hurry_presentation()
	if network_mode != "local":
		_answer_net_reaction(skill_id, true)
	elif not controller.submit(CombatController.reaction_command(TEAM_PLAYER, skill_id, true)):
		_on_reaction_declined()


func _on_reaction_declined() -> void:
	_hurry_presentation()
	if network_mode != "local":
		_answer_net_reaction(&"", false)
	elif not controller.submit(CombatController.reaction_command(TEAM_PLAYER, &"", false)):
		_on_reaction_window_closed()


## A resposta em rede leva o número da janela que estava no prompt.
func _answer_net_reaction(skill_id: StringName, accept: bool) -> void:
	_set_hud_dimmed(false)
	if _net_over:
		return
	if network_mode == "client":
		_answered_window = _shown_window
		_show_waiting(tr("PVP.WAITING"))
		net_bridge.send_request({"type": String(CombatController.STUDENT_REACTION), "skill_id": String(skill_id),
				"accept": accept, "window": _shown_window})
		return
	controller.submit(CombatController.reaction_command(local_side, skill_id, accept, _shown_window))


## Opções do prompt: nome, custo, efeito e o motivo do gatilho, por chave.
## `triggers` = CombatNetBridge.trigger_data de cada opção.
func _reaction_prompt_options(ids: Array, triggers: Array) -> Array:
	var options: Array = []
	for i in ids.size():
		var skill_id := StringName(ids[i])
		var skill: StudentSkillData = ContentDB.student_skill(skill_id)
		var trigger: Dictionary = triggers[i] if i < triggers.size() else {}
		options.append({
			"skill_id": skill_id,
			"name": tr(skill.name_key),
			"cost": _student_cost_text(skill),
			"effect": _short_effect(skill),
			"reason": _reaction_reason_text(trigger),
		})
	return options


## Com tempo correndo não se lê a descrição inteira: vale a frase curta da skill
## (chave do efeito + "_SHORT"), ou o efeito completo se ela não existir.
func _short_effect(skill: StudentSkillData) -> String:
	var key := skill.effect_key + "_SHORT"
	var text := tr(key)
	return text if text != key else tr(skill.effect_key)


func _reaction_reason_text(trigger: Dictionary) -> String:
	var texts := {"enemy": trigger.get("enemy", ""), "attack": trigger.get("attack", "")}
	match StringName(trigger.get("trigger", "")):
		ReactionSystem.TRIGGER_ATTACK_MISSED:
			return tr("COMBAT.REACTION.REASON_MISSED").format(texts)
		ReactionSystem.TRIGGER_TECHNIQUE_USED:
			return tr("COMBAT.REACTION.REASON_TECHNIQUE").format(texts)
		ReactionSystem.TRIGGER_HIT_STREAK_2:
			return tr("COMBAT.REACTION.REASON_STREAK").format(texts)
	return ""


# --- Espera em rede: troca obrigatória e reação (Story 8.5) ---

## Põe a tela deste lado de acordo com o que o host espera (flow_of), igual no
## host e no cliente. Sem nada pendente, fecha o prompt e a bolsa obrigatória.
## Devolve true com o combate pausado.
func _apply_net_flow(flow: Dictionary) -> bool:
	var window: Dictionary = flow.get("window", {})
	var swap: Array = flow.get("swap", [])
	if window.is_empty() or window.side != local_side:
		_close_reaction_prompt()
	if not swap.has(local_side):
		_close_forced_bag()
	if window.is_empty() and swap.is_empty():
		_refresh_student_panel()
		return false
	_close_combat_bag()
	_clear_for_window()
	if not window.is_empty():
		if window.side != local_side:
			_show_waiting(tr("PVP.WAITING"))
		elif _reaction_prompt != null and window.id != _answered_window:
			if not _reaction_prompt_open() or window.id != _shown_window:
				_dice_popup.jump_to_latest()
				_shown_window = window.id
				_set_hud_dimmed(true)
				_open_reaction_prompt(_reaction_prompt_options(window.options, window.triggers))
			_reaction_prompt.show_time(window.left, window.limit)
	elif swap.has(local_side):
		_open_net_swap_bag()
	else:
		_show_waiting(tr("PVP.WAITING_SWAP"))
	_refresh_student_panel()
	return true


## A ação do aluno derrubou a criatura de quem não está na vez, ou o portão do
## turno parou (host).
func _on_forced_swap_needed() -> void:
	_apply_net_flow(NetBridgeScript.flow_of(controller, local_side))
	_push_state()


func _open_net_swap_bag() -> void:
	if is_instance_valid(_forced_bag) and not _forced_bag.is_queued_for_deletion():
		return
	var side := state.side_state(local_side)
	var unit := state.side_unit(local_side)
	var bag: CanvasLayer = bag_ui_scene.instantiate()
	bag.combat_mode = true
	bag.forced_swap = true
	bag.active_combat_creature = unit.creature
	bag.active_combat_unit = unit
	bag.bench_creatures = side.bench
	bag.creatures_out = side.creatures_out
	bag.combat_inventory = _net_inventory(side)
	bag.layer = 25
	add_child(bag)
	bag.creature_swap_requested.connect(_on_net_swap_chosen)
	bag.open()
	_forced_bag = bag
	_focus_first_button.call_deferred(bag)


## Quem joga no controle precisa de um foco de partida: a bolsa obrigatória não
## tem como ser fechada e reaberta.
func _focus_first_button(root_node: Node) -> void:
	if not is_instance_valid(root_node):
		return
	for button: Button in root_node.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus()
			return


func _on_net_swap_chosen(creature: CreatureData) -> void:
	var index := state.side_state(local_side).bench.find(creature)
	if _net_over or index < 0 or not state.is_eligible_substitute(creature, local_side):
		return
	_hurry_presentation()
	_close_forced_bag()
	if network_mode == "client":
		_show_waiting(tr("PVP.WAITING"))
		net_bridge.send_request({"type": String(CombatController.FORCED_SWAP), "bench_index": index})
		return
	controller.submit(CombatController.forced_swap_command(local_side, index))
	if not controller.pending_forced_swaps().is_empty():
		_apply_net_flow(NetBridgeScript.flow_of(controller, local_side))
	_push_state()


func _close_forced_bag() -> void:
	if is_instance_valid(_forced_bag) and not _forced_bag.is_queued_for_deletion():
		_forced_bag.close()


## HUD que escurece com a janela aberta; a grade (grid_viewport) fica de fora.
func _reaction_dimmed_nodes() -> Array[CanvasItem]:
	var nodes: Array[CanvasItem] = []
	for node: CanvasItem in [turn_label, turn_clock, _initiative_bar, _player_panel, _enemy_panel, inspect_label, log_label, log_minimize_btn, _actions, _student_panel]:
		if node != null:
			nodes.append(node)
	return nodes


## Guarda o modulate de cada nó ao escurecer e devolve o mesmo ao clarear.
func _set_hud_dimmed(dimmed: bool) -> void:
	if dimmed == not _hud_modulate_before_dim.is_empty():
		return
	for node in _reaction_dimmed_nodes():
		if dimmed:
			_hud_modulate_before_dim[node] = node.modulate
			node.modulate = node.modulate * REACTION_HUD_DIM
		elif _hud_modulate_before_dim.has(node):
			node.modulate = _hud_modulate_before_dim[node]
	if not dimmed:
		_hud_modulate_before_dim.clear()


## O passo da IA que chegou com o menu aberto (turno inimigo) volta agora.
func _on_student_menu_closed() -> void:
	_actions.set_covered(false)
	if not _ai_waiting_for_menu:
		return
	_ai_waiting_for_menu = false
	if controller.phase() == CombatController.Phase.AWAITING_COMMAND and current_unit != null and _is_ai_controlled(current_unit):
		_run_ai_turn()

## Guarda se o jogador está no teclado/controle ou no mouse (foco dos menus).
func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_wants_focus = true
	elif event is InputEventMouseButton and event.is_pressed():
		_wants_focus = false
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= Controls.STICK_THRESHOLD:
		_wants_focus = true
	## Confirmar adianta a espera (Story 9.12) e morre aqui: o mesmo toque não
	## aperta o menu que aparecer depois. Com um botão em foco, o cursor ligado ou
	## outra tela aberta, o confirmar é deles.
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_action_pressed("ui_accept") \
			and not event.is_echo() and not cursor_blocked() and not (cursor != null and cursor.active) \
			and not _button_has_focus() and skip_wait():
		get_viewport().set_input_as_handled()


func _button_has_focus() -> bool:
	var owner_focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return owner_focus is BaseButton and not owner_focus is IsoCellButton and owner_focus.is_visible_in_tree()


## Clique em área livre do tabuleiro (ou na tela do fim da luta).
func _on_free_click(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		skip_wait()


## Intervir (ação student_intervene) só repassa ao painel, que só avisa com a
## ação livre e com _intervene_open(). Log (combat_log), voltar do menu e levar o
## foco ao menu de ações (Tab ou A, sem nada em foco).
func _unhandled_input(event: InputEvent) -> void:
	if _reaction_prompt_open() or _actions == null:
		return
	if event.is_action_pressed("combat_details"):
		if not can_use_cursor():
			return
		open_details()
	elif event.is_action_pressed("student_intervene"):
		if _student_panel == null:
			return
		cursor.leave(false)
		_student_panel.request_intervene()
	elif event.is_action_pressed("combat_log"):
		if _combat_bag_open:
			return
		cursor.leave(false)
		_toggle_log()
	elif event.is_action_pressed("ui_cancel"):
		if _log_box.is_open():
			_toggle_log()
		elif _menu_back.is_valid() and not _actions.buttons().is_empty():
			_menu_back.call()
		elif _hud_has_focus():
			get_viewport().gui_release_focus()
		else:
			return
	elif (event.is_action_pressed("ui_focus_next") or (event is InputEventJoypadButton and event.is_action_pressed("ui_accept"))) \
			and not _hud_has_focus() and not _actions.buttons().is_empty():
		_actions.focus_first()
	else:
		return
	get_viewport().set_input_as_handled()


func _hud_has_focus() -> bool:
	if not is_inside_tree():
		return false
	var owner_focus := get_viewport().gui_get_focus_owner()
	if owner_focus == null or _actions == null:
		return false
	for part: Control in [_actions, _initiative_bar, _log_box]:
		if part.is_ancestor_of(owner_focus):
			return true
	return false


## Desloca grid_container dentro de grid_viewport (janela fixa, clip_contents
## ligado) pra manter _camera_focus_pos centralizado — a "camera" do
## tabuleiro quando ele e' maior que a janela visivel (ate' 20x20, ver
## BalanceConfig.arena_max_width/height). Chamada no fim de start_combat(), quando ja'
## sabemos onde a unidade do jogador nasceu.
## Repassa as mensagens ao log; recolhido ele mostra só o fim delas.
func _show_log_text() -> void:
	if _log_box != null:
		_log_box.show_messages(log_lines)


## Aberto, o log desce até o painel da minha criatura e cobre a inspeção.
func _toggle_log() -> void:
	var open := not _log_box.is_open()
	if open:
		var bottom := float(T.SAFE_MARGIN) + (_player_panel.size.y if _player_panel.visible else 0.0)
		_log_box.open_height = maxf(60.0, get_viewport().get_visible_rect().size.y - bottom - T.SAFE_MARGIN - 36.0)
	_log_box.set_open(open)
	inspect_label.visible = not open
	_keys_row.visible = not open
	_show_log_text()


## Mira, mouse, iniciativa ou golpe num inimigo: o painel do alto passa a ser o
## dele e a célula ganha o contorno.
func _focus_unit(unit: CombatUnit) -> void:
	if unit == null:
		return
	if unit.team != local_side:
		_enemy_focus = unit
		_refresh_enemy_panel()
	_focus_mark.position = _iso_cell_center(unit.grid_pos)
	_focus_mark.visible = true


func _unfocus_unit() -> void:
	_focus_mark.visible = false


func _on_cell_hovered(pos: Vector2i) -> void:
	var unit := _unit_at(pos)
	if unit != null and unit.team != local_side:
		_enemy_focus = unit
		_refresh_enemy_panel()


## [ASSUMPTION da 9.5] Com vários inimigos o painel mostra o que está em foco,
## senão o da vez, senão o primeiro de pé.
func _shown_enemy() -> CombatUnit:
	if _enemy_focus != null and state.units.has(_enemy_focus) and _enemy_focus.team != local_side:
		return _enemy_focus
	if current_unit != null and current_unit.team != local_side:
		return current_unit
	var fallen: CombatUnit = null
	for unit in state.units:
		if unit.team == local_side:
			continue
		if unit.is_alive():
			return unit
		fallen = unit
	return fallen


func _refresh_enemy_panel() -> void:
	_enemy_panel.show_unit(_shown_enemy())


## Só lê o estado. O cliente não recebe a ordem de iniciativa: mostra quem joga
## primeiro na frente.
func _refresh_hud() -> void:
	if _actions == null:
		return
	var order: Array[CombatUnit] = turn_order.duplicate()
	if order.is_empty():
		if current_unit != null:
			order.append(current_unit)
		for unit in units:
			if unit != current_unit:
				order.append(unit)
	_initiative_bar.show_units(order, current_unit, local_side)
	_player_panel.show_unit(_hud_tracked_unit)
	_refresh_enemy_panel()


## Zoom inicial de cada combate: encaixa o tabuleiro inteiro na janela (que
## agora e' sempre a tela cheia — ver _build_ui) e aproxima mais um pouco (90%
## da folga exata, pra' sobrar uma margem). Sem isso uma arena pequena numa
## tela grande apareceria minuscula no meio de muito espaco vazio. Chamado
## uma vez por combate, antes do primeiro _apply_camera_offset(); depois
## disso o jogador pode zoomar livremente por conta propria (ver _zoom_camera).
func _apply_fit_zoom() -> void:
	if grid_container == null or _iso_grid_width <= 0.0 or _iso_grid_height <= 0.0:
		return
	## O maior nível em que a arena inteira cabe. Arena um pouco maior que a tela
	## entra em 1x se as unidades couberem, para os sprites não ficarem miúdos.
	var fit := minf(_viewport_size.x / _iso_grid_width, _viewport_size.y / _iso_grid_height)
	var chosen := MIN_ZOOM
	for level in ZOOM_LEVELS:
		if level <= fit:
			chosen = level
	if chosen < 1.0 and _fight_fits(1.0):
		chosen = 1.0
	_set_board_zoom(chosen)


## Retângulo dos centros das unidades vivas, em pixels do tabuleiro sem zoom.
func _fight_rect() -> Rect2:
	var rect := Rect2()
	var first := true
	for unit in units:
		if not unit.is_alive():
			continue
		var center := _iso_cell_center(unit.grid_pos)
		rect = Rect2(center, Vector2.ZERO) if first else rect.expand(center)
		first = false
	return rect


func _fight_fits(zoom: float) -> bool:
	var size := _fight_rect().size * zoom + FIGHT_MARGIN
	return not units.is_empty() and size.x <= _viewport_size.x and size.y <= _viewport_size.y


func _board_zoom() -> float:
	return grid_container.scale.x


func _set_board_zoom(value: float) -> void:
	grid_container.scale = Vector2.ONE * clamp_zoom(value)


func _apply_camera_offset() -> void:
	if grid_container == null:
		return
	var zoom: float = grid_container.scale.x
	## Cabendo todo mundo, o quadro é a luta; senão, a unidade em foco.
	var focus_center := _iso_cell_center(_camera_focus_pos) * zoom
	if _fight_fits(zoom):
		focus_center = _fight_rect().get_center() * zoom
	var raw := _viewport_size / 2.0 - focus_center
	if _fight_fits(zoom):
		raw += HudLayout.FOCUS_SHIFT
	_place_board(Vector2(
		_axis_offset(raw.x, _viewport_size.x, _iso_grid_width * zoom),
		_axis_offset(raw.y, _viewport_size.y, _iso_grid_height * zoom, CAMERA_SLACK_Y),
	))
	_keep_clear_of_hud(_camera_focus_pos)


## Se a criatura da célula ficaria embaixo de um painel, traz o tabuleiro para
## ela cair no miolo livre (mesmo passando da folga da beirada).
func _keep_clear_of_hud(pos: Vector2i) -> void:
	if _actions == null or _unit_at(pos) == null:
		return
	var zoom: float = grid_container.scale.x
	var at := grid_viewport.position + grid_container.position + _iso_cell_center(pos) * zoom
	var body := Rect2(at - Vector2(16, 24) * zoom, Vector2(32, 32) * zoom)
	for zone in HudLayout.obstacles(_viewport_size, _my_student() != null):
		if zone.intersects(body):
			_place_board(_pan_exact + (_viewport_size / 2.0 + HudLayout.FOCUS_SHIFT - at))
			return


## A câmera só anda em pixel inteiro; a posição exata fica guardada para o
## arrasto lento não se perder no arredondamento.
func _place_board(exact: Vector2) -> void:
	_pan_exact = exact
	grid_container.position = exact.round()

## Se o conteudo cabe inteiro na janela, so' centraliza (independe do foco —
## e' o mesmo resultado visual de antes da camera existir). Senao, usa o
## deslocamento pedido (raw) mas travado pra' janela nunca mostrar area vazia
## alem da borda do tabuleiro.
func _axis_offset(raw: float, viewport: float, content: float, slack := 0.0) -> float:
	if content <= viewport:
		return (viewport - content) / 2.0
	return clampf(raw, viewport - content - slack, slack)

const CAMERA_PAN_SPEED := 270.0  ## pixels/segundo, teclas de seta/WASD (ui_left/right/up/down)

## So' importa pra' saber se um ARRASTO NA PROPRIA UNIDADE pode virar
## movimento (ver _start_press) — olhar/zoomar/arrastar a camera funciona
## sempre, em qualquer turno (ver _process/_on_cell_raw_input).
func _is_local_player_turn() -> bool:
	if current_unit == null or not _is_own(current_unit):
		return false
	return network_mode != "client" or _client_can_act

## Câmera: o analógico direito ou WASD (sem o cursor ligado) e, sem foco na HUD,
## também as setas; gatilhos (ou + e -) andam um nível de zoom. Não depende de
## turno. O arrasto do mouse (ver _on_cell_raw_input) faz a mesma coisa.
func _process(delta: float) -> void:
	_tick_presentation(delta)
	_tick_clocks(delta)
	## Sem o que dizer (no controle, nada inspecionado), a caixa da inspeção some.
	if inspect_label != null:
		inspect_label.self_modulate.a = 0.0 if inspect_label.text.is_empty() else 1.0
	if grid_container == null or cursor_blocked():
		return
	var zoom_steps := 0
	if Input.is_action_just_pressed("zoom_in"):
		zoom_steps += 1
	if Input.is_action_just_pressed("zoom_out"):
		zoom_steps -= 1
	if zoom_steps != 0:
		zoom_by(zoom_steps)
	var pan := Vector2.ZERO
	## Com o cursor no teclado, WASD é dele; o analógico direito segue livre.
	if not cursor.active or Controls.is_pad():
		pan = -Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	## Story 9.5: com o foco na HUD (menu, iniciativa, log), as setas são dela.
	if pan == Vector2.ZERO and not cursor.active and not _hud_has_focus():
		pan = -Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if pan == Vector2.ZERO:
		return
	_pan_camera(pan.limit_length(1.0) * CAMERA_PAN_SPEED * delta)


## Zoom sem mouse: em volta do cursor, ou do meio da tela.
func zoom_by(steps: int) -> void:
	var anchor := _viewport_size / 2.0
	if cursor.active:
		anchor = grid_container.position + _iso_cell_center(cursor.cell) * grid_container.scale.x
	_zoom_camera(steps, anchor)


# --- Tempo para agir e reagir (Story 9.13) ---

## Quem conta: no solo e no host o controlador; o cliente só repete a última
## mensagem do host. Na rede nada para o relógio: nem menu, nem o aviso do
## controle (Story 8.5).
func _tick_clocks(delta: float) -> void:
	if _time_up_left > 0.0:
		_time_up_left -= delta
		if _time_up_left <= 0.0:
			_time_up.visible = false
	match network_mode:
		"local":
			_tick_solo_reaction(delta)
		"host":
			if not _net_over:
				_tick_host_clocks(delta)
		"client":
			if not _net_over:
				_tick_client_clock(delta)
	_refresh_turn_clock()


## No solo o tempo só anda com o botão à vista, sem resultado na frente e sem
## nada por cima.
func _tick_solo_reaction(delta: float) -> void:
	if not _reaction_prompt_open() or not controller.is_reaction_window_open():
		return
	if not _reaction_clock_blocked():
		controller.tick_reaction(delta)
	var info := controller.window_info()
	if not info.is_empty() and _reaction_prompt_open():
		_reaction_prompt.show_time(info.left, info.limit)


func _reaction_clock_blocked() -> bool:
	return get_tree().paused or not _app_focused or is_presenting() or _combat_bag_open \
			or is_instance_valid(_forced_bag) or is_instance_valid(level_up_banner) \
			or (_student_menu != null and _student_menu.is_open()) \
			or get_tree().get_first_node_in_group(&"blocks_player_movement") != null


## "Tempo para reagir" (Opções): vale para a próxima janela do solo.
func _apply_reaction_time() -> void:
	var seconds := 0.0
	if network_mode == "local":
		match AccessState.reaction_time:
			AccessState.ReactionTime.NORMAL:
				seconds = BalanceConfig.current().reaction_solo_sec
			AccessState.ReactionTime.LONG:
				seconds = BalanceConfig.current().reaction_solo_long_sec
	controller.solo_reaction_time_limit = seconds


func _tick_host_clocks(delta: float) -> void:
	var swaps_before := _seen_swap_timeouts
	controller.tick_turn(delta)
	controller.tick_reaction(delta)
	var window := controller.window_info()
	if _reaction_prompt_open() and not window.is_empty() and window.side == local_side:
		_reaction_prompt.show_time(window.left, window.limit)
	## A escolha automática pode deixar só a do outro lado, ou fechar a minha.
	if _seen_swap_timeouts != swaps_before:
		_apply_net_flow(NetBridgeScript.flow_of(controller, local_side))
		_push_state()
	var clock: Dictionary = NetBridgeScript.flow_of(controller, NetBridgeScript.CLIENT_SIDE).clock
	## Uma mensagem por segundo e a cada parada ou retomada.
	var key := []
	if not clock.is_empty():
		key = [clock.turn, clock.running, ceili(clock.left), clock.swaps.keys(), clock.swaps.values().map(func(v: float) -> int: return ceili(v)),
				clock.expired.get("n", 0)]
	if key != _sent_clock:
		_sent_clock = key
		if net_bridge != null and not clock.is_empty():
			net_bridge.send_clock(clock)


## Entre uma mensagem e outra o relógio do cliente anda sozinho, só na tela.
func _tick_client_clock(delta: float) -> void:
	if _net_clock.is_empty():
		return
	var swaps: Dictionary = _net_clock.swaps
	for side: int in swaps:
		swaps[side] = maxf(0.0, swaps[side] - delta)
	if _net_clock.running:
		_net_clock.left = maxf(0.0, _net_clock.left - delta)


## Cliente: a mensagem do host manda. Um estouro novo avisa e, se foi o meu
## turno, fecha o que estava aberto.
func _apply_clock(data: Dictionary) -> void:
	if _net_over:
		return
	_net_clock = data.duplicate(true)
	var expired: Dictionary = data.get("expired", {})
	if expired.get("n", 0) <= _seen_timeout:
		return
	_seen_timeout = expired.n
	var kind: String = expired.get("kind", "")
	if kind == "":
		return
	_show_time_up("COMBAT.REACTION.TIME_UP" if kind == "reaction" else "COMBAT.TURN.TIME_UP")
	if kind == "turn" and expired.side == local_side:
		_close_turn_ui()


func _refresh_turn_clock() -> void:
	if turn_clock == null:
		return
	var clock := _net_clock if network_mode == "client" else controller.clock_info()
	turn_clock.visible = not clock.is_empty() and not _net_over and turn_label.visible
	if not turn_clock.visible:
		return
	var left: float = clock.left
	var limit: float = clock.limit
	var mine: bool = clock.side == local_side
	var swaps: Dictionary = clock.swaps
	if not swaps.is_empty():
		mine = swaps.has(local_side)
		left = swaps[local_side] if mine else swaps.values()[0]
		limit = BalanceConfig.current().pvp_forced_swap_sec
	var urgent := left <= BalanceConfig.current().pvp_turn_warning_sec
	turn_clock.show_time(left, limit, urgent)
	## Um toque sonoro por turno, só para quem precisa agir.
	if urgent and mine and _warned_turn != clock.turn:
		_warned_turn = clock.turn
		Sfx.play(&"amostra")
	turn_clock.reset_size()
	var over_bag := _combat_bag_open or is_instance_valid(_forced_bag)
	var right := HudLayout.center_left() + HudLayout.center_width(get_viewport().get_visible_rect().size)
	turn_clock.position = Vector2(right - turn_clock.size.x, CLOCK_TOP_OVER_BAG if over_bag else HudLayout.TURN_TOP)
	## O rótulo do turno cede a ponta ao relógio.
	var width := right - HudLayout.center_left() - turn_clock.size.x - T.SPACE_2
	if not is_equal_approx(turn_label.size.x, width):
		turn_label.size = Vector2(width, 0)


func _show_time_up(key: String) -> void:
	(_time_up.get_child(0) as Label).text = tr(key)
	_time_up.visible = true
	_time_up_left = Timing.banner_seconds(TIME_UP_SECONDS)


func time_up_text() -> String:
	return (_time_up.get_child(0) as Label).text if _time_up != null and _time_up.visible else ""


func _on_reaction_timed_out(side: int) -> void:
	if side == local_side:
		_show_time_up("COMBAT.REACTION.TIME_UP")


func _on_turn_timed_out(unit: CombatUnit) -> void:
	_show_time_up("COMBAT.TURN.TIME_UP")
	if _is_own(unit):
		_close_turn_ui()


func _on_forced_swap_timed_out(side: int) -> void:
	_seen_swap_timeouts += 1
	_show_time_up("COMBAT.TURN.TIME_UP")
	if side == local_side:
		_close_forced_bag()


## O turno estourou: menus, mira, arrasto, cursor da grade e bolsa somem.
func _close_turn_ui() -> void:
	_close_cursor_tools()
	_close_combat_bag()
	if _student_menu != null and _student_menu.is_open():
		_student_menu.close()
	pending_mode = ""
	pending_attack = null
	pending_ability = null
	_press_pos = INVALID_CELL
	_drag_mode = ""
	_unfocus_unit()
	_clear_menus()
	_menu_back = Callable()
	if is_inside_tree():
		get_viewport().gui_release_focus()
	_refresh_grid_ui()


# --- Cursor de célula e detalhes (Story 9.8) ---

## Outra coisa está no comando: menu do Intervir, reação (Story 2.5), mochila
## (Story 9.6), banner ou o painel de detalhes.
func cursor_blocked() -> bool:
	return grid_container == null or (_student_menu != null and _student_menu.is_open()) \
			or _reaction_prompt_open() or _combat_bag_open or is_instance_valid(_forced_bag) \
			or _awaiting_forced_swap or is_instance_valid(level_up_banner) \
			or (details_panel != null and details_panel.is_open())


func can_use_cursor() -> bool:
	return not cursor_blocked() and current_unit != null and not valid_cells.is_empty()


func cell_center(pos: Vector2i) -> Vector2:
	return _iso_cell_center(pos)


func cell_outline(shrink: float) -> PackedVector2Array:
	var outline := _diamond_points(ISO_TILE_W / 2.0 - shrink, ISO_TILE_H / 2.0 - shrink / 2.0)
	outline.append(outline[0])
	return outline


## O que o mouse faria ao passar por cima, e a câmera vai junto.
func on_cursor_moved(pos: Vector2i) -> void:
	var description := _cell_description(pos)
	inspect_label.text = description if description != "" else tr("COMBAT.HUD.INSPECT_EMPTY")
	_on_cell_hovered(pos)
	_refresh_keys_row()
	var zoom: float = grid_container.scale.x
	var at := grid_viewport.position + grid_container.position + _iso_cell_center(pos) * zoom
	var safe := Rect2(Vector2.ZERO, _viewport_size).grow_individual(-190, -70, -190, -130)
	if not safe.has_point(at):
		_pan_camera(at.clamp(safe.position, safe.end) - at)


func on_cursor_left(refocus: bool) -> void:
	_refresh_keys_row()
	inspect_label.text = _idle_hint()
	if refocus and _actions != null and not _actions.buttons().is_empty():
		_actions.focus_first()


## Confirmar na célula: o mesmo que clicar nela. Na própria criatura, na vez e
## com movimento sobrando, começa a andar (o que no mouse é arrastá-la).
func confirm_cursor(pos: Vector2i) -> void:
	if pending_mode == "" and current_unit != null and _unit_at(pos) == current_unit \
			and _is_local_player_turn() and current_unit.effective_movement() - movement_used_this_turn > 0:
		_enter_move_mode()
		return
	var mode := pending_mode
	if mode == "move" and current_unit != null and pos == current_unit.grid_pos:
		pending_mode = ""
		_refresh_grid_ui()
		_show_cell_inspection(pos)
		return
	_on_cell_pressed(pos)
	## Agiu: o cursor sai e o menu volta a mandar.
	if mode != "" and pending_mode != mode:
		cursor.leave()


## Voltar: primeiro desfaz a mira ou o movimento; depois sai do cursor.
func cancel_cursor() -> void:
	if pending_mode == "move":
		pending_mode = ""
		_refresh_grid_ui()
		on_cursor_moved(cursor.cell)
		return
	cursor.leave()


func _close_cursor_tools() -> void:
	if cursor != null:
		cursor.leave(false)
	if details_panel != null and details_panel.is_open():
		details_panel.close()


func open_details() -> void:
	cursor.leave(false)
	details_panel.show_text(details_text())


## A opção em foco, a célula do cursor e todas as criaturas com os seus efeitos.
func details_text() -> String:
	var parts: Array[String] = []
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null and focused.tooltip_text != "":
		parts.append(focused.tooltip_text)
	if cursor.cell != INVALID_CELL and _unit_at(cursor.cell) == null and _cell_description(cursor.cell) != "":
		parts.append(_cell_description(cursor.cell))
	for unit in units:
		if not unit.is_alive():
			continue
		var text := _cell_description(unit.grid_pos)
		if CreaturePanel.effect_texts(unit).is_empty():
			text += "\n" + tr("COMBAT.DETAILS.NO_EFFECTS")
		parts.append(text)
	return "\n\n".join(parts)


## A dica de quando nada foi inspecionado: fala de mouse só para quem o usa.
func _idle_hint() -> String:
	return "" if Controls.is_pad() else tr("COMBAT.HUD.INSPECT_HINT")


func _refresh_keys_row() -> void:
	if _keys_row == null:
		return
	if cursor != null and cursor.active:
		InputGlyph.fill(_keys_row, [&"ui_accept", tr("COMBAT.HUD.KEY_CONFIRM"), &"ui_cancel", tr("COMBAT.HUD.KEY_BACK")],
				UiTheme.LABEL_HUD_HINT)
	else:
		InputGlyph.fill(_keys_row, [&"combat_cursor", tr("COMBAT.HUD.KEY_CURSOR"), &"combat_details", tr("COMBAT.HUD.KEY_DETAILS")],
				UiTheme.LABEL_HUD_HINT)


func _on_glyphs_changed() -> void:
	if inspect_label.text == "" or inspect_label.text == tr("COMBAT.HUD.INSPECT_HINT"):
		inspect_label.text = _idle_hint()


## Desloca grid_container por conta propria (nao recalcula a partir de
## _camera_focus_pos, ao contrario de _apply_camera_offset) — trava cada
## eixo separado na borda do tabuleiro (ja' escalada pelo zoom atual), do
## mesmo jeito que _axis_offset faz pro foco automatico.
func _pan_camera(delta_vec: Vector2) -> void:
	var zoom: float = grid_container.scale.x
	var scaled_w := _iso_grid_width * zoom
	var scaled_h := _iso_grid_height * zoom
	if _pan_exact.round() != grid_container.position:
		_pan_exact = grid_container.position
	var new_pos := _pan_exact + delta_vec
	if scaled_w > _viewport_size.x:
		new_pos.x = clampf(new_pos.x, _viewport_size.x - scaled_w, 0.0)
	else:
		new_pos.x = grid_container.position.x
	if scaled_h > _viewport_size.y:
		new_pos.y = clampf(new_pos.y, _viewport_size.y - scaled_h - CAMERA_SLACK_Y, CAMERA_SLACK_Y)
	else:
		new_pos.y = grid_container.position.y
	_place_board(new_pos)

## Zoom (rodinha do mouse — ver _on_cell_raw_input), um nível por vez, mantendo
## o ponto embaixo do cursor fixo na tela, pra' sensacao de "aproximar daqui" em
## vez de sempre zoomar a partir do canto do tabuleiro. anchor e' a posicao do
## mouse em espaco local de grid_viewport (fixo, nao se move com pan/zoom).
func _zoom_camera(steps: int, anchor: Vector2) -> void:
	var old_zoom: float = grid_container.scale.x
	var index := ZOOM_LEVELS.find(clamp_zoom(old_zoom))
	var next: float = ZOOM_LEVELS[clampi(index + steps, 0, ZOOM_LEVELS.size() - 1)]
	if is_equal_approx(next, old_zoom):
		return
	var point_in_grid := (anchor - grid_container.position) / old_zoom
	_set_board_zoom(next)
	var new_pos := anchor - point_in_grid * next
	_place_board(Vector2(
		_axis_offset(new_pos.x, _viewport_size.x, _iso_grid_width * next),
		_axis_offset(new_pos.y, _viewport_size.y, _iso_grid_height * next, CAMERA_SLACK_Y),
	))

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
				## Sem mira aberta o clique na grade só olha: adianta a espera.
				if pending_mode == "":
					skip_wait()
				_start_press(pos)
			else:
				_finish_press()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(1, grid_viewport.get_local_mouse_position())
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(-1, grid_viewport.get_local_mouse_position())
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
## A criatura alfa (Story 7.1) é desenhada maior, ainda numa célula só.
const ALPHA_MARKER_SCALE := 1.45
const ALPHA_ART_SCALE := 1.5
## Cores da ajudante (Story 5.4): dourado, longe do azul e do vermelho.


## Losango mais largo que o ícone, meio por baixo dele, sem sair da célula.
func _ally_base_points() -> PackedVector2Array:
	var s := MARKER_SIZE
	return PackedVector2Array([Vector2(-s * 1.95, s * 0.75), Vector2(0, -s * 0.1), Vector2(s * 1.95, s * 0.75), Vector2(0, s * 1.45)])

## O quadrado da unidade, com o sexo na silhueta (Story 5.3): nada de texto nem
## só cor. Sem sexo, o quadrado de sempre.
func _unit_shape(unit: CombatUnit) -> String:
	if unit.creature.is_alpha:
		return "fin"
	match unit.creature.sex:
		CreatureData.Sex.MALE:
			return "crest"
		CreatureData.Sex.FEMALE:
			return "tail"
	return "square"


## Forma do icone da unidade sem arte (ver cell_markers/_refresh_grid_ui) —
## reforca a cor com uma silhueta tambem, pra dar pra distinguir sem depender so' de
## cor (util tambem pra daltonismo, ja que jogador/inimigo so' diferiam antes
## por azul vs vermelho).
func _marker_shape_points(shape: String) -> PackedVector2Array:
	var s := MARKER_SIZE
	match shape:
		"square":
			return PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s), Vector2(-s, s)])
		"crest":
			## Macho: o quadrado com uma crista de três pontas.
			return PackedVector2Array([Vector2(-s, s), Vector2(-s, -s), Vector2(-s * 1.15, -s * 2.0),
					Vector2(-s * 0.4, -s * 1.15), Vector2(0, -s * 2.4), Vector2(s * 0.4, -s * 1.15),
					Vector2(s * 1.15, -s * 2.0), Vector2(s, -s), Vector2(s, s)])
		"tail":
			## Fêmea: o quadrado com uma cauda que sobe em curva. Fica curta para
			## não entrar no quadrado da célula ao lado.
			return PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s * 0.1),
					Vector2(s * 1.3, -s * 0.1), Vector2(s * 1.45, -s), Vector2(s * 1.05, -s * 1.6),
					Vector2(s * 1.6, -s * 1.85), Vector2(s * 2.1, -s), Vector2(s * 1.95, s * 0.35),
					Vector2(s * 1.45, s * 0.8), Vector2(s, s * 0.75), Vector2(s, s), Vector2(-s, s)])
		"fin":
			## Alfa (Story 7.1): o corpo com a barbatana alta do tubarão.
			return PackedVector2Array([Vector2(-s, s), Vector2(-s, -s * 0.6), Vector2(-s * 0.55, -s),
					Vector2(-s * 0.2, -s), Vector2(s * 0.55, -s * 2.5), Vector2(s * 0.65, -s),
					Vector2(s, -s * 0.6), Vector2(s, s)])
	return PackedVector2Array()

## Linha que os dois lados leem (eventos da luta).
func _log(text: String) -> void:
	_shared_log.append(text)
	if _shared_log.size() > MAX_LOG_LINES:
		_shared_log.pop_front()
	_hint(text)

## Dica da tela de quem está jogando: não vai pela rede.
func _hint(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > MAX_LOG_LINES:
		log_lines.pop_front()
	_show_log_text()

func _roll_initiative() -> void:
	for u in units:
		var natural := Dice.roll(20)
		var sentidos := u.get_attribute(CombatAttributes.AttributeType.SENTIDOS)
		u.initiative = CombatRules.initiative(natural, sentidos)
		events.roll_made.emit({"kind": &"initiative", "actor": u, "target": null, "natural": natural, "terms": [{"label": &"SENTIDOS", "value": sentidos}], "total": u.initiative, "against": {}, "outcome": &"initiative"})
	turn_order.assign(CombatRules.sort_by_initiative(units, func(unit): return unit.initiative))

	var order_text := Loc.t("Ordem de turno: ")
	var parts: Array[String] = []
	for u in turn_order:
		parts.append("%s(%d)" % [Loc.t(u.creature.creature_name), u.initiative])
	_log(order_text + ", ".join(parts))


func _get_height(pos: Vector2i) -> int:
	return state.height_at(pos)

## Uma pedra/plato bloqueia? So arvores (em pe, caida, ou o tronco extra que
## uma arvore caida ocupa) bloqueiam movimento; pedras sao caminhaveis (e' o
## que da a vantagem de altura pra quem sobe nelas). Celulas fora da arena
## (cortadas de canto pela geracao procedural — ver valid_cells) tambem
## contam como bloqueadas, e' o unico lugar que precisou saber disso: IA,
## clique de movimento, empurrao de queda de arvore etc ja passam todos por
## aqui, entao a forma irregular da arena "so funciona" sem tocar em mais nada.
func _is_movement_blocked(pos: Vector2i) -> bool:
	return state.is_movement_blocked(pos)

## So conta diferenca de altura entre celulas coladas (adjacentes, distancia 1).
## -5 pra quem ataca de baixo pra cima, +5 pra quem ataca de cima pra baixo.
func _get_height_to_hit_modifier(attacker: CombatUnit, target: CombatUnit) -> int:
	return _height_to_hit_modifier_for_positions(attacker.grid_pos, target.grid_pos)

## Mesma regra acima, mas recebendo posicoes diretamente — usado tambem pra
## ataques contra arvores, que nao sao CombatUnit.
func _height_to_hit_modifier_for_positions(attacker_pos: Vector2i, target_pos: Vector2i) -> int:
	return state.height_to_hit_modifier_for_positions(attacker_pos, target_pos)

func _has_height_advantage(attacker: CombatUnit, target: CombatUnit) -> bool:
	return state.has_height_advantage(attacker, target)


func _is_valid_cell(pos: Vector2i) -> bool:
	return state.is_valid_cell(pos)

func _is_standing_tree(pos: Vector2i) -> bool:
	return state.is_standing_tree(pos)

## Barra de vida em texto (usada no tooltip ao passar o mouse sobre a arvore).
func _tree_health_bar_text(hp: int, max_hp: int) -> String:
	var filled: String = "▰".repeat(hp)
	var empty: String = "▱".repeat(max_hp - hp)
	return tr("COMBAT.CELL.TREE").format({"bar": filled + empty, "hp": hp, "max": max_hp})

## Descreve o que tem numa celula (criatura ou obstaculo) — usado tanto no
## tooltip nativo (hover) quanto em inspect_label (clique). String vazia
## pra celula vazia (nenhum tooltip, inspect mostra "celula vazia").
func _cell_description(pos: Vector2i) -> String:
	return _describe_cell(pos, _unit_at(pos))


## `occupant` vem de quem já sabe quem está na célula (o redesenho da grade).
func _describe_cell(pos: Vector2i, occupant: CombatUnit) -> String:
	if occupant != null:
		var lines: Array[String] = []
		lines.append("%s (%s)" % [Loc.t(occupant.creature.creature_name), _side_name(occupant)])
		lines.append(tr("COMBAT.CELL.HP").format({"current": occupant.creature.vida.current_value, "max": occupant.creature.vida.max_value}))
		var effects := CreaturePanel.effect_texts(occupant)
		if not effects.is_empty():
			lines.append(", ".join(effects))
		var height := _get_height(pos)
		if height > 0:
			lines.append(tr("COMBAT.CELL.HEIGHT").format({"n": height}))
		return "\n".join(lines)

	match terrain_obstacles.get(pos, ""):
		"pedra":
			return tr("COMBAT.CELL.ROCK").format({"n": _get_height(pos)})
		"arvore":
			if trees.has(pos) and trees[pos].fallen:
				return tr("COMBAT.CELL.TREE_FALLEN")
			var hp: int = trees[pos].hp
			var max_hp: int = trees[pos].max_hp
			return _tree_health_bar_text(hp, max_hp)
		"arvore_caida":
			return tr("COMBAT.CELL.TRUNK")
		_:
			return ""


## Portão do começo de turno (CombatController.turn_gate): troca obrigatória
## (só solo, checada antes de avançar a vez) e fim de luta.
func _turn_gate() -> StringName:
	if network_mode != "local":
		## Story 8.5: fim da partida antes; depois a troca obrigatória de cada
		## lado, que pausa o combate do host até a escolha.
		if _check_victory():
			return CombatController.GATE_FINISHED
		if not controller.pending_forced_swaps().is_empty():
			_on_forced_swap_needed()
			return CombatController.GATE_PAUSE
		return CombatController.GATE_CONTINUE
	if _awaiting_forced_swap:
		return CombatController.GATE_PAUSE
	if controller.needs_forced_swap():
		_open_forced_swap_bag()
		return CombatController.GATE_PAUSE
	if _check_victory():
		return CombatController.GATE_FINISHED
	return CombatController.GATE_CONTINUE

## Vez de `unit` escolher. No começo do turno: câmera, grade e menu (ou IA,
## ou espera). Depois de uma ação que não encerra o turno, só a IA continua.
## No host, todo pedido de comando também leva o estado ao cliente.
func _on_turn_ready(unit: CombatUnit, first: bool) -> void:
	_flush_hp()
	if network_mode != "local" and not _is_own(unit):
		_close_combat_bag()
	if not first:
		if _is_ai_controlled(unit):
			_run_ai_turn()
		elif _is_local_player_turn():
			## Mesmo com uma mira aberta: depois de trocar, usar item ou
			## desfazer, o menu e a mira voltam ao normal (como no protótipo).
			## O que o outro jogador faz na minha vez não apaga a minha mira nem
			## o meu submenu (Story 8.5).
			if not (_applying_remote and (pending_mode != "" or _has_menu_buttons())):
				_show_action_menu()
		elif network_mode != "local":
			_show_waiting_message()
		_push_state()
		return

	pending_mode = ""
	_enemy_focus = null
	_unfocus_unit()
	## Camera re-centraliza em quem esta comecando o turno agora (protagonista
	## incluido) — so' nesse momento, nao a cada refresh, pra' nao brigar com
	## o pan manual do jogador durante o proprio turno dele (ver _process).
	_camera_focus_pos = unit.grid_pos
	_apply_camera_offset()

	_refresh_grid_ui()

	if _is_ai_controlled(unit):
		controller.ai.begin_turn()
		_run_ai_turn()
	elif network_mode == "local" or _is_own(unit):
		_show_action_menu()
	else:
		_show_waiting_message()
	_push_state()

## Inimigo (e a ajudante) no solo. No PvP os dois lados são de jogadores.
func _has_menu_buttons() -> bool:
	return main_action_menu.get_children().any(func(c: Node) -> bool: return not c.is_queued_for_deletion())

func _is_ai_controlled(unit: CombatUnit) -> bool:
	return network_mode == "local" and (unit.team == TEAM_ENEMY or unit.is_helper)

## A criatura de quem joga nesta máquina (nunca a ajudante).
func _is_own(unit: CombatUnit) -> bool:
	return unit.team == local_side and not unit.is_helper

func _on_turn_ending(_unit: CombatUnit) -> void:
	if cursor != null:
		cursor.leave(false)
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()

## Liga a cena ao controlador (uma vez por luta) e registra os handlers de
## transição: a ação que ainda não saiu do combat.gd (fugir, Story 1.10).
func _connect_controller() -> void:
	if events.message_logged.is_connected(_log):
		return
	events.message_logged.connect(_log)
	## Popup do dado e log de rolagens (Story 1.6, camada 23).
	## Fica na raiz da árvore (não dentro do combate): a cena do combate é
	## liberada no mesmo quadro em que a luta acaba, e a rolagem decisiva
	## precisa continuar na tela até o popup sumir.
	_dice_popup = DicePopup.new()
	get_tree().root.add_child(_dice_popup)
	_dice_popup.avoid = _popup_zones
	_dice_popup.catch_up = network_mode != "local"
	events.roll_made.connect(_dice_popup.show_roll)
	## Depois do popup: a marca espera o dado desta rolagem.
	events.roll_made.connect(_on_roll_for_marks)
	events.hit_landed.connect(_on_hit_landed)
	events.attack_missed.connect(_on_attack_missed)
	events.command_resolved.connect(func(_cmd: Dictionary) -> void: _flush_hp())
	events.roll_made.connect(_on_roll_for_hud)
	events.roll_made.connect(func(roll: Dictionary) -> void: rumble.on_roll(roll, local_side))
	_dice_popup.history_changed.connect(_on_roll_history_changed)
	tree_exiting.connect(_dice_popup.release)
	events.state_changed.connect(_refresh_grid_ui)
	Access.changed.connect(_on_access_changed)
	controller.turn_ready.connect(_on_turn_ready)
	controller.turn_ending.connect(_on_turn_ending)
	controller.turn_gate = _turn_gate
	events.item_consumed.connect(_on_item_consumed)
	events.action_refused.connect(_on_action_refused)
	events.round_started.connect(_refresh_student_panel)
	controller.reaction_window_opened.connect(_on_reaction_window_opened)
	controller.reaction_window_closed.connect(_on_reaction_window_closed)
	controller.forced_swap_needed.connect(_on_forced_swap_needed)
	controller.reaction_timed_out.connect(_on_reaction_timed_out)
	controller.turn_timed_out.connect(_on_turn_timed_out)
	controller.forced_swap_timed_out.connect(_on_forced_swap_timed_out)

## Quem levou o golpe aparece no painel do alto, para a barra ser vista andando.
func _on_roll_for_hud(roll: Dictionary) -> void:
	var target := roll.get("target") as CombatUnit
	if _actions != null and target != null and target.team != local_side:
		_enemy_focus = target


func _on_roll_history_changed() -> void:
	if _log_box != null:
		_log_box.show_rolls(_dice_popup.history)


## Pilha de item vazia sai do inventário (o controlador só desconta). No PvP a
## bolsa é cópia: nada volta para o save.
func _on_item_consumed(stack: ItemStackData) -> void:
	if network_mode == "local" and stack.quantity <= 0:
		GameState.player.inventory.healing_items.erase(stack)

## Pedido de ação do jogador local: vira comando. No cliente vai ao host (que
## valida e passa pelo controlador dele); no solo/host vai direto ao submit.
func _request(type: StringName, extra: Dictionary = {}) -> void:
	if current_unit == null:
		return
	## Em rede, ninguém age na vez do outro, nem com um botão que sobrou.
	if network_mode != "local" and (_net_over or not _is_local_player_turn()):
		return
	if _notice_text != "" and inspect_label.text == _notice_text:
		inspect_label.text = _idle_hint()
	_hurry_presentation()
	if network_mode == "client":
		var action := {"type": String(type)}
		if extra.has("cell"):
			action["cell"] = [extra.cell.x, extra.cell.y]
		if extra.has("attack_index"):
			action["attack_index"] = extra.attack_index
		if extra.has("item_id"):
			action["item_id"] = String(extra.item_id)
		if extra.has("bench_index"):
			action["bench_index"] = extra.bench_index
		## O número do turno: um pedido que cruzou com o estouro não vale depois.
		if _net_clock.has("turn"):
			action["turn"] = _net_clock.turn
		## Um pedido por vez: o menu volta com a resposta do host.
		_client_can_act = false
		_clear_menus()
		_refresh_grid_ui()
		net_bridge.send_request(action)
		return
	if not controller.submit(CombatController.command(type, state.index_of(current_unit), extra)) and _is_local_player_turn():
		_show_action_menu()


func _clear_menus() -> void:
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()


## Na vez do outro jogador: sem menu, só o aviso.
func _show_waiting_message() -> void:
	_show_waiting(tr("COMBAT.HUD.WAITING").format({"name": Loc.t(current_unit.creature.creature_name)}))


func _show_waiting(text: String) -> void:
	_clear_menus()
	var lbl := Label.new()
	lbl.name = "Waiting"
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.theme_type_variation = UiTheme.LABEL_HUD_HINT
	lbl.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	action_panel.add_child(lbl)
	_menu_back = Callable()


## Host: pedido do cliente. Só vale na vez dele e passa pelo MESMO controlador
## do solo. O estado volta mesmo na recusa, para o cliente recuperar o menu.
func _on_net_request(raw: Variant) -> void:
	if _net_over:
		return
	if NetBridgeScript.is_stale(raw, controller.turn_serial):
		Log.warn("net", "Pedido de um turno que ja' acabou")
		_push_state()
		return
	var command := NetBridgeScript.sanitize_command(raw, state, NetBridgeScript.CLIENT_SIDE, controller.window_info())
	if command.is_empty():
		Log.warn("net", "Pedido do cliente recusado")
		_client_notice = ["PVP.ACTION_REFUSED", {}]
	else:
		_applying_remote = true
		controller.submit(command)
		_applying_remote = false
		## A escolha do cliente pode deixar só a minha, ou só a do outro.
		if command.type == CombatController.FORCED_SWAP and not controller.pending_forced_swaps().is_empty():
			_apply_net_flow(NetBridgeScript.flow_of(controller, local_side))
	_push_state()


func _push_state(winner: int = -1) -> void:
	if network_mode != "host" or net_bridge == null or _net_over:
		return
	var awaiting := controller.phase() == CombatController.Phase.AWAITING_COMMAND
	var snapshot := NetBridgeScript.serialize_state(state, _shared_log, awaiting, winner, NetBridgeScript.CLIENT_SIDE, _client_notice,
			NetBridgeScript.flow_of(controller, NetBridgeScript.CLIENT_SIDE))
	_client_notice = []
	net_bridge.send_state(snapshot)
	net_state_synced.emit(snapshot)


## Cliente: aplica o estado do host e redesenha, sem recalcular nada. O que
## está aberto (menu do Intervir, bolsa, mira, prompt) só fecha se a ação
## deixou de valer.
func _on_net_state(snapshot: Dictionary) -> void:
	if _net_over:
		return
	var previous := current_unit
	NetBridgeScript.apply_state(state, snapshot)
	log_lines.assign(snapshot.log)
	_show_log_text()
	net_state_synced.emit(snapshot)
	_net_swap = snapshot.swap
	_net_window = snapshot.window
	var last_turn: int = _net_clock.get("turn", -1)
	var clock: Dictionary = snapshot.get("clock", {})
	if not clock.is_empty():
		_apply_clock(clock)
	## Turno novo (a mesma criatura pode jogar duas vezes seguidas): a mira, o
	## arrasto e a bolsa do turno passado não valem.
	var new_turn: bool = last_turn >= 0 and clock.get("turn", last_turn) != last_turn
	if new_turn and previous != null and _is_own(previous):
		_close_combat_bag()
		_press_pos = INVALID_CELL
		_drag_mode = ""
	var winner: int = snapshot.winner
	var blocked := winner >= 0 or not _net_swap.is_empty() or not _net_window.is_empty()
	var mine := current_unit != null and _is_own(current_unit)
	## Estado do meio de uma resolução do host, na minha vez: o final vem logo,
	## e os menus ficam como estão.
	var transient: bool = not blocked and not snapshot.awaiting and mine
	var keep: bool = not blocked and mine and current_unit == previous and not new_turn and _client_can_act \
			and (pending_mode != "" or _has_menu_buttons())
	if not transient:
		_client_can_act = not blocked and snapshot.awaiting and mine
		if not keep:
			pending_mode = ""
			pending_attack = null
			pending_ability = null
	if current_unit != null and current_unit != previous:
		_camera_focus_pos = current_unit.grid_pos
		_apply_camera_offset()
	## A bolsa aberta não sobrevive à vez.
	if not mine:
		_close_combat_bag()
	var notice: Array = snapshot.notice
	if not notice.is_empty():
		## Resposta recusada: se a janela continua aberta, o prompt volta.
		_answered_window = -1
		_show_notice(notice[0], notice[1])
	_refresh_grid_ui()
	## Estado do meio de uma resolução não conta: o golpe ainda vai chegar.
	if snapshot.awaiting or blocked:
		_flush_hp()
	if winner >= 0:
		_end_net_match(winner)
	elif _apply_net_flow({"swap": _net_swap, "window": _net_window}) or transient:
		return
	elif _client_can_act:
		if not keep:
			_show_action_menu()
	elif current_unit != null and not mine:
		_show_waiting_message()
	else:
		_clear_menus()


## Fim da partida do ponto de vista local. Sem XP, ovo nem banner: o PvP não
## muda o save de ninguém.
func _end_net_match(winner: int) -> void:
	if _net_over:
		return
	stop_net_input()
	var won := winner == local_side
	var fled := units.any(func(u: CombatUnit) -> bool: return _is_own(u) and u.has_fled)
	outcome = Outcome.VITORIA if won else (Outcome.FUGA if fled else Outcome.DERROTA)
	resolved.emit(outcome)
	finished.emit(won)


## Tira o menu e não pede nem manda mais nada (fim da partida ou queda).
func stop_net_input() -> void:
	_net_over = true
	if turn_clock != null:
		turn_clock.visible = false
	_client_can_act = false
	pending_mode = ""
	_close_combat_bag()
	_close_forced_bag()
	_close_reaction_prompt()
	if _student_menu != null and _student_menu.is_open():
		_student_menu.close()
	_clear_menus()
	_refresh_grid_ui()


## Motivo de recusa em rede, na linha de inspeção de quem pediu (o log é dos
## dois lados).
func _show_notice(key: String, args: Dictionary) -> void:
	_notice_text = tr(key).format(args)
	inspect_label.text = _notice_text


func _on_action_refused(side: int, key: String, args: Dictionary) -> void:
	if side == local_side:
		_show_notice(key, args)
	else:
		_client_notice = [key, args]


## Fim de luta (FR12): a regra é o CombatState.battle_outcome (vitória antes
## da derrota); aqui ficam o texto, o XP, o painel e o aviso para o main/rede.
func _check_victory() -> bool:
	if network_mode != "local":
		return _check_net_victory()
	if _victory_resolved:
		return true
	_flush_hp()
	var result := state.battle_outcome()
	if result == &"victory":
		_victory_resolved = true
		## Inimigo fugindo (Portal do Fim do selvagem) tambem cai aqui: conta
		## como vitoria com XP, como sempre foi.
		outcome = Outcome.VITORIA
		resolved.emit(outcome)
		_log(Loc.t("Vitoria!"))
		## Story 5.4: a ajudante vai embora; nada dela fica com o jogador.
		for unit in state.units:
			if unit.is_helper and unit.is_alive():
				_log(tr("COMBAT.ALLY.LOG_LEAVES").format({"name": Loc.t(unit.creature.creature_name)}))
		_apply_victory_xp()
		for child in action_panel.get_children():
			child.queue_free()
		_finish_victory()
		return true

	if result == &"fled" or result == &"defeat":
		## Saiu da luta (Fugir ou Portal do Fim sem substituta) -> FUGA; senão
		## caiu -> DERROTA.
		var fled := result == &"fled"
		outcome = Outcome.FUGA if fled else Outcome.DERROTA
		resolved.emit(outcome)
		_log(Loc.t("Voce saiu da luta.") if fled else Loc.t("Voce perdeu a luta..."))
		for child in action_panel.get_children():
			child.queue_free()
		_victory_resolved = true
		_after_presentation(finished.emit.bind(false))
		return true

	return false

## Host: fim da partida em rede. O estado final sai antes de qualquer outra
## coisa, para chegar ao cliente com a conexão ainda aberta.
func _check_net_victory() -> bool:
	if _net_over:
		return true
	var winner := NetBridgeScript.winner_side(state)
	if winner < 0:
		return false
	_flush_hp()
	for u in units:
		if u.team == winner:
			_log(tr("PVP.LOG_WIN").format({"name": Loc.t(u.creature.creature_name)}))
	_refresh_grid_ui()
	_push_state(winner)
	_end_net_match(winner)
	return true


## O resto da vitória: as rolagens de ovo (Story 5.3), o banner e o aviso de
## fim. Sem fêmea derrotada não espera nada.
func _finish_victory() -> void:
	var females := _defeated_females()
	if not females.is_empty():
		## Nada do combate responde enquanto as rolagens passam.
		_block_input()
		for unit in females:
			_roll_egg_drop(unit)
			await get_tree().create_timer(egg_roll_seconds * AccessState.dice_factor()).timeout
	## Subiu ou evoluiu (Story 3.5): o banner segura o fim da luta até o jogador
	## fechar.
	if not _level_up_events.is_empty():
		_after_presentation(_show_level_up_banner)
	else:
		_after_presentation(finished.emit.bind(true))


## Fêmeas inimigas que caíram (a que fugiu não conta), na ordem do time. O sexo
## só existe no encontro escondido do solo.
func _defeated_females() -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	if network_mode != "local":
		return out
	for u in units:
		if u.team == TEAM_ENEMY and u.creature.sex == CreatureData.Sex.FEMALE \
				and not u.creature.is_alive() and u.creature.egg_drop_chance > 0:
			out.append(u)
	return out


func _roll_egg_drop(unit: CombatUnit) -> void:
	var result := EggDrop.roll(unit.creature, Dice.combat_rng())
	if result.success:
		egg_drops.append(unit.creature.species_id)
	var roll := {"kind": &"egg_drop", "actor": unit, "target": null, "natural": result.natural, "terms": [],
			"total": result.natural, "against": {"label": &"egg_chance", "value": result.chance},
			"outcome": &"egg" if result.success else &"no_egg"}
	events.roll_made.emit(roll)
	_log(RollText.format(roll))


func _block_input() -> void:
	pending_mode = ""
	for child in main_action_menu.get_children():
		child.queue_free()
	if has_node("VictoryBlocker"):
		return
	var blocker := Control.new()
	blocker.name = "VictoryBlocker"
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.gui_input.connect(_on_free_click)
	add_child(blocker)
	if is_inside_tree():
		get_viewport().gui_release_focus()


## Um inimigo de nivel N vale XpCurve.victory_xp(N) = 10% de (N x 100) (FR31; ex:
## nivel 1 = 10 XP), somado entre todos os inimigos da luta. Esse total e'
## DIVIDIDO entre toda criatura NOSSA que participou em algum momento (a que
## comecou + qualquer uma trocada pra' dentro pela bolsa — ver
## _player_creatures_used/CombatController._handle_swap): 1 = xp cheio, 2 = metade,
## 3 = um terco. Só no solo: o PvP não chega aqui.
func _apply_victory_xp() -> void:
	_level_up_events.clear()
	if not grants_creature_xp:
		return
	var total_xp := 0
	for u in units:
		if u.team == TEAM_ENEMY:
			total_xp += XpCurve.victory_xp(u.creature.level)

	if total_xp <= 0:
		return

	var participants := _player_creatures_used.keys()
	var share := int(total_xp / maxi(participants.size(), 1))
	if share <= 0:
		return
	for creature: CreatureData in participants:
		_award_xp(creature, share)

func _award_xp(creature: CreatureData, amount: int) -> void:
	var levels_gained := creature.add_xp(amount)
	if levels_gained > 0:
		var msg := Loc.t("%s ganha %d XP e sobe para o nivel %d!") % [Loc.t(creature.creature_name), amount, creature.level]
		if creature.pending_attribute_points > 0:
			msg += Loc.t(" Tem ponto(s) de atributo pra distribuir!")
		_log(msg)
		var evolutions := _evolutions_of(creature)
		for evo in evolutions:
			_log(Loc.t("%s evolui para %s (%s)!") % [Loc.t(creature.creature_name), evo["species"], evo["stage"]])
		if creature.last_revived:
			_log(Loc.t("%s se levanta com 1 de Vida!") % Loc.t(creature.creature_name))
		_level_up_events.append({"name": Loc.t(creature.creature_name), "level": creature.level, "evolutions": evolutions})
	else:
		_log(Loc.t("%s ganha %d XP.") % [Loc.t(creature.creature_name), amount])


## Estágios aplicados no último add_xp, com o nome de espécie de CADA estágio
## (pular do 8 ao 16 aplica Desenvolvido e Alfa; o creature.species já é o do
## último). São os últimos N estágios da linha até o atual.
func _evolutions_of(creature: CreatureData) -> Array:
	var out: Array = []
	var count := creature.last_evolutions.size()
	var line := creature.evolution_line
	for i in count:
		var stage_index := creature.evolution_stage_index - count + 1 + i
		var species_name := Loc.t(creature.species)
		if line != null and stage_index >= 0 and stage_index < line.stages.size():
			species_name = Loc.t(line.stages[stage_index].species_name)
		out.append({"species": species_name, "stage": Loc.t(creature.last_evolutions[i])})
	return out


## Mostra o banner de subida/evolução e só emite o fim da luta quando fecha.
func _show_level_up_banner() -> void:
	level_up_banner = LevelUpBanner.new()
	add_child(level_up_banner)
	level_up_banner.setup(_level_up_events)
	level_up_banner.closed.connect(func() -> void: finished.emit(true), CONNECT_ONE_SHOT)

## Mistura a cor do time de uma celula com a do destaque atual (se houver),
## para a unidade dentro do alcance continuar reconhecivel. As duas são
## translúcidas: o chão e o terreno aparecem por baixo.
func _apply_highlight_tint(base: Color, highlight: int) -> Color:
	var tint: Color
	var weight := 0.0
	match highlight:
		CellHighlight.MOVE_RANGE:
			tint = AccessState.color(&"move")
			weight = 0.6
		CellHighlight.ATTACK_RANGE:
			tint = AccessState.color(&"range")
			weight = 0.5
		CellHighlight.ATTACK_TARGET:
			tint = AccessState.color(&"target")
			weight = 0.8
		_:
			return base
	return tint if base.a == 0.0 else base.lerp(tint, weight)


## Andar, alcance e alvo também pela forma (Story 9.9): ponto cheio onde dá
## para andar, contorno fino no alcance e contorno duplo no alvo.
func _mark_cell(polygon: Polygon2D, highlight: int) -> void:
	var mark := polygon.get_node_or_null("Mark") as Node2D
	if highlight == CellHighlight.NONE:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Node2D.new()
		mark.name = "Mark"
		polygon.add_child(mark)
	mark.visible = true
	if mark.get_meta("kind", -1) == highlight:
		return
	mark.set_meta("kind", highlight)
	for child in mark.get_children():
		mark.remove_child(child)
		child.queue_free()
	var color := Color(T.TEXT_LIGHT, 0.85)
	var half := Vector2(ISO_TILE_W, ISO_TILE_H) / 2.0
	if highlight == CellHighlight.MOVE_RANGE:
		var dot := Polygon2D.new()
		dot.polygon = _diamond_points(half.x * 0.16, half.y * 0.2)
		dot.color = color
		mark.add_child(dot)
		return
	var shares: Array[float] = [0.6]
	if highlight == CellHighlight.ATTACK_TARGET:
		shares = [0.85, 0.55]
	for share: float in shares:
		var line := Line2D.new()
		line.points = _diamond_points(half.x * share, half.y * share)
		line.closed = true
		line.width = 1.0 if highlight == CellHighlight.ATTACK_RANGE else 2.0
		line.default_color = color
		mark.add_child(line)


## O time também pela forma do anel: oval o meu, losango o do outro lado e anel
## duplo a ajudante (a mesma leitura da barra de iniciativa).
func team_shape(unit: CombatUnit) -> StringName:
	if unit.is_helper:
		return &"double"
	return &"square" if unit.team == local_side else &"cut"


## Sem arte não há anel: o outro lado ganha o losango em volta do quadrado.
func _mark_team(marker: Polygon2D, occupant: CombatUnit) -> void:
	var line := marker.get_node_or_null("Team") as Line2D
	var wanted := occupant != null and team_shape(occupant) == &"cut" and marker.self_modulate.a > 0.0
	if line == null and occupant != null:
		line = Line2D.new()
		line.name = "Team"
		line.closed = true
		line.width = 1.0
		line.default_color = T.TEXT_LIGHT
		line.points = _diamond_points(MARKER_SIZE * 2.2, MARKER_SIZE * 1.6)
		marker.add_child(line)
	if line != null:
		line.visible = wanted


## O que o popup do dado não deve cobrir: quem age, o alvo da rolagem e a célula
## do cursor; e as peças da HUD à mostra.
func _popup_zones(roll: Dictionary) -> Dictionary:
	var focus: Array[Rect2] = []
	var cells: Array[Vector2i] = []
	for unit: Variant in [current_unit, roll.get("actor"), roll.get("target")]:
		if unit is CombatUnit:
			cells.append((unit as CombatUnit).grid_pos)
	if cursor != null and cursor.active:
		cells.append(cursor.cell)
	if grid_container != null and grid_viewport != null:
		var zoom: float = grid_container.scale.x
		for pos in cells:
			var at := grid_viewport.position + grid_container.position + _iso_cell_center(pos) * zoom
			focus.append(Rect2(at - Vector2(18, 30) * zoom, Vector2(36, 40) * zoom))
	## Os números também não ficam embaixo do popup. Sem rolagem (as próprias
	## marcas perguntando pela HUD) eles ficam de fora.
	if _marks != null and not roll.is_empty():
		focus.append_array(_marks.rects())
	var hud: Array[Rect2] = []
	for part: Variant in [_initiative_bar, turn_label, turn_clock, _player_panel, _enemy_panel, _student_panel,
			_log_box, _actions.context if _actions != null else null, _actions.options if _actions != null else null,
			_keys_row, inspect_label, _student_menu, _reaction_prompt]:
		if part is Control and (part as Control).is_visible_in_tree() and (part as Control).size.x > 1.0 \
				and (part as Control).self_modulate.a > 0.0:
			hud.append((part as Control).get_global_rect())
	return {"focus": focus, "hud": hud}


## Cores, forma e texto trocaram com a luta aberta: redesenha na hora.
func _on_access_changed(_key: StringName) -> void:
	if grid_container == null or state == null:
		return
	_apply_reaction_time()
	_refresh_grid_ui()


## A escuridão por cima de um losango: o preto que falta de visão somado à cor.
static func _shaded(color: Color, vision_factor: float) -> Color:
	var dark := clampf(1.0 - vision_factor, 0.0, 1.0)
	var alpha := dark + color.a * (1.0 - dark)
	if alpha <= 0.0:
		return Color(0, 0, 0, 0)
	var keep := color.a * (1.0 - dark) / alpha
	return Color(color.r * keep, color.g * keep, color.b * keep, alpha)

## Recalcula quais celulas devem ficar destacadas AGORA, a partir do
## pending_mode atual — espelha exatamente a validacao que _on_cell_pressed
## ja faz pra cada modo, so' que pra TODAS as celulas em vez de uma so' (pra
## mostrar o alcance antes do jogador clicar, nao so' validar depois).
## So' a vez do jogador local gera destaque — a do inimigo (ou do outro
## jogador) nao mostra nada.
func _compute_highlighted_cells() -> void:
	cell_highlights.clear()
	if not _is_local_player_turn():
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
				if target != null and target.is_alive() and within_range and not CombatController.is_helper_friendly_fire(current_unit, target):
					cell_highlights[pos] = CellHighlight.ATTACK_TARGET
				elif pending_attack == null and _is_standing_tree(pos) and _grid_distance(current_unit.grid_pos, pos) <= 1:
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
	## Quem está em cada célula, montado uma vez: perguntar ao estado célula por
	## célula percorria as unidades 800 vezes numa arena de 20×20 (Story 10.8).
	var occupants := {}
	for unit in units:
		if unit.is_alive() and not occupants.has(unit.grid_pos):
			occupants[unit.grid_pos] = unit

	for pos in cell_buttons.keys():
		var button: Button = cell_buttons[pos]
		var polygon: Polygon2D = cell_polygons[pos]
		var marker: Polygon2D = cell_markers[pos]
		var occupant: CombatUnit = occupants.get(pos)
		var highlight: int = cell_highlights.get(pos, CellHighlight.NONE)

		var center := _iso_cell_center(pos)
		polygon.position = center
		if occupant != null:
			_track_walk(occupant)
		marker.position = _drawn_point(occupant) if occupant != null else center
		button.position = center - Vector2(ISO_TILE_W / 2.0, ISO_TILE_H / 2.0)

		## Nome/vida/descricao completos ficam no tooltip (hover) e em
		## inspect_label (clique), nunca escritos na celula.
		button.tooltip_text = _describe_cell(pos, occupant)

		## O losango é translúcido: só a cor do time e o destaque, por cima do
		## chão. O ícone só existe para unidade; pedra e árvore são desenho do
		## cenário (ArenaScenery).
		marker.visible = occupant != null
		marker.z_index = 0
		marker.scale = Vector2.ONE
		var ally_base := marker.get_node("AllyBase") as Polygon2D
		ally_base.visible = occupant != null and occupant.is_helper
		var overlay := Color(0, 0, 0, 0)
		if occupant != null:
			var base_color := AccessState.color(&"cell_mine" if occupant.team == local_side else &"cell_other")
			## A ajudante tem cor própria, nem a do jogador nem a dos inimigos.
			if occupant.is_helper:
				base_color = AccessState.color(&"cell_ally")
			overlay = Color(base_color, TEAM_CELL_ALPHA)
			marker.polygon = _marker_shape_points(_unit_shape(occupant))
			## A crista e a cauda passam do losango: por cima das células vizinhas.
			if occupant.creature.sex != CreatureData.Sex.NONE:
				marker.z_index = 1
			if occupant.creature.is_alpha:
				marker.z_index = 1
				marker.scale = Vector2.ONE * ALPHA_MARKER_SCALE
			marker.color = AccessState.color(&"unit_mine" if occupant.team == local_side else &"unit_other")
			if occupant.is_helper:
				marker.color = AccessState.color(&"unit_ally")
				ally_base.color = AccessState.color(&"ally_base")

		## Visao/tocha (CombatArena.vision_factor; so' visual — a IA e o alcance
		## nao respeitam a escuridao ate a Story 1.9): escurece em faixas quanto mais longe de toda unidade
		## viva do jogador (ver CombatArena.VISION_* e vision_factor). So'
		## visual — nao esconde nada da logica do jogo.
		var vision_factor := CombatArena.vision_factor(state, pos, local_side)
		polygon.color = _shaded(_apply_highlight_tint(overlay, highlight), vision_factor)
		## Na névoa a silhueta e o anel do time continuam legíveis (Story 9.5):
		## escurecem menos que o chão. Quem a regra mostra já era mostrado.
		if vision_factor < 1.0 and marker.visible:
			marker.color = marker.color.darkened(minf(1.0 - vision_factor, UNIT_MAX_DARK))
			## A base escurece só pela metade: no escuro ela ainda muda a silhueta.
			ally_base.color = ally_base.color.darkened((1.0 - vision_factor) * 0.5)
		scenery.set_obstacle(pos, terrain_obstacles.get(pos, ""), trees.has(pos) and trees[pos].fallen,
				polygon, center, vision_factor)
		_mark_cell(polygon, highlight)
		_mark_team(marker, occupant)
		_refresh_unit_art(marker, occupant, vision_factor)
		## Andando, passa por cima de quem está no caminho.
		if occupant != null and _walks.has(occupant):
			marker.z_index = 2

	for hole: Vector2i in scenery.hole_shades:
		(scenery.hole_shades[hole] as Polygon2D).color = _shaded(Color(0, 0, 0, 0),
				CombatArena.vision_factor(state, hole, local_side))

	if current_unit != null:
		turn_label.text = tr("COMBAT.HUD.TURN").format({"name": Loc.t(current_unit.creature.creature_name), "side": _side_name(current_unit)})
		turn_label.visible = not _reaction_prompt_open()
		if _is_own(current_unit):
			_hud_tracked_unit = current_unit

	if _reserve_label != null:
		## Com o texto maior a coluna só comporta a versão curta.
		var short := "" if AccessState.text_size == AccessState.TextSize.NORMAL else "_SHORT"
		_reserve_label.text = tr("PVP.RIVAL_RESERVES" + short).format({"n": state.side_state(1 - local_side).reserve_count()})
		## Do aluno do adversário só o que o solo mostra: nome e se já agiu.
		if state.has_student(1 - local_side):
			var key := "PVP.RIVAL_STUDENT_READY" if state.student_action_ready(1 - local_side) else "PVP.RIVAL_STUDENT_SPENT"
			_reserve_label.text += ("\n" if short == "" else " · ") + tr(key + short).format({"name": state.side_state(1 - local_side).student.student_name})
	_refresh_hud()
	_refresh_student_panel()

## Troca o quadrado pelo sprite quando a espécie tem arte (Story 9.2). O
## marcador continua com a forma e a cor de sempre, só sem se desenhar: o anel do
## sprite usa a cor dele (time, ajudante, escuridão), e sem arte nada muda.
func _refresh_unit_art(marker: Polygon2D, occupant: CombatUnit, vision_factor: float) -> void:
	var art := marker.get_node_or_null("Art") as ArtSprite
	var texture := ArtLibrary.of_creature(occupant.creature) if occupant != null and marker.visible else null
	marker.self_modulate.a = 1.0 if texture == null else 0.0
	if texture == null:
		if art != null:
			art.visible = false
		return
	if art == null:
		art = ArtSprite.new()
		art.name = "Art"
		marker.add_child(art)
	## O sprite passa do losango: por cima das células vizinhas.
	marker.z_index = 1
	## A alfa é maior, com escala inteira da arte (3x) para não torcer os pixels.
	art.scale = Vector2.ONE
	if occupant.creature.is_alpha:
		art.scale = Vector2.ONE * (ALPHA_ART_SCALE / ALPHA_MARKER_SCALE)
	## Os desenhos olham para a direita; o outro time olha para a esquerda.
	art.show_art(texture, ArtLibrary.row_for_sex(occupant.creature.sex), occupant.team != local_side,
			marker.color, clampf(vision_factor, 1.0 - UNIT_MAX_DARK, 1.0), team_shape(occupant))


## "Jogador", "Aliado" ou "Inimigo", como a HUD e a inspeção chamam o lado da unidade.
func _side_name(unit: CombatUnit) -> String:
	if unit.is_helper:
		return tr("COMBAT.HUD.SIDE_ALLY")
	return tr("COMBAT.HUD.SIDE_PLAYER") if unit.team == local_side else tr("COMBAT.HUD.SIDE_ENEMY")


## Acima do menu principal: agora so' mostra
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
		undo_move_btn.text = tr("COMBAT.HUD.UNDO_MOVE")
		undo_move_btn.pressed.connect(_request.bind(&"undo_move", {}))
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
	_menu_back = Callable()
	if current_unit == null or not _is_own(current_unit) or _awaiting_forced_swap:
		return
	main_action_menu.columns = 2

	var attack_btn := Button.new()
	attack_btn.text = tr("COMBAT.HUD.ATTACK")
	attack_btn.pressed.connect(_show_attack_type_menu)
	main_action_menu.add_child(attack_btn)

	var defend_btn := Button.new()
	defend_btn.text = tr("COMBAT.HUD.DEFEND")
	defend_btn.pressed.connect(_request.bind(&"defend", {}))
	main_action_menu.add_child(defend_btn)

	var bag_btn := Button.new()
	var bonus := state.side_state(local_side).bonus_actions
	bag_btn.text = tr("COMBAT.HUD.BAG").format({"n": bonus, "max": BalanceConfig.current().bonus_actions_per_combat})
	bag_btn.disabled = bonus <= 0
	bag_btn.pressed.connect(_open_combat_bag)
	main_action_menu.add_child(bag_btn)

	## Sair da Provação ou de uma partida não se desfaz: pede segurar.
	var flee_btn := HoldButton.new()
	flee_btn.hold_required = arena_place in [&"provacao", &"confronto"] or network_mode != "local"
	var held_text := "COMBAT.HUD.FLEE_TOGGLE" if AccessState.hold_toggle else "COMBAT.HUD.FLEE_HOLD"
	flee_btn.text = tr(held_text if flee_btn.hold_required else "COMBAT.HUD.FLEE")
	flee_btn.pressed.connect(_request.bind(&"flee", {}))
	main_action_menu.add_child(flee_btn)
	if bag_btn.disabled and state.items_allowed:
		bag_btn.tooltip_text = tr("COMBAT.HUD.REASON_NO_BONUS")
	_finish_menu(Callable())


## Liga o anel do foco, guarda o "voltar" e, no teclado/controle, foca o
## primeiro botão.
func _finish_menu(back: Callable) -> void:
	_menu_back = back
	_actions.link()
	if not _wants_focus or (cursor != null and cursor.active) or _combat_bag_open or _reaction_prompt_open() or not is_inside_tree():
		return
	if _student_menu != null and _student_menu.is_open():
		return
	_actions.focus_first()

## Submenu do botao "Ataque": Basico, Tecnica (AttackData.AttackKind.TECNICA),
## Magica (AttackKind.MAGIA) e a Habilidade Especial, se a criatura tiver uma.
func _show_attack_type_menu() -> void:
	for child in main_action_menu.get_children():
		child.queue_free()

	## Mudez/Inutilizacao: silenciado nao consegue usar tecnicas/magias com
	## custo nem a habilidade especial — so ataque basico, defender e fugir.
	var silenced := CombatController.is_silenced(current_unit)
	main_action_menu.columns = 2

	var basic_btn := Button.new()
	basic_btn.text = tr("COMBAT.HUD.BASIC_ATTACK")
	basic_btn.pressed.connect(_enter_target_mode.bind(null))
	main_action_menu.add_child(basic_btn)

	var tech_btn := Button.new()
	tech_btn.text = tr("COMBAT.HUD.TECHNIQUE")
	tech_btn.disabled = silenced
	tech_btn.pressed.connect(_show_attack_slot_menu.bind(AttackData.AttackKind.TECNICA))
	main_action_menu.add_child(tech_btn)

	var magic_btn := Button.new()
	magic_btn.text = tr("COMBAT.HUD.MAGIC")
	magic_btn.disabled = silenced
	magic_btn.pressed.connect(_show_attack_slot_menu.bind(AttackData.AttackKind.MAGIA))
	main_action_menu.add_child(magic_btn)

	if current_unit.creature.special_ability != null:
		var ability := current_unit.creature.special_ability
		var ab_btn := Button.new()
		ab_btn.text = tr("COMBAT.HUD.SPECIAL").format({"name": Loc.t(ability.ability_name)})
		ab_btn.disabled = silenced
		ab_btn.pressed.connect(_enter_ability_target_mode)
		main_action_menu.add_child(ab_btn)

	var back_btn := Button.new()
	back_btn.text = tr("COMMON.BACK")
	back_btn.pressed.connect(_show_main_action_menu)
	main_action_menu.add_child(back_btn)
	if silenced:
		for button: Button in [tech_btn, magic_btn]:
			button.text = tr("COMBAT.HUD.SLOT_REASON").format({"slot": button.text, "reason": tr("COMBAT.HUD.REASON_SILENCED")})
	_finish_menu(_show_main_action_menu)

## 4 slots fixos (ver ATTACK_SLOT_COUNT) com os ataques de creature.attacks
## que casam com "kind" — slots sem ataque correspondente ficam vazios/
## desabilitados. Passar o mouse mostra gasto/dano/descricao (ver
## _attack_tooltip); clicar entra no mesmo fluxo de sempre (mira ou
## confirmacao de area).
func _show_attack_slot_menu(kind: AttackData.AttackKind) -> void:
	for child in main_action_menu.get_children():
		child.queue_free()

	var silenced := CombatController.is_silenced(current_unit)
	var matching: Array[AttackData] = []
	for attack in current_unit.creature.attacks:
		if attack.kind == kind:
			matching.append(attack)

	main_action_menu.columns = 1
	## Com Pergaminho (Story 7.4) um tipo pode passar dos 4 slots: nenhum ataque
	## fica de fora.
	for i in maxi(ATTACK_SLOT_COUNT, matching.size()):
		var slot_btn := Button.new()
		if i < matching.size():
			var attack := matching[i]
			slot_btn.text = tr("COMBAT.HUD.SLOT").format({"name": Loc.t(attack.attack_name),
				"cost": CreatureSheet.cost_name(attack.cost_type), "amount": attack.cost_amount})
			slot_btn.tooltip_text = _attack_tooltip(attack)
			var poor := not CombatController.has_enough_resource(current_unit, attack.cost_type, attack.cost_amount)
			slot_btn.disabled = silenced or poor
			slot_btn.text = tr("COMBAT.HUD.SLOT_AREA" if attack.is_area_effect else "COMBAT.HUD.SLOT_RANGE").format(
					{"slot": slot_btn.text, "n": attack.range_squares})
			## O motivo vai escrito no botão: sem depender de passar o mouse.
			if slot_btn.disabled:
				var reason := tr("COMBAT.HUD.REASON_SILENCED") if silenced else \
						tr("COMBAT.HUD.REASON_NO_RESOURCE").format({"resource": CreatureSheet.cost_name(attack.cost_type)})
				slot_btn.text = tr("COMBAT.HUD.SLOT_REASON").format({"slot": slot_btn.text, "reason": reason})
			if attack.is_area_effect:
				## Ataque de area nao precisa de celula-alvo, mas ainda pede
				## confirmacao — ver _enter_area_preview.
				slot_btn.pressed.connect(_enter_area_preview.bind(attack))
			else:
				slot_btn.pressed.connect(_enter_target_mode.bind(attack))
		else:
			slot_btn.text = tr("COMMON.EMPTY")
			slot_btn.disabled = true
		main_action_menu.add_child(slot_btn)

	var back_btn := Button.new()
	back_btn.text = tr("COMMON.BACK")
	back_btn.pressed.connect(_show_attack_type_menu)
	main_action_menu.add_child(back_btn)
	_finish_menu(_show_attack_type_menu)

## Tooltip (hover) de um slot de Tecnica/Magica: gasto, dano base +
## modificador = total (media, ja' que o dado e' aleatorio na hora de usar),
## alcance, tipo de dano (se tiver) e a descricao do ataque.
func _attack_tooltip(attack: AttackData) -> String:
	var mod := current_unit.get_attribute(attack.attribute_used)
	var dice_avg := (attack.damage_dice + 1) / 2.0
	var total_avg := dice_avg + float(mod)
	var attr_name := CreatureSheet.attribute_name(attack.attribute_used)

	var lines: Array[String] = []
	lines.append(tr("COMBAT.TIP.COST").format({"amount": attack.cost_amount, "resource": CreatureSheet.cost_name(attack.cost_type)}))
	lines.append(tr("COMBAT.TIP.DAMAGE").format({"die": attack.damage_dice, "avg": "%.1f" % dice_avg,
		"mod": mod, "attr": attr_name, "total": "%.1f" % total_avg}))
	lines.append(tr("COMBAT.TIP.RANGE").format({"n": attack.range_squares}))
	if attack.has_damage_type:
		## A categoria sai por chave (o damage_category_reference é texto do
		## Inspector, e o category_name() entra no log).
		lines.append(tr("COMBAT.TIP.TYPE").format({"type": tr("DAMAGE.CATEGORY_%d" % DamageType.category_of(attack.damage_type))}))
	if attack.has_bonus_effect:
		lines.append(tr("COMBAT.TIP.EFFECT").format({"effect": EffectCatalog.describe(attack.bonus_effect)}))
	if attack.description != "":
		lines.append("")
		lines.append(Loc.t(attack.description))
	return "\n".join(lines)

## Abre a MESMA bolsa do overworld (bag_ui.gd) como dialog dentro do combate —
## em combat_mode, clicar num item de cura pede pra' usa-lo, e uma criatura do
## banco pode ser trocada pra dentro (ver bag_ui.gd: item_use_requested/
## creature_swap_requested/combat_mode) em vez de so' mostrar detalhes.
## Continua sendo uma "acao de jogador" (bonus, nao consome o turno — ver
## o bonus_actions do lado). Em rede só na própria vez, com o time e a bolsa
## que esta luta copiou.
##
## NOTA (bug corrigido): antes conectava bag.visibility_changed, mas
## CanvasLayer nao tem esse sinal (so' CanvasItem/Control tem) — a conexao
## dava erro e abortava a funcao ANTES de bag.open() rodar, entao o botao
## "Bolsa" nao abria nada. bag_ui.gd:close() agora se libera sozinha quando
## combat_mode esta ligado, entao nao precisa mais desse sinal.
func _open_combat_bag() -> void:
	if network_mode != "local" and (_net_over or not _is_local_player_turn()):
		return
	var side := state.side_state(local_side)
	if side.bonus_actions <= 0:
		return
	var bag: CanvasLayer = bag_ui_scene.instantiate()
	bag.combat_mode = true
	bag.items_allowed = state.items_allowed
	bag.active_combat_creature = current_unit.creature if current_unit != null else null
	## Pra bolsa mostrar movimento/esquivas/reserva EFETIVOS da criatura ativa
	## (bonus de guardas/negativo vivem no CombatUnit, nao no CreatureData).
	bag.active_combat_unit = current_unit
	bag.bench_creatures = side.bench
	bag.creatures_out = side.creatures_out
	if network_mode != "local":
		bag.combat_inventory = _net_inventory(side)
	## CanvasLayer empilha por VALOR GLOBAL, nao por hierarquia pai/filho — o
	## proprio combate esta' no layer 20 (ver combat.tscn) e bag_ui.tscn vem
	## com layer 10 (pensado pro overworld, layer 1). Sem isso a bolsa abria
	## de verdade, so' que renderizada ATRAS do combate inteiro — por isso
	## "nada acontecia" ao clicar, sem erro nenhum.
	bag.layer = 25
	add_child(bag)
	_combat_bag = bag
	_combat_bag_open = true
	if _student_menu != null and _student_menu.is_open():
		_student_menu.close()
	bag.tree_exited.connect(func() -> void:
		_combat_bag_open = false
		if not is_queued_for_deletion():
			_refresh_student_panel())
	bag.item_use_requested.connect(_on_combat_bag_item_selected.bind(bag))
	bag.creature_swap_requested.connect(_on_combat_swap_requested.bind(bag))
	bag.open()

func _on_combat_bag_item_selected(stack: ItemStackData, bag: CanvasLayer) -> void:
	bag.close()
	_request(&"use_item", {"item_id": stack.item.id})

func _on_combat_swap_requested(creature: CreatureData, bag: CanvasLayer) -> void:
	bag.close()
	if current_unit != null:
		_request(&"swap", {"bench_index": state.side_state(current_unit.team).bench.find(creature)})


## O time (na ordem original) e a bolsa deste lado, para a bolsa do combate em
## rede, que não olha o save.
func _net_inventory(side: CombatState.SideState) -> InventoryData:
	var inventory := InventoryData.new()
	var slots := side.roster.keys()
	slots.sort()
	for slot: int in slots:
		inventory.tamed_creatures.append(side.roster[slot])
	inventory.healing_items.assign(side.bag)
	return inventory


func _close_combat_bag() -> void:
	if is_instance_valid(_combat_bag) and not _combat_bag.is_queued_for_deletion():
		_combat_bag.close()


## Abre a bolsa em modo troca obrigatoria e "pausa" o combate: nao ha' await,
## entao pausar = nao avancar o turno ate _on_forced_swap_chosen chamar
## controller.start_next_turn de novo. O menu de acao some pra' nao agir com a caida.
func _open_forced_swap_bag() -> void:
	_awaiting_forced_swap = true
	_refresh_student_panel()
	pending_mode = ""
	for child in action_panel.get_children():
		child.queue_free()
	for child in main_action_menu.get_children():
		child.queue_free()
	var player_unit := state.player_unit()
	_log(Loc.t("%s nao pode continuar. Escolha a proxima criatura.") % player_unit.creature.creature_name)
	_refresh_grid_ui()

	var bag: CanvasLayer = bag_ui_scene.instantiate()
	bag.combat_mode = true
	bag.forced_swap = true
	bag.active_combat_creature = player_unit.creature
	bag.active_combat_unit = player_unit
	bag.bench_creatures = player_bench
	bag.creatures_out = state.creatures_out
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
	if controller.replace_player_creature(creature) == null:
		return
	bag.close()
	_awaiting_forced_swap = false
	_log(Loc.t("%s entra em campo!") % creature.creature_name)
	_refresh_grid_ui()
	controller.start_next_turn()

func _enter_move_mode() -> void:
	pending_mode = "move"
	var remaining := current_unit.effective_movement() - movement_used_this_turn
	_hint(Loc.t("Selecione uma celula (ate %d quadrados restantes).") % remaining)
	_refresh_grid_ui()


func _enter_target_mode(attack: AttackData) -> void:
	pending_mode = "target_attack"
	pending_attack = attack
	_hint(Loc.t("Selecione um alvo."))
	_refresh_grid_ui()
	_show_target_menu(attack.range_squares if attack != null else 1)

func _enter_ability_target_mode() -> void:
	pending_mode = "target_ability"
	pending_ability = current_unit.creature.special_ability
	_hint(Loc.t("Selecione um alvo para %s.") % pending_ability.ability_name)
	_refresh_grid_ui()
	_show_target_menu(pending_ability.range_squares)


## Os alvos em lista, ao lado do clique na grade: é como se mira pelo teclado e
## pelo controle. Escolher aqui é o mesmo que clicar na célula.
func _show_target_menu(reach: int) -> void:
	for child in main_action_menu.get_children():
		child.queue_free()
	main_action_menu.columns = 1
	var found: Array[CombatUnit] = []
	for unit in units:
		if not unit.is_alive() or (unit == current_unit and pending_mode != "target_ability"):
			continue
		if pending_mode == "target_attack" and CombatController.is_helper_friendly_fire(current_unit, unit):
			continue
		found.append(unit)
	## Os adversários primeiro, do mais perto ao mais longe.
	var order := func(unit: CombatUnit) -> int:
		return (0 if unit.team != current_unit.team else 1000) + _grid_distance(current_unit.grid_pos, unit.grid_pos)
	found.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return order.call(a) < order.call(b))
	for unit in found:
		var distance := _grid_distance(current_unit.grid_pos, unit.grid_pos)
		var button := _target_button(tr("COMBAT.HUD.TARGET").format({"name": Loc.t(unit.creature.creature_name), "n": distance}),
				distance <= reach, unit.grid_pos)
		button.focus_entered.connect(_focus_unit.bind(unit))
		button.focus_exited.connect(_unfocus_unit)
	## Só o ataque básico derruba árvore, e de perto.
	if pending_mode == "target_attack" and pending_attack == null:
		for pos: Vector2i in trees:
			if _is_standing_tree(pos) and _grid_distance(current_unit.grid_pos, pos) <= 1:
				_target_button(tr("COMBAT.HUD.TARGET_TREE").format({"n": 1}), true, pos)
	var back_btn := Button.new()
	back_btn.text = tr("COMMON.BACK")
	back_btn.pressed.connect(_cancel_targeting)
	main_action_menu.add_child(back_btn)
	_finish_menu(_cancel_targeting)


func _target_button(text: String, in_reach: bool, pos: Vector2i) -> Button:
	var button := Button.new()
	button.text = text if in_reach else tr("COMBAT.HUD.SLOT_REASON").format({"slot": text, "reason": tr("COMBAT.HUD.REASON_FAR")})
	button.disabled = not in_reach
	button.pressed.connect(_on_cell_pressed.bind(pos))
	main_action_menu.add_child(button)
	return button


func _cancel_targeting() -> void:
	pending_mode = ""
	pending_attack = null
	pending_ability = null
	_unfocus_unit()
	_refresh_grid_ui()
	_show_action_menu()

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

	if not _is_local_player_turn():
		return

	match pending_mode:
		"move":
			var remaining := current_unit.effective_movement() - movement_used_this_turn
			if remaining <= 0 or _unit_at(pos) != null or _is_movement_blocked(pos):
				return
			var dist := _grid_distance(current_unit.grid_pos, pos)
			if dist > remaining:
				_hint(Loc.t("Muito longe."))
				return
			pending_mode = ""
			_request(&"move", {"cell": pos})

		"target_attack":
			var target := _unit_at(pos)
			if target != null and target.is_alive() and target != current_unit:
				if CombatController.is_helper_friendly_fire(current_unit, target):
					## A mira continua aberta: é só escolher outra criatura.
					_hint(tr("COMBAT.ALLY.NO_ATTACK").format({"name": Loc.t(target.creature.creature_name)}))
					return
				var max_range := pending_attack.range_squares if pending_attack != null else 1
				if _grid_distance(current_unit.grid_pos, pos) > max_range:
					_hint(Loc.t("Alvo fora de alcance."))
					return
				pending_mode = ""
				if pending_attack == null:
					_request(&"basic_attack", {"cell": pos})
				else:
					_request(&"technique", {"cell": pos, "attack_index": current_unit.creature.attacks.find(pending_attack)})
				return

			## So o ataque basico pode ser direcionado a uma arvore em pe.
			if pending_attack == null and _is_standing_tree(pos):
				if _grid_distance(current_unit.grid_pos, pos) > 1:
					_hint(Loc.t("Alvo fora de alcance."))
					return
				pending_mode = ""
				_request(&"attack_tree", {"cell": pos})

		"target_ability":
			var target := _unit_at(pos)
			if target == null:
				return
			if _grid_distance(current_unit.grid_pos, pos) > pending_ability.range_squares:
				_hint(Loc.t("Alvo fora de alcance."))
				return
			pending_mode = ""
			_request(&"ability", {"cell": pos})

## Mostra em inspect_label a descricao da celula clicada (criatura ou
## obstaculo), ou uma mensagem generica se a celula estiver vazia.
func _show_cell_inspection(pos: Vector2i) -> void:
	var description := _cell_description(pos)
	inspect_label.text = description if description != "" else tr("COMBAT.HUD.INSPECT_EMPTY")

## Resolve se um ataque acerta o alvo, dado o "natural" (1-20) ja rolado pelo
## atacante (o chamador trata 1/20 natural do ATACANTE antes de chegar aqui).
## Consome a esquiva do alvo se ele tiver. Sem esquivas restantes na rodada:
## acerta automatico. Com esquivas e "Defender" ativo: rolagem opostas
## (atacante vs 1d20+Resistencia do alvo, que tambem testa 1/20 natural).
## Caso contrario: atacante precisa alcancar a Classe de Esquiva do alvo.
## Cegueira/Ilusorio/Flutuar: o alvo nao consegue reagir de jeito nenhum,
## qualquer ataque acerta em cheio (mesmo mecanismo pros 3, so muda o nome/motivo).


## Fraqueza Fisica/Magica/Arcana (Efeito Especial): +50% de dano recebido
## daquela categoria enquanto durar (multiplicador em
## BalanceConfig.category_weakness_multiplier).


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

	var targets := state.area_targets(current_unit, attack.range_squares)

	var summary := Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD
	summary.custom_minimum_size = Vector2(220, 0)
	if targets.is_empty():
		summary.text = tr("COMBAT.AREA.NONE").format({"name": Loc.t(attack.attack_name), "range": attack.range_squares})
	else:
		var names: Array[String] = []
		for t in targets:
			names.append(Loc.t(t.creature.creature_name))
		summary.text = tr("COMBAT.AREA.HIT").format({"name": Loc.t(attack.attack_name), "range": attack.range_squares, "targets": ", ".join(names)})
	action_panel.add_child(summary)

	var confirm_btn := Button.new()
	confirm_btn.text = tr("COMMON.CONFIRM")
	confirm_btn.pressed.connect(_confirm_area_attack.bind(attack))
	action_panel.add_child(confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = tr("COMMON.CANCEL")
	cancel_btn.pressed.connect(_cancel_area_attack)
	action_panel.add_child(cancel_btn)
	_finish_menu(_cancel_area_attack)

func _confirm_area_attack(attack: AttackData) -> void:
	pending_mode = ""
	pending_attack = null
	var idx := current_unit.creature.attacks.find(attack)
	_request(&"area_attack", {"attack_index": idx})

func _cancel_area_attack() -> void:
	pending_mode = ""
	pending_attack = null
	_refresh_grid_ui()
	_show_action_menu()


## IA dos inimigos (Story 1.9): a decisão mora no CombatAI; a cena só manda o
## comando pelo mesmo submit() do jogador.
## Story 2.4 e 9.12: com aluno na luta, cada passo da IA espera o resultado
## anterior ser lido no ritmo escolhido (e o menu do aluno fechar), para dar para
## entender e intervir no turno inimigo. Sem aluno continua síncrono (luta
## igual, mesmo hash das fumaças).
func _run_ai_turn() -> void:
	if not state.has_student():
		controller.submit(controller.ai.next_command(current_unit))
		return
	_ai_step_token += 1
	_ai_pending = true
	_ai_wait_left = Timing.step_pause()


func _on_ai_step_timeout(token: int) -> void:
	if token != _ai_step_token or not is_inside_tree():
		return
	_ai_pending = false
	if _student_menu != null and _student_menu.is_open():
		_ai_waiting_for_menu = true
		return
	if controller.phase() != CombatController.Phase.AWAITING_COMMAND or current_unit == null or not _is_ai_controlled(current_unit):
		return
	controller.submit(controller.ai.next_command(current_unit))


# --- Ritmo da luta (Story 9.12) ---

## Há algo que o jogador ainda está vendo: rolagem, deslize ou número.
func is_presenting() -> bool:
	return (_dice_popup != null and is_instance_valid(_dice_popup) and _dice_popup.is_busy()) \
			or not _walks.is_empty() or (_marks != null and _marks.is_busy())


## Um quadro da apresentação. Só o que se vê anda aqui; a regra já resolveu.
func _tick_presentation(delta: float) -> void:
	if _marks == null or _dice_popup == null:
		return
	for unit: CombatUnit in _walks.keys():
		var walk: Dictionary = _walks[unit]
		walk.time += delta
		if walk.time >= walk.duration:
			_walks.erase(unit)
		_place_walker(unit)
	_marks.tick(delta, _dice_popup.settled_seq)
	## A pausa da IA começa depois do deslize e corre junto com a leitura do dado:
	## com rolagem vale o tempo da leitura; sem rolagem, a pausa menor.
	if _ai_pending and _walks.is_empty():
		_ai_wait_left -= delta
		if _ai_wait_left <= 0.0 and not _dice_popup.is_busy():
			_on_ai_step_timeout(_ai_step_token)
	if _end_action.is_valid() and not is_presenting():
		_end_wait_left -= delta
		if _end_wait_left <= 0.0:
			var action := _end_action
			_end_action = Callable()
			action.call()
	var presenting := is_presenting()
	if _presenting and not presenting:
		presentation_ended.emit()
	_presenting = presenting


## Fim de luta solo com aluno: a última ação é lida antes. Sem aluno é na hora,
## como sempre; no PvP quem espera é a tela do resultado, nunca a rede.
func _after_presentation(action: Callable) -> void:
	if not state.has_student() or network_mode != "local":
		action.call()
		return
	_block_input()
	_end_action = action
	_end_wait_left = Timing.step_pause()


## Adianta a espera de agora. Devolve false se não havia nenhuma.
func skip_wait() -> bool:
	if _dice_popup == null or not (_ai_pending or _end_action.is_valid() or is_presenting()):
		return false
	_dice_popup.skip()
	_finish_walks()
	_marks.finish()
	_ai_wait_left = 0.0
	_end_wait_left = 0.0
	return true


## O jogador agiu: o que estava na tela já foi visto, e o que ele fizer aparece
## na hora.
func _hurry_presentation() -> void:
	if _dice_popup != null:
		_dice_popup.hurry()
	_finish_walks()


func _finish_walks() -> void:
	for unit: CombatUnit in _walks.keys():
		_walks.erase(unit)
		_place_walker(unit)


## Põe o ícone de quem anda onde o deslize está. Ao chegar, ele volta à altura
## de sempre (a mesma conta do _refresh_grid_ui).
func _place_walker(unit: CombatUnit) -> void:
	if not cell_markers.has(unit.grid_pos) or _unit_at(unit.grid_pos) != unit:
		return
	var marker: Polygon2D = cell_markers[unit.grid_pos]
	marker.position = _drawn_point(unit)
	if not _walks.has(unit):
		var raised := unit.creature.is_alpha or unit.creature.sex != CreatureData.Sex.NONE \
				or (marker.get_node_or_null("Art") != null and marker.self_modulate.a < 1.0)
		marker.z_index = 1 if raised else 0


## A unidade mudou de célula: o desenho desliza de uma em uma, com teto.
func _track_walk(unit: CombatUnit) -> void:
	var to := unit.grid_pos
	var from: Vector2i = _shown_cells.get(unit, to)
	_shown_cells[unit] = to
	if from == to:
		return
	var points := PackedVector2Array([_drawn_point(unit) if _walks.has(unit) else _iso_cell_center(from)])
	var cell := from
	while cell != to:
		cell += (to - cell).sign()
		points.append(_iso_cell_center(cell))
	_walks[unit] = {"points": points, "time": 0.0, "duration": Timing.walk_seconds(points.size() - 1)}


## Onde a unidade está desenhada agora, em coordenadas do tabuleiro.
func _drawn_point(unit: CombatUnit) -> Vector2:
	if not _walks.has(unit):
		return _iso_cell_center(unit.grid_pos)
	var walk: Dictionary = _walks[unit]
	var points: PackedVector2Array = walk.points
	var along: float = clampf(walk.time / walk.duration, 0.0, 1.0) * (points.size() - 1)
	var index := mini(int(along), points.size() - 2)
	return points[index].lerp(points[index + 1], along - index)


# --- Números sobre a criatura (Story 9.12) ---

func _mark_anchor(unit: CombatUnit) -> Vector2:
	var zoom: float = grid_container.scale.x
	return grid_viewport.position + grid_container.position + (_drawn_point(unit) - Vector2(0, HEAD_LIFT)) * zoom


## A rolagem que a marca espera: a última recebida.
func _mark_gate() -> int:
	return _dice_popup.latest_seq


func _on_hit_landed(ctx: Dictionary) -> void:
	var target: CombatUnit = ctx.target
	var damage: int = ctx.damage
	_emit_mark({"kind": "hit", "target": state.index_of(target), "damage": damage, "critical": ctx.critical,
			"height": ctx.kind != &"tree_fall" and damage > 0 and state.has_height_advantage(ctx.attacker, target),
			"escaped": damage == 0 and target.has_fled})


func _on_attack_missed(ctx: Dictionary) -> void:
	var reason := "block" if ctx.get("blocked", false) else ("fumble" if CombatRules.is_fumble(ctx.natural) else "dodge")
	_emit_mark({"kind": "miss", "target": state.index_of(ctx.target), "reason": reason})


## O cliente não recebe os eventos do golpe: o host manda a marca pronta.
func _emit_mark(data: Dictionary) -> void:
	if network_mode == "host" and net_bridge != null:
		net_bridge.send_mark(data)
	_apply_mark(data)


func _apply_mark(data: Dictionary) -> void:
	var index: Variant = data.get("target")
	if _marks == null or not index is int or index < 0 or index >= units.size():
		return
	var unit: CombatUnit = units[index]
	if data.get("kind") == "miss":
		var reason := String(data.get("reason", "dodge"))
		var key := "COMBAT.MARK.BLOCK" if reason == "block" else ("COMBAT.MARK.MISS" if reason == "fumble" else "COMBAT.MARK.DODGE")
		_marks.add(unit, "", tr(key), PackedStringArray(), AccessState.color(&"fumble") if reason == "fumble" else T.TEXT_LIGHT, _mark_gate())
		return
	var damage := int(data.get("damage", 0))
	## O que já foi mostrado não reaparece na conta da Vida.
	if _hp_seen.has(unit):
		_hp_seen[unit][1] -= damage
	var tags := PackedStringArray()
	if data.get("critical", false):
		tags.append(tr("COMBAT.MARK.CRIT"))
	if data.get("height", false):
		tags.append(tr("COMBAT.MARK.HEIGHT"))
	if damage <= 0:
		_marks.add(unit, "", tr("COMBAT.MARK.ESCAPE" if data.get("escaped", false) else "COMBAT.MARK.IMMUNE"),
				PackedStringArray(), T.TEXT_LIGHT, _mark_gate())
		return
	var color := AccessState.color(&"crit" if data.get("critical", false) else &"health_low")
	_marks.add(unit, tr("COMBAT.MARK.DAMAGE").format({"n": damage}), "", tags, color, _mark_gate())


## O golpe do aluno (Story 2.4) não passa pelos eventos de golpe: o erro e o
## crítico saem da própria rolagem, que chega nos dois lados.
func _on_roll_for_marks(roll: Dictionary) -> void:
	var target := roll.get("target") as CombatUnit
	if roll.get("actor") != null or target == null or _marks == null:
		return
	match roll.get("outcome", &""):
		&"miss", &"fumble", &"perfect_block":
			var fumble: bool = roll.get("outcome") == &"fumble"
			_marks.add(target, "", tr("COMBAT.MARK.MISS" if fumble else "COMBAT.MARK.DODGE"), PackedStringArray(),
					AccessState.color(&"fumble") if fumble else T.TEXT_LIGHT, _mark_gate())
		&"critical":
			_crit_next[target] = true


## Mostra o que a Vida mudou sem golpe anunciado: cura, veneno, regeneração, o
## ataque do aluno.
func _flush_hp() -> void:
	for unit: CombatUnit in units:
		var now: int = unit.creature.vida.current_value
		var seen: Array = _hp_seen.get(unit, [])
		_hp_seen[unit] = [unit.creature, now]
		if seen.is_empty() or seen[0] != unit.creature or seen[1] == now or _marks == null:
			continue
		var delta: int = now - seen[1]
		if delta > 0:
			_marks.add(unit, tr("COMBAT.MARK.HEAL").format({"n": delta}), "", PackedStringArray(), AccessState.color(&"health"), _mark_gate())
			continue
		var critical: bool = _crit_next.has(unit)
		_marks.add(unit, tr("COMBAT.MARK.DAMAGE").format({"n": -delta}), "",
				PackedStringArray([tr("COMBAT.MARK.CRIT")]) if critical else PackedStringArray(),
				AccessState.color(&"crit" if critical else &"health_low"), _mark_gate())
	_crit_next.clear()

func _grid_distance(a: Vector2i, b: Vector2i) -> int:
	return CombatState.grid_distance(a, b)

func _unit_at(pos: Vector2i) -> CombatUnit:
	return state.unit_at(pos)
