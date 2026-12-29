class_name SaveService
extends RefCounted
## O arquivo de cada slot (Story 4.1, AC 1/4/6/7/8; D5). Só aqui (e no
## systems/save/) se lê ou escreve na pasta de saves. A pasta vem no _init:
## o jogo usa a real (SaveManager), os testes a user://test_saves.
##
## Slot N (1..3) → slot_N.json = {save_version, saved_at, player,
## overworld_position}. Ao lado: .bak (o save anterior), .tmp (a gravação em
## curso), .torn (o rasgado que o "Usar o backup" tirou do lugar) e o
## slot_{N-1}.tres do protótipo, importado uma vez e renomeado para .tres.old.
## Resultado de leitura no formato da arquitetura: {ok, error, value}.

const NameMatch := preload("res://common/name_match.gd")
const JsonSplice := preload("res://systems/save/json_splice.gd")
const DEFAULT_DIR := "user://saves"
const SLOT_COUNT := 3

const ERR_NOT_FOUND := "save.not_found"
const ERR_CORRUPTED := "save.corrupted"
const ERR_BAD_SLOT := "save.bad_slot"

const STATE_EMPTY := "empty"
const STATE_OK := "ok"
const STATE_TORN := "torn"

var dir: String


func _init(p_dir: String = DEFAULT_DIR) -> void:
	dir = p_dir
	DirAccess.make_dir_recursive_absolute(dir)


func json_path(slot: int) -> String:
	return "%s/slot_%d.json" % [dir, slot]


func bak_path(slot: int) -> String:
	return json_path(slot) + ".bak"


func tmp_path(slot: int) -> String:
	return json_path(slot) + ".tmp"


func torn_path(slot: int) -> String:
	return json_path(slot) + ".torn"


## Primeiro .torn livre (.torn, .torn.1, .torn.2...): um rasgado novo nunca
## apaga o anterior (AC 7, revisão da 4.1).
func next_torn_path(slot: int) -> String:
	var path := torn_path(slot)
	var n := 1
	while FileAccess.file_exists(path):
		path = "%s.%d" % [torn_path(slot), n]
		n += 1
	return path


## O protótipo numerava de 0: o slot_0.tres vira o slot_1.json.
func legacy_path(slot: int) -> String:
	return "%s/slot_%d.tres" % [dir, slot - 1]


static func is_valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


# --- Gravar ---

## Grava o jogo no slot. O novo vai para o .tmp e só depois toma o lugar do
## atual; o atual legível vira o .bak (um rasgado vira .torn, para não
## apagar um .bak bom). Falha no meio deixa o save anterior inteiro.
func write(slot: int, player: PlayerData, overworld_position: Vector2, saved_at: int = -1) -> bool:
	if not is_valid_slot(slot) or player == null:
		Log.warn("save", "Gravação recusada: slot %d ou jogador nulo" % slot)
		return false
	var envelope := {
		"save_version": SaveMigrator.CURRENT_VERSION,
		"saved_at": saved_at if saved_at >= 0 else int(Time.get_unix_time_from_system()),
		"player": SaveSerializer.player_to_dict(player),
		"overworld_position": {"x": overworld_position.x, "y": overworld_position.y},
	}
	if not _commit(slot, JSON.stringify(envelope, "\t")):
		return false
	Log.info("save", "Jogo salvo no slot %d" % slot)
	return true


## O texto novo vai para o .tmp e só depois toma o lugar do atual, que vira o
## .bak (ou .torn, se rasgado).
func _commit(slot: int, text: String) -> bool:
	if not _write_text(tmp_path(slot), text):
		DirAccess.remove_absolute(tmp_path(slot))
		return false
	if FileAccess.file_exists(json_path(slot)):
		var keep_as := bak_path(slot) if _parse_file(json_path(slot)).ok else next_torn_path(slot)
		if not _move(json_path(slot), keep_as):
			DirAccess.remove_absolute(tmp_path(slot))
			return false
	return _move(tmp_path(slot), json_path(slot))


# --- Ranking do PvP (Story 8.6) ---

## O ranking gravado no slot, ou null se vazio ou rasgado. Não monta o jogo.
func read_ranked(slot: int) -> RankedState:
	if not is_valid_slot(slot) or not FileAccess.file_exists(json_path(slot)):
		return null
	var parsed := _parse_file(json_path(slot))
	return RankedRules.from_dict(parsed.value["player"].get("ranked")) if parsed.ok else null


## Troca só o ranking no arquivo do slot: o resto do texto fica byte a byte
## igual (inclusive a versão do save e a data), mesmo num save que ainda passaria
## por migração. Mesma gravação atômica e backup dos saves normais.
func write_ranked(slot: int, ranked: RankedState) -> bool:
	if ranked == null or read_ranked(slot) == null:
		Log.warn("save", "Ranking não gravado: slot %d vazio ou rasgado" % slot)
		return false
	var wanted := RankedRules.to_dict(ranked)
	var value := JSON.stringify(wanted, "\t").replace("\n", "\n\t\t")
	var path: Array[String] = ["player", "ranked"]
	var text := JsonSplice.set_value(FileAccess.get_file_as_string(json_path(slot)), path, value)
	## Confere antes de tocar no arquivo.
	var check := JSON.new()
	if text == "" or check.parse(text) != OK or not check.data is Dictionary or not check.data.get("player") is Dictionary \
			or RankedRules.to_dict(RankedRules.from_dict(check.data["player"].get("ranked"))) != wanted:
		Log.error("save", "Ranking não gravado: o slot %d não aceitou a troca" % slot)
		return false
	if not _commit(slot, text):
		return false
	Log.info("save", "Ranking gravado no slot %d" % slot)
	return true


func _write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		Log.error("save", "Não abriu '%s' para gravar (erro %d)" % [path, FileAccess.get_open_error()])
		return false
	var ok := f.store_string(text)
	f.close()
	if not ok:
		Log.error("save", "Falha ao gravar '%s'" % path)
	return ok


## Renomeia trocando o destino (o rename do Windows não sobrescreve).
func _move(from: String, to: String) -> bool:
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	var err := DirAccess.rename_absolute(from, to)
	if err != OK:
		Log.error("save", "Não renomeou '%s' para '%s' (erro %d)" % [from, to, err])
	return err == OK


# --- Ler ---

## {ok, error, value: SaveGameData}. O SaveGameData é só o pacote em memória
## para o player.gd; não volta para o disco. A tela de slots também lê por
## aqui: o marco "carregado" do log fica no SaveManager.load_slot.
func read(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return _fail(ERR_BAD_SLOT)
	_promote_tmp_if_needed(slot)
	_import_legacy_if_needed(slot)
	if not FileAccess.file_exists(json_path(slot)):
		## Sem o JSON e sem .tmp inteiro, mas com o .bak legível: o slot aparece
		## rasgado para oferecer o backup.
		if FileAccess.file_exists(legacy_path(slot)) or has_valid_backup(slot):
			return _fail(ERR_CORRUPTED)
		return _fail(ERR_NOT_FOUND)
	var parsed := _parse_file(json_path(slot))
	if not parsed.ok:
		return parsed
	var envelope: Dictionary = parsed.value
	var data := SaveGameData.new()
	data.player_data = SaveSerializer.player_from_dict(envelope["player"])
	data.saved_at_unix = maxi(0, SaveSerializer._int(envelope.get("saved_at"), 0))
	var pos: Variant = envelope.get("overworld_position")
	if pos is Dictionary:
		data.overworld_position = Vector2(_float(pos.get("x")), _float(pos.get("y")))
	return {"ok": true, "error": "", "value": data}


## Lê, migra e confere o envelope sem montar o jogo. value = o dicionário
## na versão atual. Rasgado: JSON inválido, raiz que não é dicionário,
## versão inválida ou do futuro, `player` ausente.
func _parse_file(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		Log.warn("save", "'%s' não é JSON válido (linha %d: %s)" % [path, json.get_error_line(), json.get_error_message()])
		return _fail(ERR_CORRUPTED)
	if not json.data is Dictionary:
		Log.warn("save", "'%s' não tem um dicionário na raiz" % path)
		return _fail(ERR_CORRUPTED)
	var migrated := SaveMigrator.migrate(json.data)
	if not migrated.ok:
		return migrated
	if not migrated.value.get("player") is Dictionary:
		Log.warn("save", "'%s' sem o jogador" % path)
		return _fail(ERR_CORRUPTED)
	return migrated


## Coordenada do JSON ou 0 (null ou texto não quebram o load).
static func _float(value: Variant) -> float:
	return float(value) if (value is float or value is int) and is_finite(float(value)) else 0.0


static func _fail(error: String) -> Dictionary:
	return {"ok": false, "error": error, "value": null}


# --- Tela de slots ---

## O que a tela de slots mostra: {state, has_backup, error, player_name,
## lead_name, lead_level, saved_at}. Sem lead_name = time vazio.
func slot_info(slot: int) -> Dictionary:
	var info := {"state": STATE_EMPTY, "has_backup": false, "error": "", "player_name": "", "lead_name": "", "lead_level": 0, "saved_at": 0, "concluded": false}
	var result := read(slot)
	if result.ok:
		var data: SaveGameData = result.value
		info.state = STATE_OK
		info.player_name = data.player_data.player_name
		info.saved_at = data.saved_at_unix
		info.concluded = Confrontation.is_concluded(data.player_data)
		var team := data.player_data.inventory.tamed_creatures
		if not team.is_empty():
			info.lead_name = team[0].creature_name
			info.lead_level = team[0].level
	elif result.error != ERR_NOT_FOUND:
		info.state = STATE_TORN
		info.error = result.error
		info.has_backup = has_valid_backup(slot)
	return info


func has_valid_backup(slot: int) -> bool:
	return is_valid_slot(slot) and FileAccess.file_exists(bak_path(slot)) and _parse_file(bak_path(slot)).ok


## "Usar o backup": o rasgado vai para .torn e o .bak vira o slot. Sem .bak
## legível nada muda.
func restore_backup(slot: int) -> bool:
	if not has_valid_backup(slot):
		return false
	if FileAccess.file_exists(json_path(slot)) and not _move(json_path(slot), next_torn_path(slot)):
		return false
	if not _move(bak_path(slot), json_path(slot)):
		return false
	Log.info("save", "Slot %d voltou do backup; o rasgado ficou em .torn" % slot)
	return true


# --- Gravação interrompida (Story 10.9) ---

## O jogo caiu entre as duas renomeações: o save novo está inteiro no .tmp e o
## slot, sem .json. Se o .tmp passa pela mesma validação de um save, toma o
## lugar; o .bak não é tocado. Com o .json no lugar o .tmp é só sobra.
func _promote_tmp_if_needed(slot: int) -> void:
	if FileAccess.file_exists(json_path(slot)) or not FileAccess.file_exists(tmp_path(slot)):
		return
	if not _parse_file(tmp_path(slot)).ok:
		return
	if _move(tmp_path(slot), json_path(slot)):
		Log.info("save", "Slot %d: a gravação interrompida foi concluída a partir do .tmp" % slot)


# --- Importação do .tres do protótipo (AC 8) ---

## Slot sem JSON e com o .tres antigo: lê pelo caminho de antes, aplica os
## remendos de antes e grava o JSON; o .tres vira .tres.old. O .tres que não
## carrega fica onde está (o slot aparece rasgado, sem backup).
func _import_legacy_if_needed(slot: int) -> void:
	if FileAccess.file_exists(json_path(slot)) or not FileAccess.file_exists(legacy_path(slot)):
		return
	var old := _load_legacy(slot)
	if old == null or old.player_data == null:
		Log.warn("save", "Save antigo '%s' não carrega: slot %d rasgado" % [legacy_path(slot), slot])
		return
	var player := old.player_data
	StudentProgression.ensure_resources(player.student)
	for creature in player.inventory.tamed_creatures + player.inventory.stable_creatures:
		CreatureFactory.backfill_species_id(creature)
		XpCurve.settle(creature)
		_infer_birth_adornment(creature)
	Hatchery.ensure_state(player)
	if not write(slot, player, old.overworld_position, old.saved_at_unix):
		return
	_move(legacy_path(slot), legacy_path(slot) + ".old")
	Log.info("save", "Save antigo '%s' importado para o slot %d" % [legacy_path(slot), slot])


## Itens que mudaram de pasta na 4.1 (data/items/). Os .tres do protótipo
## apontam para o caminho velho e só três tinham uid: sem a troca, o
## ResourceLoader não acha a dependência e o save inteiro não carrega.
const LEGACY_ITEM_PATHS := {
	"res://resources/healing_item/exemplo_pocao_pequena.tres": "res://data/items/pocao_pequena.tres",
	"res://resources/item/exemplo_item_generico.tres": "res://data/items/item_generico.tres",
	"res://resources/key_item/exemplo_chave_antiga.tres": "res://data/items/chave_antiga.tres",
	"res://resources/key_item/tocha.tres": "res://data/items/tocha.tres",
}


## Lê o .tres antigo com os caminhos dos itens trocados pelos novos, numa
## cópia ao lado (apagada depois). O .tres original não muda.
func _load_legacy(slot: int) -> SaveGameData:
	var text := FileAccess.get_file_as_string(legacy_path(slot))
	for old_path in LEGACY_ITEM_PATHS:
		text = text.replace('path="%s"' % old_path, 'path="%s"' % LEGACY_ITEM_PATHS[old_path])
	var copy := "%s/slot_%d.import.tres" % [dir, slot]
	if not _write_text(copy, text):
		return null
	var old := ResourceLoader.load(copy, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveGameData
	DirAccess.remove_absolute(copy)
	return old


## Criatura chocada com adorno de skill antes da 4.1: a habilidade está no
## .tres, mas o birth_adornment_id não existia. Acha o adorno de skill com a
## mesma habilidade (que não é a da espécie), senão o JSON a perderia. A
## comparação ignora acento e caixa: o save antigo tem o nome sem acento.
static func _infer_birth_adornment(creature: CreatureData) -> void:
	if creature.birth_adornment_id != &"" or creature.special_ability == null:
		return
	var name := creature.special_ability.ability_name
	var template := ContentDB.species(creature.species_id) if ContentDB.has_species(creature.species_id) else null
	if template != null and template.special_ability != null and NameMatch.same(template.special_ability.ability_name, name):
		return
	for id in ContentDB.adornment_ids():
		var adornment := ContentDB.adornment(id)
		if adornment.kind == AdornmentData.Kind.SKILL and adornment.ability != null and NameMatch.same(adornment.ability.ability_name, name):
			creature.birth_adornment_id = id
			Log.info("save", "Save antigo: '%s' nasceu com o adorno '%s'" % [creature.creature_name, id])
			return
