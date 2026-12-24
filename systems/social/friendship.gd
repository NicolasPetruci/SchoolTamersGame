extends Node
## Autoload Friendship (Story 6.2): os pontos de amizade. Sem estado próprio
## (D3): tudo opera no FriendshipState do PlayerData recebido. `data` omitido
## (null) usa o GameState.player; sem jogador nenhum, não faz nada. Sem
## class_name porque o nome do autoload já é `Friendship`.


## Devolve o estado, criando-o se o save veio sem ele (nulo sem jogador).
func ensure_state(data: PlayerData = null) -> FriendshipState:
	data = _resolve(data)
	if data == null:
		return null
	if data.friendship == null:
		data.friendship = FriendshipState.new()
	return data.friendship


func level_of(id: StringName, data: PlayerData = null) -> int:
	var npc := _npc_state(id, data)
	return npc.level if npc != null else 1


func points_of(id: StringName, data: PlayerData = null) -> int:
	var npc := _npc_state(id, data)
	return npc.points if npc != null else 0


## Quantas conversas com o NPC já foram respondidas (a posição do rodízio).
func turn_of(id: StringName, data: PlayerData = null) -> int:
	var npc := _npc_state(id, data)
	return npc.rotation if npc != null else 0


## A conversa com o NPC ainda vale pontos? Uma por NPC por dia, e no período só
## até o limite da balança (FR48).
func can_earn(id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or data.calendar == null:
		return false
	var npc := _npc_state(id, data)
	if npc != null and npc.last_talk_day == data.calendar.day:
		return false
	return _talks_now(data) < FriendshipRules.talk_limit(data.calendar.period)


## O aluno respondeu: aplica os pontos (o saldo não passa de 0 para baixo) e
## gasta a conversa. Devolve o valor da tabela, mesmo que o saldo já estivesse em
## 0, para o ícone do retrato descer. Conversa que não vale: 0 e nada muda.
func answer(npc: NpcData, tone: StringName, data: PlayerData = null) -> int:
	data = _resolve(data)
	var tier := FriendshipRules.tier_of(tone)
	if npc == null or tier < 0 or not can_earn(npc.id, data):
		return 0
	var state := ensure_state(data)
	var talks := _talks_now(data)
	var entry := _npc_state(npc.id, data)
	if entry == null:
		entry = NpcFriendshipState.new()
		state.npcs[npc.id] = entry
	var found := FriendshipRules.attitudes(data.student, npc, entry.level)
	var delta := FriendshipRules.points_for(tier, found.x, found.y)
	entry.points = maxi(0, entry.points + delta)
	entry.last_talk_day = data.calendar.day
	entry.rotation += 1
	state.period_day = data.calendar.day
	state.period = data.calendar.period
	state.period_talks = talks + 1
	## Sai mesmo com o saldo igual: o balãozinho ouve este sinal.
	GameEvents.friendship_points_changed.emit(npc.id, entry.points)
	return delta


## Conversas que valeram no (dia, período) de agora.
func _talks_now(data: PlayerData) -> int:
	var state := ensure_state(data)
	if state.period_day != data.calendar.day or state.period != data.calendar.period:
		return 0
	return state.period_talks


func _npc_state(id: StringName, data: PlayerData) -> NpcFriendshipState:
	var state := ensure_state(data)
	return state.npcs.get(id) as NpcFriendshipState if state != null else null


func _resolve(data: PlayerData) -> PlayerData:
	return data if data != null else GameState.player
