class_name PlayerData
extends Resource

## Estado salvo do jogador: nome, bolsa e o aluno (Story 2.1).
@export var player_name: String = ""
@export var inventory: InventoryData = InventoryData.new()
## O aluno criado no Novo Jogo; nulo em save antigo.
@export var student: StudentData
## O dia (Story 3.2; a 4.2 estende). Save antigo (.tres sem o campo) abre com
## o padrão (dia 1); um nulo explícito o Hatchery.ensure_state recria.
@export var calendar: CalendarState = CalendarState.new()
## Ovos e incubadoras alugadas (Story 3.2). Save antigo abre com o padrão
## (vazio); nulo, o Hatchery.ensure_state recria.
@export var hatchery: HatcheryState = HatcheryState.new()
## Moedas (Story 4.9). Nulo até o `Economy.ensure_state` criar com o saldo inicial,
## que vem da balança: assim o save antigo (.tres sem o campo) também o recebe.
@export var economy: EconomyState
## Cartas dos pais (Story 4.10). Save antigo abre com a caixa vazia.
@export var mail: MailState = MailState.new()
## Áreas reveladas por um mapa (Story 5.1), para sempre. O que se abre andando
## vale só para a visita e não é salvo.
@export var revealed_areas: Array[StringName] = []
## Ninhos colhidos (Story 5.3): id do ninho -> dia da colheita. Ninho fora daqui
## está cheio.
@export var nests_taken: Dictionary = {}
## Amizades com os NPCs (Story 6.2). Save antigo abre vazio.
@export var friendship: FriendshipState = FriendshipState.new()
## Missões (Story 6.4): id -> QuestState. Missão fora daqui está disponível.
@export var quests: Dictionary = {}
## Pontos e maestrias das Provações (Story 7.2). Save antigo abre zerado.
@export var trials: TrialState = TrialState.new()
## Ranking do PvP (Story 8.2). Save antigo abre em Ferro, 0 e 0.
@export var ranked: RankedState = RankedState.new()
## Documentos de lore achados (Story 10.6): id -> dia em que achou. O bilhete e a
## carta dos pais valem pela caixa de cartas e não entram aqui.
@export var documents: Dictionary = {}
