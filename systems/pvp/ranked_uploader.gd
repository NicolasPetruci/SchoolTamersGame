extends RefCounted
## Leva o ranking do save ao leaderboard do Steam (Story 8.6). A cópia do save é
## a que vale: ele sai com o envio marcado como pendente, e a marca só cai quando
## o Steam confirma a mesma pontuação. Mora no NetworkManager porque a resposta
## pode chegar depois de a tela que pediu já ter fechado.

const SteamServiceScript := preload("res://systems/net/steam_service.gd")

var _steam: SteamServiceScript
## Devolve o SaveService em uso (os testes trocam o do SaveManager).
var _saves: Callable
## Pontuação enviada -> slot de onde saiu.
var _waiting: Dictionary = {}


func _init(steam: SteamServiceScript, saves: Callable) -> void:
	_steam = steam
	_saves = saves
	_steam.score_uploaded.connect(_on_score_uploaded)


## Envia o ranking do slot, se houver envio pendente. false = nada foi pedido.
func send(slot: int) -> bool:
	var saves: SaveService = _saves.call()
	var ranked := saves.read_ranked(slot)
	if ranked == null or not ranked.upload_pending:
		return false
	var score := RankedRules.score(ranked)
	_waiting[score] = slot
	return _steam.upload_score(score)


## Um envio atrasado por abertura da tela: o do slot escolhido ou, sem
## pendência nele, o primeiro pendente. Mandar vários deixaria no leaderboard o
## de um save qualquer (o envio substitui).
func retry(preferred: int) -> bool:
	var slots: Array = [preferred]
	slots.append_array(range(1, SaveService.SLOT_COUNT + 1))
	for slot: int in slots:
		if send(slot):
			return true
	return false


func _on_score_uploaded(score: int, success: bool) -> void:
	if not _waiting.has(score):
		return
	var slot: int = _waiting[score]
	_waiting.erase(score)
	if not success:
		return
	var saves: SaveService = _saves.call()
	var ranked := saves.read_ranked(slot)
	## O save pode ter jogado outra partida enquanto isso: aí segue pendente.
	if ranked != null and ranked.upload_pending and RankedRules.score(ranked) == score:
		ranked.upload_pending = false
		saves.write_ranked(slot, ranked)
