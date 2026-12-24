extends Node
## Autoload Economy (Story 4.9): as moedas do jogo. Sem estado próprio (D3): tudo
## opera no EconomyState do PlayerData recebido. `data` omitido (null) usa o
## GameState.player; sem jogador nenhum, não faz nada. Valor zero ou negativo é
## recusado, então o saldo nunca fica negativo. Sem class_name porque o nome do
## autoload já é `Economy`.


## Jogo novo ou save antigo: cria o estado com o saldo inicial. Devolve o estado
## (nulo sem jogador).
func ensure_state(data: PlayerData = null) -> EconomyState:
	data = _resolve(data)
	if data == null:
		return null
	if data.economy == null:
		data.economy = EconomyState.new()
		data.economy.coins = maxi(0, BalanceConfig.current().starting_coins)
	return data.economy


func coins(data: PlayerData = null) -> int:
	var state := ensure_state(data)
	return state.coins if state != null else 0


func can_afford(amount: int, data: PlayerData = null) -> bool:
	var state := ensure_state(data)
	return state != null and amount > 0 and state.coins >= amount


func add_coins(amount: int, data: PlayerData = null) -> bool:
	var state := ensure_state(data)
	if state == null or amount <= 0:
		return false
	state.coins += amount
	GameEvents.coins_changed.emit(state.coins)
	return true


## Gasta só se o saldo cobre tudo; false sem mexer em nada.
func spend(amount: int, data: PlayerData = null) -> bool:
	if not can_afford(amount, data):
		return false
	var state := ensure_state(data)
	state.coins -= amount
	GameEvents.coins_changed.emit(state.coins)
	return true


## Credita a mesada e a soma ao que o hub ainda vai anunciar.
func pay_allowance(data: PlayerData = null) -> void:
	var state := ensure_state(data)
	var amount := BalanceConfig.current().monthly_allowance
	if state == null or amount <= 0:
		return
	## Antes do sinal: quem ouve o coins_changed já vê o aviso pendente.
	state.allowance_notice += amount
	add_coins(amount, data)


func _resolve(data: PlayerData) -> PlayerData:
	return data if data != null else GameState.player
