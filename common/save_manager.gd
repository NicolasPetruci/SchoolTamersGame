extends Node

const Loc := preload("res://common/loc.gd")

## Autoload de save: repasse para o SaveService (systems/save/, Story 4.1).
## Mesmo nome e mesma API de antes, para a bolsa, o menu e o player.gd não
## mudarem de chamada. Quem lê e escreve o arquivo é o SaveService; aqui só
## fica o pacote em memória entre a tela de slots e o player.gd.
## Slots 1..SLOT_COUNT (o protótipo usava 0..2; ver SaveService.legacy_path).
const SLOT_COUNT := SaveService.SLOT_COUNT

## Setado pela tela de slots antes de trocar para o overworld; consumido por
## player.gd._ready() para restaurar o save em vez de começar um jogo novo.
var pending_load_data: SaveGameData = null

## Os testes trocam por um SaveService da pasta de teste e devolvem depois.
var service := SaveService.new()

## O espaço do jogo em andamento (o último lido ou gravado); 0 = nenhum. O fim
## da v1.0 (Story 10.5) grava nele.
var current_slot := 0


func has_save(slot: int) -> bool:
	return service.slot_info(slot).state == SaveService.STATE_OK


## Salva GameState.player e a posição no overworld no slot (1..SLOT_COUNT).
## false (com log) se não houver jogador ou a gravação falhar.
func save_game(slot: int, overworld_position: Vector2) -> bool:
	if GameState.player == null:
		Log.warn("save", "Salvar sem jogador em jogo")
		return false
	var ok := service.write(slot, GameState.player, overworld_position)
	if ok:
		current_slot = slot
	return ok


## O jogo do slot, ou null se vazio ou rasgado.
func load_slot(slot: int) -> SaveGameData:
	var result := service.read(slot)
	if not result.ok:
		return null
	Log.info("save", "Slot %d carregado" % slot)
	current_slot = slot
	return result.value


## Estado do slot para a tela (ver SaveService.slot_info).
func slot_info(slot: int) -> Dictionary:
	return service.slot_info(slot)


## O ranking do PvP no slot (Story 8.6), ou null.
func ranked_of(slot: int) -> RankedState:
	return service.read_ranked(slot)


## Grava só o ranking; o resto do save não muda.
func save_ranked(slot: int, ranked: RankedState) -> bool:
	return service.write_ranked(slot, ranked)


func restore_backup(slot: int) -> bool:
	return service.restore_backup(slot)


## Texto curto do slot: vazio, página rasgada ou a criatura líder + data.
func slot_summary(slot: int) -> String:
	return summary_text(service.slot_info(slot))


func summary_text(info: Dictionary) -> String:
	match info.state:
		SaveService.STATE_EMPTY:
			return tr("SAVE.EMPTY")
		SaveService.STATE_TORN:
			return tr("SAVE.TORN")
	var lead := tr("SAVE.NO_CREATURES")
	if info.lead_name != "":
		lead = tr("SAVE.LEAD").format({"name": Loc.t(info.lead_name), "level": info.lead_level})
	## Story 10.5: o save que viu o fim da v1.0 aparece marcado na lista.
	if info.get("concluded", false):
		lead += " · " + tr("SAVE.CONCLUDED")
	var dt := Time.get_datetime_dict_from_unix_time(info.saved_at)
	return "%s\n%02d/%02d/%04d %02d:%02d" % [lead, dt.day, dt.month, dt.year, dt.hour, dt.minute]
