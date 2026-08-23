extends Node

## Persistencia basica em user:// via ResourceSaver/ResourceLoader nativos do
## Godot. Os dados do jogo (PlayerData, InventoryData, CreatureData e tudo
## dentro delas — atributos, ataques, evolucao...) ja sao Resource, entao o
## proprio engine serializa a arvore inteira sozinho; nao precisei escrever
## nenhum parser JSON/ConfigFile a mao. Sem banco de dados externo por ora.
const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3

## Setado pela tela de "Continuar" (ou por quem for carregar um save) antes
## de trocar de cena pro overworld; consumido por player.gd._ready() pra
## restaurar o save em vez de comecar um jogo novo.
var pending_load_data: SaveGameData = null

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

func slot_path(slot: int) -> String:
	return "%s/slot_%d.tres" % [SAVE_DIR, slot]

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))

## Salva o estado atual (GameState.player + posicao no overworld) no slot
## indicado (0..SLOT_COUNT-1). Sobrescreve se ja existir. Retorna sucesso.
func save_game(slot: int, overworld_position: Vector2) -> bool:
	if GameState.player == null:
		return false
	var data := SaveGameData.new()
	data.player_data = GameState.player.duplicate(true)
	data.overworld_position = overworld_position
	data.saved_at_unix = Time.get_unix_time_from_system()
	return ResourceSaver.save(data, slot_path(slot)) == OK

## CACHE_MODE_IGNORE pra sempre ler o arquivo do disco, nunca uma copia em
## cache de uma leitura anterior (importante pra "slot_summary" mostrar
## sempre o save mais recente apos salvar de novo no mesmo slot).
func load_slot(slot: int) -> SaveGameData:
	if not has_save(slot):
		return null
	return ResourceLoader.load(slot_path(slot), "", ResourceLoader.CACHE_MODE_IGNORE) as SaveGameData

## Texto curto pra UI de cada slot ("Vazio" ou um resumo + data/hora do save).
func slot_summary(slot: int) -> String:
	var data := load_slot(slot)
	if data == null or data.player_data == null:
		return "Vazio"

	var creatures := data.player_data.inventory.tamed_creatures
	var lead := "sem criaturas"
	if not creatures.is_empty():
		lead = "%s (Lv %d)" % [creatures[0].creature_name, creatures[0].level]

	var dt := Time.get_datetime_dict_from_unix_time(data.saved_at_unix)
	return "%s\n%02d/%02d/%04d %02d:%02d" % [lead, dt.day, dt.month, dt.year, dt.hour, dt.minute]
