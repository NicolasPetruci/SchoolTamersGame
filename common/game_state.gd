extends Node

## Autoload (singleton). Acesse de qualquer script como: GameState.player.inventory
var player: PlayerData = null
## Aluno recém-criado na criação do aluno (Story 2.1), à espera do overworld:
## o player.gd o põe no PlayerData do jogo novo e zera aqui.
var pending_student: StudentData = null
## Criatura do ovo inicial (Story 3.1), escolhida depois do aluno: o player.gd
## a põe no time do jogo novo no lugar da Fagulha e zera aqui.
var pending_starter: CreatureData = null
## O jogo novo passou pelo embarque e pelo ovo (Story 10.1): o player.gd marca
## as duas cenas como vistas no jogo criado e zera aqui.
var pending_intro := false

## Time escolhido para o PvP (Story 8.3), já em dicionários do save: cópias, para
## a partida não tocar em save nenhum. {"student", "creatures"} (TeamValidator).
var pvp_team: Dictionary = {}
## Slot de onde o time saiu (Story 8.6): o ranking da partida é gravado nele.
## 0 = nenhum.
var pvp_slot := 0

## Estado de execução (não vai para o save): o jogador está na escola. O save
## só acontece na escola: o hub marca true e a região marca false.
var _at_school := false

## Chegada de viagem (Story 4.3): valor de TravelArrival (REGION, SCHOOL_DOCK,
## SCHOOL_DORM) posto por quem troca de cena. O player.gd o lê para reaproveitar
## o `player` em vez de começar um jogo novo; o mapa de destino o lê para
## decidir onde o aluno aparece e o zera depois de posicionar. Vazio = nenhuma.
var travel_arrival: StringName = &""

## Semana nova que virou na viagem (a volta ou o desmaio, Story 4.3): a região
## não mostra o banner, que morreria na troca de cena, e o hub o mostra depois
## da chegada e zera aqui. 0 = nenhum.
var pending_week_banner := 0

## Memória do Caderno do Aluno (Story 4.7), só de execução (não vai para o save):
## a última aba aberta, para o Caderno reabrir nela mesmo depois de trocar de mapa
## (hub e região são cenas diferentes), e o cursor de cada aba (aba -> índice), para as
## abas com conteúdo das próximas stories voltarem ao item em que estavam.
var notebook_tab := 0
var notebook_cursors: Dictionary = {}

func at_school() -> bool:
	return _at_school


func set_at_school(value: bool) -> void:
	_at_school = value


## Registra o jogador em jogo. Um jogador diferente do atual (jogo novo ou slot
## carregado) zera a memória do Caderno: a aba e os cursores são do aluno, não da
## execução; o mesmo jogador (viagem entre mapas) mantém.
func register_player(p_data: PlayerData) -> void:
	if p_data != player:
		notebook_tab = 0
		notebook_cursors = {}
	player = p_data
