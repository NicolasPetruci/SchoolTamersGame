class_name ParentsMail
extends RefCounted
## Cartas dos pais (Story 4.10, FR53). Só static, sem estado próprio (D3): opera no
## MailState do PlayerData recebido. As moedas e os itens entram na chegada da carta,
## não na leitura, para nunca entrarem duas vezes.

const BREAD_ID := &"pao_caseiro"
## O que dá para pedir. "needs_type" é o que o pai faz à mão: depende do tipo de
## criatura, e o id final é "<id>_<tipo>".
const OPTIONS: Array[Dictionary] = [
	{"id": &"pao_caseiro", "label_key": "MAIL.OPT_BREAD", "needs_type": false},
	{"id": &"torta_da_mamae", "label_key": "MAIL.OPT_PIE", "needs_type": false},
	{"id": &"cha_de_ervas", "label_key": "MAIL.OPT_TEA", "needs_type": false},
	{"id": &"adorno_entalhado", "label_key": "MAIL.OPT_ADORNMENT", "needs_type": true},
	{"id": &"ninho_trancado", "label_key": "MAIL.OPT_NEST", "needs_type": true},
]


## O bilhete do embarque, com os pães. false se já foi entregue (ou sem jogador).
static func deliver_farewell(data: PlayerData) -> bool:
	if data == null or data.inventory == null or _has(data, LetterState.FAREWELL, 0):
		return false
	var letter := LetterState.new()
	letter.kind = LetterState.FAREWELL
	_give(data, letter, BREAD_ID, BalanceConfig.current().farewell_bread_amount)
	_add(data, letter)
	return true


## O mês `month` acabou: credita as moedas, manda o que foi pedido na carta anterior
## e cria a carta. false se a carta desse mês já existe.
static func on_month_ended(data: PlayerData, month: int) -> bool:
	if data == null or data.inventory == null or month < 1 or _has(data, LetterState.MONTHLY, month):
		return false
	var letter := LetterState.new()
	letter.month = month
	var config := BalanceConfig.current()
	letter.coins = maxi(0, roundi(config.monthly_allowance * config.parents_letter_percent))
	## Antes de criar a carta: quem ouve o coins_changed ainda não a vê pela metade.
	Economy.add_coins(letter.coins, data)
	var previous := _find(data, LetterState.MONTHLY, month - 1)
	if previous != null and previous.request_id != &"":
		_give(data, letter, previous.request_id, 1)
	_add(data, letter)
	return true


## A carta pergunta se falta alguma coisa: as mensais de mês par.
static func asks_for_item(letter: LetterState) -> bool:
	return letter != null and letter.kind == LetterState.MONTHLY and letter.month > 0 and letter.month % 2 == 0


## A carta pergunta e ainda não teve resposta.
static func awaits_answer(letter: LetterState) -> bool:
	return asks_for_item(letter) and not letter.request_answered


## Os 5 pedidos, na ordem da tela: {id, label_key, needs_type}.
static func options() -> Array[Dictionary]:
	return OPTIONS.duplicate(true)


## Os tipos de criatura das espécies que têm ovo, em ordem do enum.
static func type_options() -> Array[int]:
	var types: Array[int] = []
	for species_id in StarterEggs.EGG_SPECIES:
		var template: CreatureData = ContentDB.species(species_id)
		if template == null:
			continue
		for type in template.types:
			if not types.has(type):
				types.append(type)
	types.sort()
	return types


## O id do item de um pedido; `type` só conta nos pedidos com "needs_type". &"" se
## o pedido não existe ou o tipo não vale.
static func resolve_id(option: Dictionary, type: int = -1) -> StringName:
	if not option.has("id"):
		return &""
	if not option.get("needs_type", false):
		return option["id"]
	if not type_options().has(type):
		return &""
	var suffix := String(CreatureType.Type.keys()[type]).to_lower()
	return StringName("%s_%s" % [option["id"], suffix])


## Responde a carta (&"" = não precisa de nada). false, sem mudar nada, se ela não
## pede, já foi respondida ou o item não está entre os pedidos possíveis.
static func answer(letter: LetterState, item_id: StringName) -> bool:
	if not awaits_answer(letter):
		return false
	if item_id != &"" and not _requestable_ids().has(item_id):
		return false
	letter.request_id = item_id
	letter.request_answered = true
	return true


## A carta mais antiga ainda não lida; null se não há.
static func next_unread(data: PlayerData) -> LetterState:
	if data == null or data.mail == null:
		return null
	for letter in data.mail.letters:
		if not letter.read:
			return letter
	return null


## Marca como lida. Carta que espera resposta não pode: false.
static func mark_read(letter: LetterState) -> bool:
	if letter == null or awaits_answer(letter):
		return false
	letter.read = true
	return true


static func _requestable_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for option in OPTIONS:
		if not option["needs_type"]:
			ids.append(resolve_id(option))
			continue
		for type in type_options():
			ids.append(resolve_id(option, type))
	return ids


## Põe o presente na bolsa e anota na carta. Item fora do conteúdo: a carta chega
## sem ele, com erro no log.
static func _give(data: PlayerData, letter: LetterState, item_id: StringName, amount: int) -> void:
	if amount <= 0:
		return
	if not ContentDB.has_item(item_id):
		Log.error("content", "Item '%s' dos pais não está no ContentDB" % item_id)
		return
	letter.gift_id = item_id
	letter.gift_amount = amount
	data.inventory.add_item(ContentDB.item(item_id), amount)
	GameEvents.inventory_changed.emit()


static func _add(data: PlayerData, letter: LetterState) -> void:
	if data.mail == null:
		data.mail = MailState.new()
	data.mail.letters.append(letter)
	GameEvents.letter_received.emit()


static func _find(data: PlayerData, kind: StringName, month: int) -> LetterState:
	if data.mail == null:
		return null
	for letter in data.mail.letters:
		if letter.kind == kind and letter.month == month:
			return letter
	return null


static func _has(data: PlayerData, kind: StringName, month: int) -> bool:
	return _find(data, kind, month) != null
